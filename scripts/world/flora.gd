class_name Flora
## Végétation par instances : des milliers de plantes pour quelques appels de dessin.
## De près, un modèle détaillé ; de loin, une version simplifiée.

const CHUNK := 32.0
## Distance où la version simplifiée prend le relais (arbres), ou disparition (petites plantes).
const NEAR := {"birch0": 90.0, "birch1": 90.0, "birch2": 90.0, "deadwood": 90.0, "grass": 34.0, "grass_green": 34.0, "grass_dry": 34.0,
	"bush": 55.0, "shrub": 60.0, "shrub_green": 60.0, "scrub": 55.0, "azalea": 60.0, "hibiscus": 60.0, "fern": 45.0, "flowers": 38.0,
	"tropic": 60.0, "agave": 80.0, "pebble": 40.0, "mound": 80.0}
const TREES: Array[String] = ["pine0", "pine1", "spruce", "laden", "young", "snag", "larch", "birch0", "birch1", "birch2", "fir0", "fir1",
	"palm0", "palm1", "palm2", "banana", "broadleaf", "autumn", "poplar", "cherry0", "cherry1", "maple", "bamboo", "cactus0", "cactus1", "deadwood"]
const NO_SHADOW: Array[String] = ["grass", "grass_green", "grass_dry", "flowers", "pebble", "fern"]
## Rayon du tronc, pour l'obstacle.
const TRUNK := {"palm0": 0.2, "palm1": 0.2, "palm2": 0.2, "banana": 0.18, "broadleaf": 0.3, "autumn": 0.3, "cherry0": 0.26, "cherry1": 0.26,
	"maple": 0.22, "bamboo": 0.6, "cactus0": 0.3, "cactus1": 0.45, "birch0": 0.16, "birch1": 0.16, "birch2": 0.16, "deadwood": 0.18}

static var _meshes := {}

var _items := {}  ## "type|x|z" -> Array[[Transform3D, Color]]


func add(type: String, xf: Transform3D, tint := Color.WHITE) -> void:
	var key := "%s|%d|%d" % [type, floori(xf.origin.x / CHUNK), floori(xf.origin.z / CHUNK)]
	_items.get_or_add(key, []).append([xf, tint])


func commit(parent: Node3D) -> void:
	for key: String in _items:
		var type := key.get_slice("|", 0)
		var list: Array = _items[key]
		var tree := type in TREES
		_spawn(parent, mesh(type), list, 0.0, NEAR.get(type, 75.0), type not in NO_SHADOW)
		if tree:
			_spawn(parent, mesh(type + "_far"), list, NEAR.get(type, 75.0), 0.0, false)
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
		_meshes[type] = _build(type.trim_suffix("_far"), type.ends_with("_far"))
	return _meshes[type]


