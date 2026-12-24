class_name GameMap
extends Node3D
## Une map jouable construite à partir de son fichier.

const WORLD_LAYER := 1

var data: Dictionary
var terrain := Terrain.new()
var weather := Weather.new()
var spawns: Array[Dictionary] = []
var nav := RID()
var walk_points := PackedVector3Array()  ## points atteignables, pour les bots
var bonuses: Array[Dictionary] = []  ## {kind, pos} : voir Stakes
var zones := PackedVector3Array()

var feet: Array[Array] = []  ## voir PropTools ; gardés pour les tests
var landings: Array[Array] = []

var _region := RID()
var _nav_mesh: NavigationMesh


func build(map: Dictionary, with_nav: bool) -> void:
	data = map
	Biome.use(str(map.get("biome", "snow")))
	var seed_ := hash(str(map.name)) & 0xffff
	var solid := StaticBody3D.new()
	var slippery := StaticBody3D.new()
	slippery.add_to_group("ice")
	for body: StaticBody3D in [solid, slippery]:
		body.collision_layer = WORLD_LAYER
		body.collision_mask = 0
		add_child(body)
	add_child(terrain)
	terrain.setup(map, seed_)
	terrain.build(solid)
	terrain.build_water(slippery, Color.WHITE)

	var props := Props.new()
	props.root = self
	props.solid = solid
	props.slippery = slippery
	props.terrain = terrain
	props.rng.seed = seed_
	for o in _objects():
		props.place(o)
	feet = props.feet
	landings = props.landings
	if DisplayServer.get_name() != "headless":
		_dress(props)
		props.flora.commit(self)
		if Biome.current.mist > 0.0:
			add_child(Mist.new(terrain))
	props.kit.commit(self)
	_read_spawns()
	_read_stakes()
	weather.setup(map.get("sky", {}), seed_)
	add_child(weather)
	if with_nav:
		_bake()


func outside(p: Vector3) -> float:
	return terrain.outside(p.x, p.z)


func in_water(p: Vector3) -> bool:
	return not terrain.frozen and p.y < terrain.water_level - 0.5


## « mirror » : chaque objet est recopié par demi-tour autour du centre.
func _objects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: Dictionary in data.get("objects", []):
		out.append(o)
		if data.get("mirror", false) and o.get("mirror", true):
			out.append(_turned(o))
	return out


static func _turned(o: Dictionary) -> Dictionary:
	var c := o.duplicate(true)
	for key: String in ["pos", "from", "to"]:
		if c.has(key):
			var v: Array = c[key]
			v[0] = -v[0]
			v[-1] = -v[-1]
	c["rot"] = float(c.get("rot", 0.0)) + 180.0
	if c.has("team"):
		c.team = 1 - int(c.team)
	if c.has("color2"):
		c.color = c.color2
	return c


func _read_spawns() -> void:
	var list: Array = data.get("spawns", []).duplicate()
	if data.get("mirror", false):
		for s: Dictionary in data.get("spawns", []):
			list.append(_turned(s))
	if list.is_empty():  # map sans points d'apparition : on en répartit en cercle
		for i in 10:
			var a := TAU * i / 10.0
			list.append({"pos": [cos(a) * terrain.half.x * 0.6, sin(a) * terrain.half.y * 0.6]})
	for s: Dictionary in list:
		var p := MapFile.vec3(s.get("pos"))
		if s.get("pos", []).size() == 2:
			p.y = maxf(terrain.height(p.x, p.z), terrain.water_level + 0.1)
		var to_center := atan2(p.x, p.z)
		spawns.append({
			"pos": p + Vector3(0, 0.15, 0), "team": int(s.get("team", -1)),
			"yaw": deg_to_rad(float(s.rot)) if s.has("rot") and not data.get("mirror", false) else to_center,
		})


## Bonus et zones du fichier. Une map qui n'en prévoit pas en reçoit sur un cercle, à
## l'identique sur toutes les machines (seul l'hôte connaît les chemins des bots).
func _read_stakes() -> void:
	var list: Array = data.get("bonus", []).duplicate()
	var spots: Array = data.get("zones", []).duplicate()
	if data.get("mirror", false):
		for o: Dictionary in data.get("bonus", []):
			list.append(_turned(o))
	if list.is_empty():
		for i in 6:
			var a := TAU * i / 6.0 + 0.5
			list.append({"kind": "gift" if i % 3 == 0 else "cocoa", "pos": [cos(a) * terrain.half.x * 0.42, sin(a) * terrain.half.y * 0.42]})
	if spots.is_empty():
		spots = [{"pos": [0, 0]}, {"pos": [terrain.half.x * 0.3, terrain.half.y * 0.3]}, {"pos": [-terrain.half.x * 0.3, -terrain.half.y * 0.3]}]
	for o: Dictionary in list:
		bonuses.append({"kind": "gift" if str(o.get("kind")) == "gift" else "cocoa", "pos": _ground(o.get("pos"))})
	for o: Dictionary in spots:
		zones.append(_ground(o.get("pos")))


