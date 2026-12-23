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

var _region := RID()
var _nav_mesh: NavigationMesh


func build(map: Dictionary, with_nav: bool) -> void:
	data = map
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
	if DisplayServer.get_name() != "headless":
		_forest(props)
	props.kit.commit(self)
	_read_spawns()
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


## Forêt autour de la zone de jeu : le décor continue au-delà de la limite.
func _forest(props: Props) -> void:
	var t: Dictionary = data.get("terrain", {})
	var density := clampf(float(t.get("forest", 1.0)), 0.0, 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in int(520 * density):
		var a := rng.randf() * TAU
		var r := pow(rng.randf(), 0.7)
		var x := cos(a) * (terrain.half.x + 7.0 + r * 130.0)
		var z := sin(a) * (terrain.half.y + 7.0 + r * 130.0)
		var y := terrain.height(x, z)
		var slope := Vector2(terrain.height(x + 1.5, z) - y, terrain.height(x, z + 1.5) - y).length() / 1.5
		if slope < 0.85 and y > terrain.water_level + 0.6 and y < 45.0:
			props.pine(Transform3D(Basis.IDENTITY, Vector3(x, y, z)), rng.randf_range(1.0, 2.3))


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