## `far` : version légère pour le lointain.
static func _build(type: String, far: bool) -> Mesh:
	match type:
		"pine0": return _conifer(1, "branch", 13, 8, 1.95, 5.0, 0.34, far)
		"pine1": return _conifer(2, "branch", 11, 7, 1.95, 5.0, 0.34, far)
		"spruce": return _conifer(5, "branch", 15, 7, 1.25, 6.6, 0.5, far)
		"laden": return _conifer(6, "fir_snow", 10, 7, 1.8, 4.4, 0.62, far)
		"young": return _conifer(7, "branch", 7, 7, 1.35, 2.3, 0.2, far)
		"fir0": return _conifer(8, "fir", 13, 8, 1.9, 5.4, 0.3, far)
		"fir1": return _conifer(9, "fir", 15, 7, 1.2, 6.8, 0.45, far)
		"larch": return _conifer(10, "twigs", 14, 7, 1.7, 5.6, 0.1, far)
		"snag": return _snag(far)
		"birch0": return _birch(4, far)
		"birch1": return _birch(12, far)
		"birch2": return _birch(23, far)
		"deadwood": return _birch(31, far, Color(0.62, 0.44, 0.34))
		"palm0": return _palm(1, 5.2, 1.3, far)
		"palm1": return _palm(2, 6.6, 0.7, far)
		"palm2": return _palm(3, 3.6, 2.1, far)
		"banana": return _rosette("tropic", 8, 2.3, 0.95, 1.05, 0.9, far)
		"tropic": return _rosette("tropic", 7, 1.0, 0.5, 0.75, 0.35, far)
		"fern": return _rosette("fern", 8, 0.85, 0.5, 0.55, 0.42, far)
		"broadleaf": return _leafy(4, "leafy", Color(0.36, 0.62, 0.24), 2.2, 4.4, far)
		"autumn": return _leafy(5, "leafy", Color(0.95, 0.55, 0.18), 2.1, 4.2, far)
		"poplar": return _leafy(6, "leafy", Color(0.48, 0.66, 0.24), 1.0, 7.0, far)
		"maple": return _leafy(7, "leafy", Color(0.92, 0.24, 0.13), 1.9, 4.0, far)
		"cherry0": return _leafy(8, "blossom", Color.WHITE, 2.4, 4.3, far)
		"cherry1": return _leafy(9, "blossom", Color(1.05, 0.82, 0.9), 2.0, 5.0, far)
		"bamboo": return _bamboo(far)
		"cactus0": return _cactus(true, far)
		"cactus1": return _cactus(false, far)
		"agave": return _agave()
		"grass", "grass_green", "grass_dry": return _cards(type, 3, 0.75, 0.6)
		"flowers": return _cards("flowers", 3, 0.8, 0.65)
		"bush": return _bush("holly")
		"shrub": return _cards("twigs", 4, 1.3, 1.1)
		"shrub_green": return _bush("leafy", Color(0.34, 0.55, 0.24))
		"scrub": return _bush("leafy", Color(0.62, 0.6, 0.34))
		"azalea": return _bush("leafy", Color(0.3, 0.52, 0.24), "blossom", Color(1.0, 0.62, 0.8))
		"hibiscus": return _bush("leafy", Color(0.26, 0.56, 0.24), "blossom", Color(1.0, 0.4, 0.34))
		"mound": return _stone("snow", 14)
	return _stone("rock", 7)


static func _material(tex: String, bend: float, base := Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("tex", load("res://assets/%s.png" % tex))
	m.set_shader_parameter("bend", bend)
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("under", float(tex in ["branch", "fir", "fir_snow"]))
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


## Conifère : étages de branches le long du tronc. `reach` : largeur au pied, `tall` : hauteur du feuillage.
static func _conifer(seed_: int, tex: String, tiers: int, per_tier: int, reach: float, tall: float, droop: float, far: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	if far:
		tiers = maxi(int(tiers * 0.7), 4)
		per_tier = 5
	var folds := 1 if far else 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tiers:
		var k := float(i) / tiers
		var y := 0.7 * minf(tall / 5.0, 1.0) + pow(k, 0.86) * tall
		var r0 := lerpf(reach, reach * 0.24, k)
		for j in per_tier:
			var yaw := TAU * (j + rng.randf_range(-0.2, 0.2)) / per_tier + i * 0.9
			var tilt := lerpf(-0.22, -0.5, k * k) + rng.randf_range(-0.08, 0.08)
			var r := r0 * rng.randf_range(0.85, 1.12)
			_branch(st, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), Vector3(0, y + rng.randf_range(-0.1, 0.1), 0)), r, maxf(r, reach * 0.42) * (1.35 if far else 0.95), r * droop, folds)
	for j in 3:  # flèche
		_branch(st, Transform3D(Basis(Vector3.UP, TAU * j / 3.0) * Basis(Vector3.RIGHT, 1.35), Vector3(0, tall + 0.3, 0)), reach * 0.42, reach * 0.24, 0.0, folds)
	var m := st.commit()
	m.surface_set_material(0, _material(tex, 1.0))
	return _trunk(m, 0.18 * clampf(tall / 5.0, 0.5, 1.1), tall + 0.2)