func _ground(v: Variant) -> Vector3:
	var p := MapFile.vec3(v)
	if v is Array and v.size() == 2:
		p.y = maxf(terrain.height(p.x, p.z), terrain.water_level)
	return p


## Décor vivant : forêt et hameaux au-delà de la limite, végétation dans la zone de jeu.
## Purement visuel, sans collision, donc absent du serveur sans affichage.
func _dress(props: Props) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var groves := FastNoiseLite.new()
	groves.frequency = 0.018
	var t: Dictionary = data.get("terrain", {})
	if Biome.snowy():
		_hamlets(props, rng, int(clampf(float(t.get("hamlets", 5)), 0, 20)))
	_forest(props, rng, groves, clampf(float(t.get("forest", 1.0)), 0.0, 2.0))
	_undergrowth(props, rng, groves, clampf(float(t.get("plants", 1.0)), 0.0, 3.0))


func _slope(x: float, z: float, y: float) -> float:
	return Vector2(terrain.height(x + 1.0, z) - y, terrain.height(x, z + 1.0) - y).length()


func _hamlets(props: Props, rng: RandomNumberGenerator, count: int) -> void:
	var placed := 0
	for i in count * 30:
		if placed >= count:
			return
		var a := rng.randf() * TAU
		var r := rng.randf_range(16.0, 75.0)
		var x := cos(a) * (terrain.half.x + r)
		var z := sin(a) * (terrain.half.y + r)
		var y := terrain.height(x, z)
		if _slope(x, z, y) > 0.28 or y < terrain.water_level + 0.8 or props.taken.has(Vector2i(floori(x), floori(z))):
			continue
		props.place({"type": "cabin", "pos": [x, z], "rot": rad_to_deg(atan2(-x, -z)) + rng.randf_range(-40, 40)})
		placed += 1


func _forest(props: Props, rng: RandomNumberGenerator, groves: FastNoiseLite, density: float) -> void:
	if Biome.current.trees.is_empty():
		return
	for i in int(2600 * density * float(Biome.current.get("sparse", 1.0))):
		var a := rng.randf() * TAU
		var r := pow(rng.randf(), 1.25) * 270.0
		var x := cos(a) * (terrain.half.x + 5.0 + r)
		var z := sin(a) * (terrain.half.y + 5.0 + r)
		if groves.get_noise_2d(x, z) < rng.randf_range(-0.45, 0.15):
			continue
		var y := terrain.height(x, z)
		if y < terrain.water_level + 0.6 or y > 70.0 or _slope(x, z, y) > 0.95 or _near_taken(props, x, z, 2):
			continue
		var t := Biome.pick(Biome.current.trees, rng)
		props.tree(t[0], Transform3D(Basis.IDENTITY, Vector3(x, y, z)), t[1] * (1.1 if r > 60.0 else 1.0))


func _undergrowth(props: Props, rng: RandomNumberGenerator, groves: FastNoiseLite, density: float) -> void:
	var b := Biome.current
	var reach := terrain.half + Vector2(22, 22)
	var beach := terrain.water_level + float(b.low_top) + 0.3 if b.low != "" else -INF
	for i in int(reach.x * reach.y * 1.7 * density):
		var x := rng.randf_range(-reach.x, reach.x)
		var z := rng.randf_range(-reach.y, reach.y)
		var g := terrain.sample(x, z)
		if g.x < terrain.water_level + 0.3 or _near_taken(props, x, z, 0):
			continue
		var steep := _slope(x, z, g.x)
		if steep > 0.9:
			continue
		var open: bool = g.y < 0.25 and g.z < 0.2
		if rng.randf() < 0.27:
			var s := Biome.pick(b.scatter, rng)
			if s[0] == "pebble":
				props.flora.add("pebble", _upright(rng, x, g.x, z, s[1]), Color(0.84, 0.84, 0.84))
			elif open and not _near_taken(props, x, z, 1):
				props.flora.add(s[0], Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s[1], 0.5 + s[1] * 0.4, s[1] * 0.7)), Vector3(x, g.x - 0.06, z)))
		elif open and steep < 0.7 and b.plants and g.x > beach and groves.get_noise_2d(x * 3.0, z * 3.0) > (0.08 if b.snowy or b.has("sparse") else -0.12):
			var p := Biome.pick(b.plants, rng)
			if p[1] > 0.6 and _near_taken(props, x, z, 1):
				continue
			var tone := rng.randf_range(0.85, 1.12)
			props.flora.add(p[0], _upright(rng, x, g.x - 0.04, z, p[1]), Color(tone, tone, tone))


