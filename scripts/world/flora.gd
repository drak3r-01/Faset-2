class_name Flora
## Végétation par instances : des milliers de plantes pour quelques appels de dessin.
## De près, un modèle détaillé ; de loin, une version simplifiée.

const CHUNK := 32.0
const NEAR := {"pine0": 75.0, "pine1": 75.0, "birch": 90.0, "grass": 34.0, "bush": 55.0, "pebble": 40.0, "mound": 80.0}

static var _meshes := {}

var _items := {}  ## "type|x|z" -> Array[[Transform3D, Color]]


func add(type: String, xf: Transform3D, tint := Color.WHITE) -> void:
	var key := "%s|%d|%d" % [type, floori(xf.origin.x / CHUNK), floori(xf.origin.z / CHUNK)]
	_items.get_or_add(key, []).append([xf, tint])


func commit(parent: Node3D) -> void:
	for key: String in _items:
		var type := key.get_slice("|", 0)
		var list: Array = _items[key]
		var near: float = NEAR[type]
		_spawn(parent, mesh(type), list, 0.0, near, type != "grass" and type != "pebble")
		if type.begins_with("pine") or type == "birch":
			_spawn(parent, mesh(type + "_far"), list, near, 0.0, false)
	_items.clear()


func _spawn(parent: Node3D, m: Mesh, list: Array, from: float, to: float, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = list.size()
	var center := Vector3.ZERO
	for i in list.size():
		center += list[i][0].origin
	center /= list.size()
	for i in list.size():
		var xf: Transform3D = list[i][0]
		xf.origin -= center
		mm.set_instance_transform(i, xf)
		mm.set_instance_custom_data(i, list[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = center
	mi.visibility_range_begin = from
	mi.visibility_range_begin_margin = 4.0 if from > 0.0 else 0.0
	mi.visibility_range_end = to
	mi.visibility_range_end_margin = 4.0 if to > 0.0 else 0.0
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func mesh(type: String) -> Mesh:
	if not _meshes.has(type):
		match type:
			"pine0": _meshes[type] = _pine(1, 13, 8, 2)
			"pine1": _meshes[type] = _pine(2, 11, 7, 2)
			"pine0_far", "pine1_far": _meshes[type] = _pine(3, 9, 5, 1)
			"birch": _meshes[type] = _birch(true)
			"birch_far": _meshes[type] = _birch(false)
			"grass": _meshes[type] = _cards("grass", 3, 0.75, 0.6)
			"bush": _meshes[type] = _bush()
			"pebble": _meshes[type] = _stone("rock", 7)
			"mound": _meshes[type] = _stone("snow", 14)
	return _meshes[type]


static func _material(tex: String, bend: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("tex", load("res://assets/%s.png" % tex))
	m.set_shader_parameter("bend", bend)
	m.set_shader_parameter("under", float(tex == "branch"))
	return m


static func _tri(st: SurfaceTool, pts: Array, uvs: Array, soft: Array, normals: Array) -> void:
	for i in 3:
		st.set_uv(uvs[i])
		st.set_color(Color(soft[i], 0, 0))
		st.set_normal(normals[i])
		st.add_vertex(pts[i])


## Branche pliée en gouttière et retombante, texture entière sur sa longueur.
static func _branch(st: SurfaceTool, xf: Transform3D, length: float, width: float, droop: float, folds: int) -> void:
	var rows: Array[Array] = []
	for i in folds + 1:
		var k := float(i) / folds
		var y := -droop * k * k
		var row := []
		for s: float in [-1.0, 0.0, 1.0]:
			row.append([xf * Vector3(s * width * 0.5, y - absf(s) * width * 0.16, -length * k), Vector2(0.5 + s * 0.5, 1.0 - k), k])
		rows.append(row)
	var up := (xf.basis * Vector3(0, 1, -0.35)).normalized()
	for i in folds:
		for j in 2:
			var a: Array = rows[i][j]
			var b: Array = rows[i][j + 1]
			var c: Array = rows[i + 1][j + 1]
			var d: Array = rows[i + 1][j]
			for t: Array in [[a, c, b], [a, d, c]]:
				_tri(st, [t[0][0], t[1][0], t[2][0]], [t[0][1], t[1][1], t[2][1]], [t[0][2], t[1][2], t[2][2]], [up, up, up])


## Sapin d'environ 6 m, à mettre à l'échelle.
static func _pine(seed_: int, tiers: int, per_tier: int, folds: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tiers:
		var k := float(i) / tiers
		var y := 0.7 + k * 5.0
		var reach := lerpf(1.95, 0.42, pow(k, 0.9))
		for j in per_tier:
			var yaw := TAU * (j + rng.randf_range(-0.2, 0.2)) / per_tier + i * 0.9
			var tilt := lerpf(-0.22, 0.45, k) + rng.randf_range(-0.08, 0.08)
			var r := reach * rng.randf_range(0.85, 1.12)
			_branch(st, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), Vector3(0, y + rng.randf_range(-0.1, 0.1), 0)), r, r * (0.95 if folds > 1 else 1.35), r * 0.34, folds)
	for j in 3:  # flèche
		_branch(st, Transform3D(Basis(Vector3.UP, TAU * j / 3.0) * Basis(Vector3.RIGHT, 1.3), Vector3(0, 5.45, 0)), 0.6, 0.24, 0.0, folds)
	var m := st.commit()
	m.surface_set_material(0, _material("branch", 1.0))
	return _trunk(m, 0.18, 5.2)


static func _trunk(m: ArrayMesh, r: float, h: float) -> ArrayMesh:
	var k := Kit.new()
	k.lathe("bark", Transform3D.IDENTITY, PackedVector2Array([Vector2(r * 1.5, -0.6), Vector2(r, 0.25), Vector2(r * 0.2, h)]), 7, Color.WHITE, true)
	return _append(m, k, "bark")


static func _append(m: ArrayMesh, k: Kit, mat: String) -> ArrayMesh:
	var part := k.to_mesh()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part.surface_get_arrays(0))
	m.surface_set_material(m.get_surface_count() - 1, Mats.world(mat))
	return m


## Bouleau nu : tronc clair et ramure, par divisions successives.
static func _birch(detailed: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var k := Kit.new()
	var todo := [[Vector3(0, -0.4, 0), Vector3(0.04, 1, 0.02).normalized(), 2.6, 0.13, 0]]
	while not todo.is_empty():
		var t: Array = todo.pop_back()
		var end: Vector3 = t[0] + t[1] * t[2]
		var depth: int = t[4]
		var axis: Vector3 = t[1]
		var basis := Basis(Quaternion(Vector3.UP, axis))
		var tone := Color(0.86, 0.85, 0.84) if depth < 2 else Color(0.42, 0.34, 0.32)
		k.lathe("birch", Transform3D(basis, t[0]), PackedVector2Array([Vector2(t[3], 0), Vector2(t[3] * 0.68, t[2])]), 6 if depth < 2 else 3, tone, true)
		if depth >= (4 if detailed else 2):
			continue
		var n := 2 if depth > 0 else 3
		for i in n:
			var side := Basis(axis, TAU * i / n + rng.randf_range(-0.5, 0.5)) * basis.x
			var lean := 0.28 if i == 0 else rng.randf_range(0.5, 0.85)
			todo.append([end, (axis + side * lean + Vector3(0, 0.12, 0)).normalized(), t[2] * rng.randf_range(0.58, 0.76), t[3] * 0.66, depth + 1])
	var m := k.to_mesh()
	m.surface_set_material(0, Mats.world("birch"))
	return m


static func _cards(tex: String, count: int, width: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var side := Vector3(cos(PI * i / count), 0, sin(PI * i / count)) * width * 0.5
		var a := -side
		var b := side
		var up := Vector3(0, height, 0)
		var n := [Vector3.UP, Vector3.UP, Vector3.UP]
		_tri(st, [a, a + up, b + up], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)], [0.0, 1.0, 1.0], n)
		_tri(st, [a, b + up, b], [Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)], [0.0, 1.0, 0.0], n)
	var m := st.commit()
	m.surface_set_material(0, _material(tex, 1.0))
	return m


static func _bush() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var dir := Vector3(rng.randfn(), absf(rng.randfn()) * 0.7 + 0.15, rng.randfn()).normalized()
		var c := dir * 0.32 + Vector3(0, 0.3, 0)
		var b := Basis(Quaternion(Vector3.BACK, dir)) * Basis(Vector3.BACK, rng.randf() * TAU) if dir.z > -0.99 else Basis.IDENTITY
		var x := b.x * 0.52
		var y := b.y * 0.52
		var n := [dir, dir, dir]
		_tri(st, [c - x - y, c - x + y, c + x + y], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)], [0.2, 0.7, 0.7], n)
		_tri(st, [c - x - y, c + x + y, c + x - y], [Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)], [0.2, 0.7, 0.2], n)
	var m := st.commit()
	m.surface_set_material(0, _material("holly", 0.5))
	return m


## Caillou ou congère : fermé dessous, moitié enterré.
static func _stone(mat: String, sides: int) -> ArrayMesh:
	var k := Kit.new()
	var prof := PackedVector2Array([Vector2(0, -0.45), Vector2(0.9, -0.3), Vector2(1, 0), Vector2(0.92, 0.2), Vector2(0.76, 0.36), Vector2(0.55, 0.47), Vector2(0.3, 0.54), Vector2(0, 0.56)])
	if mat == "snow":  # aplatie ici et non par l'instance, qui fausserait l'éclairage
		for i in prof.size():
			prof[i].y *= 0.34
	k.lathe(mat, Transform3D.IDENTITY, prof, sides, Color.WHITE, mat == "snow", 0.0, 0.0 if mat == "snow" else 0.2, 3)
	var m := k.to_mesh()
	m.surface_set_material(0, Mats.world(mat))
	return m