## Sapin mort : un fût cassé et des moignons de branches.
static func _snag(far: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var k := Kit.new()
	k.lathe("bark", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.3, -0.6), Vector2(0.21, 0.25), Vector2(0.13, 3.6), Vector2(0.09, 4.3), Vector2(0, 4.7)]), 7, Color(0.8, 0.76, 0.74), true)
	for i in 6 if far else 17:
		var y := rng.randf_range(1.0, 4.2)
		var a := i * 2.4
		var out := Vector3(cos(a), rng.randf_range(-0.25, 0.35), sin(a)).normalized()
		var l := rng.randf_range(0.35, 1.3) * (1.2 - y * 0.18)
		k.lathe("bark", Transform3D(Basis(Quaternion(Vector3.UP, out)), Vector3(0, y, 0)), PackedVector2Array([Vector2(0.05, 0), Vector2(0.015, l)]), 4, Color(0.7, 0.66, 0.64), true)
	return _solo(k, "bark")


static func _solo(k: Kit, mat: String) -> ArrayMesh:
	var m := k.to_mesh()
	m.surface_set_material(0, Mats.world(mat))
	return m


## Palmier : tronc courbé, couronne de palmes retombantes et noix de coco.
static func _palm(seed_: int, tall: float, lean: float, far: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var k := Kit.new()
	var at := func(t: float) -> Vector3: return Vector3(lean * t * t, tall * t - 0.4 * (1.0 - t), 0.25 * lean * sin(t * 2.4))
	var n := 5 if far else 11
	for i in n:
		var a: Vector3 = at.call(float(i) / n)
		var b: Vector3 = at.call((i + 1.0) / n)
		var r := lerpf(0.2, 0.11, float(i) / n) * (1.5 if i == 0 else 1.0)
		var tone := rng.randf_range(0.86, 1.08)
		k.lathe("bark", Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), a), PackedVector2Array([Vector2(r, -0.02), Vector2(r * 0.8, a.distance_to(b))]), 7, Color(1.15, 1.02, 0.84) * tone, true)
	var top: Vector3 = at.call(1.0)
	for i in 0 if far else 5:
		k.ball("bark", Transform3D(Basis(), top + Vector3(cos(i * 1.3) * 0.2, -0.12, sin(i * 1.3) * 0.2)), Vector3.ONE * 0.13, Color(0.66, 0.5, 0.34), 7)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fronds := 9 if far else 17
	for i in fronds:
		var up := 0.75 - 1.0 * (float(i) / fronds)
		var l := rng.randf_range(2.1, 2.7) * (0.85 if up > 0.5 else 1.0)
		_branch(st, Transform3D(Basis(Vector3.UP, i * 2.4 + rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, up), top), l, l * 0.52, l * rng.randf_range(0.42, 0.62), 2 if far else 4)
	var m := st.commit()
	m.surface_set_material(0, _material("palm", 1.0))
	return _append(m, k, "bark")