static func _upright(rng: RandomNumberGenerator, x: float, y: float, z: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y, z))


static func _near_taken(props: Props, x: float, z: float, r: int) -> bool:
	var c := Vector2i(floori(x), floori(z))
	for i in range(-r, r + 1):
		for j in range(-r, r + 1):
			if props.taken.has(c + Vector2i(i, j)):
				return true
	return false


## Chemins des bots : calculés sur les volumes solides, donc automatiques
## pour n'importe quelle map ajoutée.
func _bake() -> void:
	_nav_mesh = NavigationMesh.new()
	_nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	_nav_mesh.geometry_collision_mask = WORLD_LAYER
	_nav_mesh.cell_size = 0.25
	_nav_mesh.cell_height = 0.2
	_nav_mesh.agent_radius = 0.5
	_nav_mesh.agent_height = 1.8
	_nav_mesh.agent_max_climb = 0.4
	_nav_mesh.agent_max_slope = 44.0
	_nav_mesh.region_min_size = 12.0
	var low := terrain.water_level - 0.35 if terrain.water_level > -999.0 else -60.0
	_nav_mesh.filter_baking_aabb = AABB(Vector3(-terrain.half.x, low, -terrain.half.y), Vector3(terrain.half.x * 2.0, 90.0 - low, terrain.half.y * 2.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_nav_mesh, source, self)
	NavigationServer3D.bake_from_source_geometry_data(_nav_mesh, source)
	_keep_reachable()
	nav = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(nav, 0.25)
	NavigationServer3D.map_set_cell_height(nav, 0.2)
	NavigationServer3D.map_set_use_async_iterations(nav, false)  # utilisable dès la fin du chargement
	NavigationServer3D.map_set_active(nav, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(_region, false)
	NavigationServer3D.region_set_map(_region, nav)
	NavigationServer3D.region_set_navigation_mesh(_region, _nav_mesh)
	NavigationServer3D.map_force_update(nav)


## Ne garde que ce qui communique avec un point d'apparition : les bots ignorent
## les toits et rochers isolés, et les recherches de chemin vont plus vite.
func _keep_reachable() -> void:
	var v := _nav_mesh.get_vertices()
	var count := _nav_mesh.get_polygon_count()
	if count == 0:
		push_warning("Aucune zone praticable dans la map « %s »" % data.name)
		return
	var polys: Array[PackedInt32Array] = []
	var centers := PackedVector3Array()
	var by_edge := {}
	for i in count:
		var poly := _nav_mesh.get_polygon(i)
		var center := Vector3.ZERO
		for k in poly.size():
			var a := Vector3i((v[poly[k]] * 20.0).round())
			var b := Vector3i((v[poly[(k + 1) % poly.size()]] * 20.0).round())
			by_edge.get_or_add([a, b] if a < b else [b, a], []).append(i)
			center += v[poly[k]]
		polys.append(poly)
		centers.append(center / poly.size())
	var links: Array[PackedInt32Array] = []
	links.resize(count)
	for pair: Array in by_edge.values():
		for i: int in pair:
			for j: int in pair:
				if i != j:
					links[i].append(j)
	# la plus grande zone reliée
	var zone := PackedInt32Array()
	zone.resize(count)
	zone.fill(-1)
	var best := -1
	var best_area := 0.0
	for start in count:
		if zone[start] >= 0:
			continue
		var stack := [start]
		var area := 0.0
		zone[start] = start
		while not stack.is_empty():
			var i: int = stack.pop_back()
			var p := polys[i]
			for k in range(2, p.size()):
				area += (v[p[k - 1]] - v[p[0]]).cross(v[p[k]] - v[p[0]]).length() * 0.5
			for j in links[i]:
				if zone[j] < 0:
					zone[j] = start
					stack.append(j)
		if area > best_area:
			best_area = area
			best = start
	_nav_mesh.clear_polygons()
	for i in count:
		if zone[i] == best:
			_nav_mesh.add_polygon(polys[i])
			if outside(centers[i]) < -4.0:
				walk_points.append(centers[i])


func _exit_tree() -> void:
	if nav.is_valid():
		NavigationServer3D.free_rid(_region)
		NavigationServer3D.free_rid(nav)
