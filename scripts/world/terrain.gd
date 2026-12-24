class_name Terrain
extends Node3D
## Relief : une seule surface continue, fine dans la zone de jeu puis de plus en
## plus large jusqu'à l'horizon. Aucune bordure visible.

const HORIZON := 620.0
const SECTORS := 241
const MARGIN := 30.0  ## zone solide au-delà de la limite de jeu

var water_level := -1000.0
var frozen := false
var half := Vector2(60, 60)  ## demi-axes de la zone de jeu (ellipse)

var _bumps := FastNoiseLite.new()
var _wobble := FastNoiseLite.new()
var _ridges := FastNoiseLite.new()
var _bump_height := 1.0
var _features: Array[Dictionary] = []
var _horizon := "mountains"
var _horizon_height := 70.0


func setup(data: Dictionary, seed_: int) -> void:
	half = (MapFile.vec2(data.get("size"), Vector2(120, 120)) * 0.5).clamp(Vector2(20, 20), Vector2(110, 110))
	var t: Dictionary = data.get("terrain", {})
	_bump_height = clampf(float(t.get("bumps", 1.0)), 0.0, 8.0)
	_horizon = str(t.get("horizon", "mountains"))
	_horizon_height = clampf(float(t.get("horizon_height", 70.0)), 0.0, 200.0)
	for noise: FastNoiseLite in [_bumps, _wobble, _ridges]:
		noise.seed = seed_
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_bumps.frequency = 0.022
	_bumps.fractal_octaves = 3
	_wobble.frequency = 0.05
	_wobble.fractal_octaves = 2
	_ridges.frequency = 0.0042
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 4
	_ridges.fractal_gain = 0.42
	_ridges.domain_warp_enabled = true
	_ridges.domain_warp_amplitude = 38.0
	_ridges.domain_warp_frequency = 0.009
	for f: Dictionary in t.get("shapes", []):
		_features.append(_prepare(f))
	var w: Dictionary = data.get("water", {})
	if not w.is_empty():
		water_level = float(w.get("level", -1.0))
		frozen = w.get("frozen", false)


## Distance (m) au-delà de la limite de jeu ; négative à l'intérieur.
func outside(x: float, z: float) -> float:
	return (sqrt((x / half.x) ** 2 + (z / half.y) ** 2) - 1.0) * minf(half.x, half.y)


func height(x: float, z: float) -> float:
	return sample(x, z).x


## (hauteur, chemin, pavés) au point donné.
func sample(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	var h := _bumps.get_noise_2d(x, z) * _bump_height
	var path := 0.0
	var paved := 0.0
	var e := outside(x, z)
	if e > 4.0:
		h = _backdrop(h, x, z, e - 4.0)
	var wob := _wobble.get_noise_2d(x, z)
	for f in _features:
		var box: Rect2 = f.bounds
		if not box.has_point(p):
			continue
		var d: float
		var level: float = f.y
		match f.kind:
			0:
				d = p.distance_to(f.pos) - f.radius
			1:
				var q: Vector2 = ((p - f.pos).rotated(f.angle)).abs() - f.size
				d = Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0)
			_:
				d = INF
				var pts: PackedVector3Array = f.points
				for i in pts.size() - 1:
					var a := Vector2(pts[i].x, pts[i].z)
					var ab := Vector2(pts[i + 1].x, pts[i + 1].z) - a
					var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.01), 0.0, 1.0)
					var dist := p.distance_to(a + ab * k)
					if dist < d:
						d = dist
						level = lerpf(pts[i].y, pts[i + 1].y, k)
				d -= f.radius
		d += wob * f.rough
		if d < f.blend:
			var m := 1.0 - smoothstep(0.0, f.blend, d)
			h = lerpf(h, level + h * f.keep, m)
			path = maxf(path * (1.0 - m), m * f.path)
			paved = maxf(paved * (1.0 - m), m * f.paved)
	return Vector3(h, path, paved)