## Touffe de grandes feuilles partant du sol : bananier, fougère, plante tropicale.
static func _rosette(tex: String, count: int, length: float, width: float, tilt: float, droop: float, far: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var l := length * rng.randf_range(0.75, 1.1)
		_branch(st, Transform3D(Basis(Vector3.UP, i * 2.4 + rng.randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, tilt + rng.randf_range(-0.25, 0.25)), Vector3(0, -0.05, 0)), l, width * l / length, droop * l / length, 1 if far else 3)
	var m := st.commit()
	m.surface_set_material(0, _material(tex, 0.6))
	return m


## Feuillu : tronc ramifié et masses de feuilles ou de fleurs.
static func _leafy(seed_: int, tex: String, base: Color, wide: float, tall: float, far: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var k := Kit.new()
	var bark := Color(0.8, 0.66, 0.62) if tex == "blossom" else Color(1, 0.95, 0.9)
	var fork := Vector3(rng.randf_range(-0.2, 0.2), tall * (0.36 if tall / wide < 4.0 else 0.2), rng.randf_range(-0.2, 0.2))
	k.limb("bark", Vector3(0, -0.5, 0), fork, 0.25, 0.17, bark, 8)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var masses := 9 if tall / wide < 4.0 else 12
	for i in masses:
		var h := (i + 0.5) / masses
		var a := i * 2.4
		var ring := wide * 0.62 * sin(PI * clampf(h * 0.85 + 0.2, 0.0, 1.0))
		var c := Vector3(cos(a) * ring, tall * ((0.5 + 0.48 * h) if tall / wide < 4.0 else (0.22 + 0.76 * h)), sin(a) * ring)
		if not far and i % 2 == 0:
			k.limb("bark", fork, c, 0.12, 0.04, bark, 5)
		var size := wide * rng.randf_range(0.42, 0.56) * (1.0 if tall / wide < 4.0 else lerpf(1.7, 0.8, h))
		for j in 5 if far else 11:
			var dir := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.25, rng.randfn()).normalized()
			_card(st, c + dir * size * 0.5, dir, size * (1.35 if far else 1.0), rng.randf() * TAU, 0.7)
	var m := st.commit()
	m.surface_set_material(0, _material(tex, 0.7, base))
	return _append(m, k, "bark")


static func _card(st: SurfaceTool, c: Vector3, dir: Vector3, half: float, spin: float, soft: float) -> void:
	var b := (Basis(Quaternion(Vector3.BACK, dir)) if dir.z > -0.99 else Basis.IDENTITY) * Basis(Vector3.BACK, spin)
	var x := b.x * half
	var y := b.y * half
	var n := [dir, dir, dir]
	_tri(st, [c - x - y, c - x + y, c + x + y], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)], [soft * 0.4, soft, soft], n)
	_tri(st, [c - x - y, c + x + y, c + x - y], [Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)], [soft * 0.4, soft, soft * 0.4], n)


static func _bamboo(far: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var k := Kit.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6 if far else 10:
		var root := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i / 10.0) * 0.75
		var lean := Vector3(root.x * 0.5 + rng.randf_range(-0.3, 0.3), 0, root.z * 0.5 + rng.randf_range(-0.3, 0.3))
		var h := rng.randf_range(4.6, 7.0)
		var tone := Color(0.42, 0.66, 0.26).lerp(Color(0.72, 0.76, 0.34), rng.randf())
		var joints := 3 if far else 6
		var last := root - Vector3(0, 0.4, 0)
		for j in joints:
			var t := (j + 1.0) / joints
			var p := root + lean * t * t * 2.0 + Vector3(0, h * t, 0)
			var r := lerpf(0.065, 0.03, t)
			k.lathe("plain", Transform3D(Basis(Quaternion(Vector3.UP, (p - last).normalized())), last), PackedVector2Array([Vector2(r * 1.25, 0), Vector2(r, 0.06), Vector2(r, last.distance_to(p) - 0.02), Vector2(r * 1.25, last.distance_to(p))]), 4 if far else 5, tone, true)
			if t > 0.4:
				for q in 1 if far else 2:
					var dir := Vector3(rng.randfn(), 0.25, rng.randfn()).normalized()
					_card(st, p + dir * 0.45, dir, 1.0 if far else 0.72, rng.randf_range(-0.4, 0.4), 0.9)
			last = p
	var m := st.commit()
	m.surface_set_material(0, _material("bamboo", 1.0))
	return _append(m, k, "plain")