func _backdrop(h: float, x: float, z: float, e: float) -> float:
	var ridge := _ridges.get_noise_2d(x, z) * 0.5 + 0.5
	match _horizon:
		"sea":  # banquise : le sol plonge sous l'eau, avec des îles au loin
			var island := maxf(ridge - 0.62, 0.0) * smoothstep(60.0, 200.0, e) * _horizon_height * 2.2
			return lerpf(h, water_level - 5.0, smoothstep(0.0, 22.0, e)) + island
		"valley":  # sommet : le vide tout autour, et d'autres sommets au loin
			var far := smoothstep(110.0, 330.0, e)
			return lerpf(h, -45.0 + ridge * 14.0, smoothstep(0.0, 70.0, e)) + far * ridge * _horizon_height * 1.7
		"mesa":  # canyon : buttes à sommet plat, de plus en plus hautes
			var wall := smoothstep(0.5, 0.56, ridge) * 0.55 + smoothstep(0.68, 0.72, ridge) * 0.45
			return h + smoothstep(8.0, 50.0, e) * _horizon_height * (0.1 + wall * (0.35 + 0.65 * smoothstep(50.0, 260.0, e)))
		"hills":  # collines douces à perte de vue
			var round_ := _bumps.get_noise_2d(x * 0.32, z * 0.32) * 0.5 + 0.5
			return h + smoothstep(0.0, 160.0, e) * _horizon_height * (0.25 + round_ * 0.75) + smoothstep(230.0, 520.0, e) * _horizon_height * ridge
		"craters":  # plaine lunaire : bourrelets de cratères, montagnes usées au loin
			var rim := absf(_bumps.get_noise_2d(x * 0.45, z * 0.45))
			return h + smoothstep(0.0, 60.0, e) * (exp(-rim * rim * 90.0) * _horizon_height * 0.16) + smoothstep(120.0, 480.0, e) * _horizon_height * pow(ridge, 1.4)
	# contreforts boisés, puis deux rangées de sommets de plus en plus hauts
	var hills := smoothstep(0.0, 90.0, e) * _horizon_height * 0.16
	var peaks := smoothstep(70.0, 260.0, e) * _horizon_height * pow(ridge, 1.6) * 1.25
	var far := smoothstep(260.0, 520.0, e) * _horizon_height * (0.25 + ridge * 0.5)
	return h + hills * (0.6 + ridge * 0.6) + peaks + far


func _prepare(f: Dictionary) -> Dictionary:
	var out := {
		"y": float(f.get("y", 0.0)), "blend": clampf(float(f.get("blend", 6.0)), 0.1, 80.0),
		"rough": clampf(float(f.get("rough", 2.0)), 0.0, 10.0), "keep": clampf(float(f.get("keep", 0.25)), 0.0, 1.0),
		"path": clampf(float(f.get("path", 0.0)), 0.0, 1.0), "paved": clampf(float(f.get("paved", 0.0)), 0.0, 1.0), "radius": clampf(float(f.get("radius", 8.0)), 0.0, 200.0),
	}
	var reach: float = out.blend + out.rough
	if f.has("points"):
		out.kind = 2
		out.radius = float(f.get("width", 4.0)) * 0.5
		var pts := PackedVector3Array()
		var box := Rect2()
		for q: Variant in f.points:
			var v := MapFile.vec3(q)
			box = Rect2(v.x, v.z, 0, 0) if pts.is_empty() else box.expand(Vector2(v.x, v.z))
			pts.append(v)
		out.points = pts
		out.bounds = box.grow(out.radius + reach)
	else:
		out.pos = MapFile.vec2(f.get("pos"))
		if f.has("size"):
			out.kind = 1
			out.size = MapFile.vec2(f.size, Vector2(8, 8)) * 0.5
			out.angle = deg_to_rad(float(f.get("rot", 0.0)))
			reach += out.size.length()
		else:
			out.kind = 0
			reach += out.radius
		out.bounds = Rect2(out.pos, Vector2.ZERO).grow(reach)
	return out


## Lignes de grille : pas régulier jusqu'à `inner`, puis croissant jusqu'à l'horizon.
static func grid_lines(inner: int, step: float, growth: float) -> PackedFloat32Array:
	var side := PackedFloat32Array()
	var x := 0.0
	while x < inner:
		side.append(x)
		x += step
	var s := step
	while x < HORIZON:
		side.append(x)
		s *= growth
		x += s
	side.append(HORIZON)
	var lines := PackedFloat32Array()
	for i in range(side.size() - 1, 0, -1):
		lines.append(-side[i])
	lines.append_array(side)
	return lines


func build(body: StaticBody3D) -> void:
	var inner := ceili(maxf(half.x, half.y) + MARGIN)
	var n := inner * 2 + 1
	var near := _sample_all(n, n, func(i: int, j: int) -> Vector2: return Vector2(i - inner, j - inner))
	if DisplayServer.get_name() != "headless":
		_build_mesh(near, func(i: int, j: int) -> Vector2: return Vector2(i - inner, j - inner))
		# au loin, des anneaux : mailles régulières dans toutes les directions
		var rings := PackedFloat32Array([inner * 0.97])
		while rings[-1] < HORIZON * 1.35:
			rings.append(rings[-1] * 1.045 + 1.0)
		var polar := func(i: int, j: int) -> Vector2: return Vector2.from_angle(-TAU * i / (SECTORS - 1)) * rings[j]
		var far := _sample_all(SECTORS, rings.size(), polar)
		for j in rings.size():
			for i in SECTORS:
				var p: Vector2 = polar.call(i, j)
				if maxf(absf(p.x), absf(p.y)) < inner:
					far[j][i].x -= 0.8  # glissé sous la grille fine
		_build_mesh(far, polar)

	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in n:
		for i in n:
			heights[j * n + i] = near[j][i].x
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)