## Cactus candélabre, ou figuier de Barbarie.
static func _cactus(tall: bool, far: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var k := Kit.new()
	var green := Color(0.36, 0.52, 0.26)
	var sides := 10 if far else 22
	if tall:
		var pillar := func(a: Vector3, b: Vector3, r: float) -> void:
			var l := a.distance_to(b)
			k.lathe("thatch", Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), a), PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r, 0.2), Vector2(r, l - r), Vector2(r * 0.8, l - r * 0.4), Vector2(r * 0.4, l - r * 0.06), Vector2(0, l)]), sides, green, true, 0.0 if far else 0.16)
		pillar.call(Vector3(0, -0.4, 0), Vector3(0, 4.2, 0), 0.32)
		for arm: Array in [[0.3, 1.5, 2.9], [3.5, 2.0, 3.5], [1.9, 2.4, 3.2]]:
			var out := Vector3(cos(arm[0]), 0, sin(arm[0]))
			k.limb("thatch", Vector3(0, arm[1], 0) + out * 0.2, Vector3(0, arm[1] + 0.12, 0) + out * 0.85, 0.2, 0.21, green, 9)
			pillar.call(Vector3(0, arm[1] + 0.02, 0) + out * 0.85, Vector3(0, arm[2], 0) + out * 0.9, 0.22)
		for i in 0 if far else 7:
			k.ball("thatch", Transform3D(Basis(), Vector3(cos(i * 0.9) * 0.12, 4.18, sin(i * 0.9) * 0.12)), Vector3.ONE * 0.07, Color(0.96, 0.5, 0.62), 5)
	else:
		var todo := [[Vector3(0, -0.2, 0), 0.0, 0]]
		while not todo.is_empty():
			var t: Array = todo.pop_back()
			var turn := Basis(Vector3.UP, rng.randf_range(-0.9, 0.9)) * Basis(Vector3.BACK, t[1])
			var r: float = 0.5 - 0.08 * t[2]
			var c: Vector3 = t[0] + turn.y * r * 0.9
			k.ball("plain", Transform3D(turn, c), Vector3(r * 0.72, r, 0.13), green.lerp(Color(0.5, 0.62, 0.3), rng.randf()), 7 if far else 12)
			if t[2] < 2:
				for s: float in [-0.7, 0.65]:
					todo.append([c + (turn * Basis(Vector3.BACK, s)).y * r * 0.85, t[1] + s, t[2] + 1])
			elif not far:
				k.ball("plain", Transform3D(turn, c + turn.y * r), Vector3.ONE * 0.09, Color(0.9, 0.24, 0.36), 6)
	return _solo(k, "thatch" if tall else "plain")


static func _agave() -> ArrayMesh:
	var k := Kit.new()
	for i in 20:
		var a := i * 2.4
		var up := lerpf(0.25, 1.3, i / 20.0)
		var dir := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
		var b := Basis(Quaternion(Vector3.UP, dir))
		k.lathe("plain", Transform3D(b.scaled_local(Vector3(1, 1, 0.4)), Vector3(0, -0.05, 0)), PackedVector2Array([Vector2(0.06, 0), Vector2(0.09, 0.3), Vector2(0, 0.85)]), 4, Color(0.5, 0.66, 0.5).lerp(Color(0.62, 0.72, 0.42), float(i % 4) / 3.0))
	return _solo(k, "plain")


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
static func _birch(seed_: int, far: bool, dead := Color.TRANSPARENT) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var detailed := not far
	var k := Kit.new()
	var todo := [[Vector3(0, -0.4, 0), Vector3(0.04, 1, 0.02).normalized(), 2.6, 0.13, 0]]
	while not todo.is_empty():
		var t: Array = todo.pop_back()
		var end: Vector3 = t[0] + t[1] * t[2]
		var depth: int = t[4]
		var axis: Vector3 = t[1]
		var basis := Basis(Quaternion(Vector3.UP, axis))
		var tone := Color(0.86, 0.85, 0.84) if depth < 2 else Color(0.42, 0.34, 0.32)
		if dead.a > 0.0:
			tone = dead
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


static func _bush(tex: String, base := Color.WHITE, bloom := "", bloom_tint := Color.WHITE) -> ArrayMesh:
	var m := ArrayMesh.new()
	for layer: Array in [[tex, base, 11, 0.32], [bloom, bloom_tint, 7, 0.4]]:
		if layer[0] == "":
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = 9 + layer[2]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in layer[2]:
			var dir := Vector3(rng.randfn(), absf(rng.randfn()) * 0.7 + 0.15, rng.randfn()).normalized()
			_card(st, dir * float(layer[3]) + Vector3(0, 0.3, 0), dir, 0.52 if layer[0] == tex else 0.34, rng.randf() * TAU, 0.7)
		st.commit(m)
		m.surface_set_material(m.get_surface_count() - 1, _material(layer[0], 0.5, layer[1]))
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