## Relief en chaque nœud d'une grille, calculé sur tous les cœurs du processeur.
func _sample_all(cols: int, count: int, at: Callable) -> Array[PackedVector3Array]:
	var rows: Array[PackedVector3Array] = []
	rows.resize(count)
	var work := func(j: int) -> void:
		var row := PackedVector3Array()
		row.resize(cols)
		for i in cols:
			var p: Vector2 = at.call(i, j)
			row[i] = sample(p.x, p.y)
		rows[j] = row
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, count, -1, true))
	return rows


func _build_mesh(rows: Array[PackedVector3Array], at: Callable) -> void:
	var count := rows.size()
	var cols := rows[0].size()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	v.resize(count * cols)
	n.resize(count * cols)
	c.resize(count * cols)
	idx.resize((count - 1) * (cols - 1) * 6)
	for j in count:
		for i in cols:
			var p: Vector2 = at.call(i, j)
			v[j * cols + i] = Vector3(p.x, rows[j][i].x, p.y)
			c[j * cols + i] = Color(rows[j][i].y, rows[j][i].z, 0)
	var k := 0
	for j in count:
		for i in cols:
			var here := j * cols + i
			var side := v[j * cols + mini(i + 1, cols - 1)] - v[j * cols + maxi(i - 1, 0)]
			var along := v[mini(j + 1, count - 1) * cols + i] - v[maxi(j - 1, 0) * cols + i]
			n[here] = along.cross(side).normalized()
			if i < cols - 1 and j < count - 1:
				idx[k] = here
				idx[k + 1] = here + 1
				idx[k + 2] = here + cols
				idx[k + 3] = here + 1
				idx[k + 4] = here + cols + 1
				idx[k + 5] = here + cols
				k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	var b := Biome.current
	for pair: Array in [["snow", b.ground], ["path", b.path], ["rock", "rock"], ["cobble", "cobble"], ["low", b.low]]:
		if pair[1] != "":
			mat.set_shader_parameter(pair[0] + "_tex", load("res://assets/%s.png" % pair[1]))
			mat.set_shader_parameter(pair[0] + "_n", load("res://assets/%s_n.png" % pair[1]))
	mat.set_shader_parameter("path_tint", b.path_tint)
	mat.set_shader_parameter("rock_tint", b.rock_tint)
	mat.set_shader_parameter("low_top", water_level + float(b.low_top) if b.low != "" else -1000.0)
	mat.set_shader_parameter("glitter", 1.0 if b.snowy else 0.0)
	mat.set_shader_parameter("strata", b.get("strata", 0.0))
	mat.set_shader_parameter("far_rock", (b.horizon as Color).lerp(b.rock_tint * Color(0.3, 0.3, 0.3), 0.65))
	mat.set_shader_parameter("noise_tex", load("res://assets/noise.png"))
	mat.set_shader_parameter("water_level", water_level if not frozen else -1000.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)


## Surface d'eau (ou de glace) jusqu'à l'horizon.
func build_water(slippery: StaticBody3D, tint: Color) -> void:
	if water_level <= -999.0:
		return
	if frozen:
		var cs := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = Vector3((half.x + MARGIN) * 2.0, 1.0, (half.y + MARGIN) * 2.0)
		cs.shape = slab
		cs.position.y = water_level - 0.5
		slippery.add_child(cs)
	if DisplayServer.get_name() == "headless":
		return
	var lines := grid_lines(int(maxf(half.x, half.y)), 2.0, 1.2)
	var count := lines.size()
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in count:
		for i in count:
			v.append(Vector3(lines[i], 0, lines[j]))
			if i < count - 1 and j < count - 1:
				var at := j * count + i
				idx.append_array(PackedInt32Array([at, at + 1, at + count, at + 1, at + count + 1, at + count]))
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(tint)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position.y = water_level
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if frozen:
		mi.material_override = Mats.world("lake")
	else:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/water.gdshader")
		mat.set_shader_parameter("waves_n", load("res://assets/waves_n.png"))
		mat.set_shader_parameter("noise_tex", load("res://assets/noise.png"))
		mat.set_shader_parameter("shallow", Biome.current.shallow)
		mat.set_shader_parameter("deep", Biome.current.deep)
		mat.set_shader_parameter("reflections", Settings.quality >= Settings.Quality.HIGH)
		mi.material_override = mat
	add_child(mi)
