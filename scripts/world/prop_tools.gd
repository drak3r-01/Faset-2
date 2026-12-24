class_name PropTools
## Outils communs aux objets du décor : repères, volumes solides, ancrage au sol.

const DARK := Color("5a4636")
const WARM := Color("ffb35c")
const IRON := Color(0.12, 0.14, 0.18)
const BULBS: Array[Color] = [Color("ff5a4a"), Color("ffd34a"), Color("5ad86a"), Color("4aa8ff"), Color("ff7ad0")]

var kit := Kit.new()
var flora := Flora.new()
var root: Node3D
var solid: StaticBody3D
var slippery: StaticBody3D
var terrain: Terrain
var rng := RandomNumberGenerator.new()
var taken := {}  ## cases de 1 m occupées par un volume : la végétation les évite
var feet: Array[Array] = []  ## [type, point du dessous] : contrôlés par les tests
var landings: Array[Array] = []  ## [type, bout, sens de sortie] des passages

var _type := ""


## [x, z] : posé sur le sol. [x, y, z] : hauteur imposée. « dy » décale.
func _point(v: Variant, dy := 0.0) -> Vector3:
	var p := MapFile.vec3(v)
	if v is Array and v.size() == 2:
		p.y = terrain.height(p.x, p.z)
		if terrain.frozen:
			p.y = maxf(p.y, terrain.water_level)
	return p + Vector3(0, dy, 0)


func _frame(o: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(_num(o, "rot", 0.0, -3600, 3600))), _point(o.get("pos"), _num(o, "dy", 0.0, -100, 100)))


## Repère d'un objet posé : incliné selon la pente, pour qu'aucun côté ne flotte.
## `w` et `d` : emprise au sol, dont les quatre coins sont contrôlés par les tests.
func _laid(o: Dictionary, w: float, d: float) -> Transform3D:
	var xf := _frame(o)
	var p := xf.origin
	if absf(p.y - terrain.height(p.x, p.z)) < 0.05:
		var side := xf.basis.x * maxf(w, 1.0) * 0.5
		var front := xf.basis.z * maxf(d, 1.0) * 0.5
		var ends: Array[Vector3] = []
		for q: Vector3 in [p - side, p + side, p - front, p + front]:
			ends.append(Vector3(q.x, terrain.height(q.x, q.z), q.z))
		var x := (ends[1] - ends[0]).normalized()
		var up := (ends[3] - ends[2]).cross(x).normalized()
		xf = Transform3D(Basis(x, up, x.cross(up)), Vector3(p.x, minf(p.y, (ends[0].y + ends[1].y + ends[2].y + ends[3].y) * 0.25), p.z))
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			_foot(xf, x * w, -0.15, z * d)
	return xf


func _num(o: Dictionary, key: String, fallback: float, lo := 0.05, hi := 100.0) -> float:
	var v: Variant = o.get(key, fallback)
	return clampf(v, lo, hi) if v is float or v is int else fallback


func _size(o: Dictionary, fallback: Vector3) -> Vector3:
	return MapFile.vec3(o.get("size"), fallback).clamp(Vector3.ONE * 0.05, Vector3.ONE * 120.0)


func _color(o: Dictionary, fallback := Color.WHITE) -> Color:
	return Color.from_string(str(o.get("color", "")), fallback)


func _mat(o: Dictionary, fallback: String) -> String:
	var id := str(o.get("mat", fallback))
	return id if Mats.WORLD.has(id) or id == "glow" else fallback


func _at(xf: Transform3D, x: float, y: float, z: float, basis := Basis.IDENTITY) -> Transform3D:
	return xf * Transform3D(basis, Vector3(x, y, z))


## Assombrit ou éclaircit sans toucher à l'alpha (qui code le balancement au vent).
static func shade(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


## Profondeur à descendre sous `xf` pour que l'objet soit enterré tout autour,
## même en pente. Un objet posé en hauteur (sur un plancher) n'est pas prolongé.
func _depth(xf: Transform3D, rx: float, rz := -1.0) -> float:
	var y := xf.origin.y
	if y - terrain.height(xf.origin.x, xf.origin.z) > 1.0:
		return 0.0
	rz = rx if rz < 0.0 else rz
	var low := y
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		var p := xf * Vector3(q.x * rx, 0, q.y * rz)
		low = minf(low, terrain.height(p.x, p.z))
	return y - low + 0.35


func _foot(xf: Transform3D, x := 0.0, y := 0.0, z := 0.0) -> void:
	feet.append([_type, xf * Vector3(x, y, z)])


func _mark(xf: Transform3D, sx: float, sz: float) -> void:
	for i in int(sx) + 2:
		for j in int(sz) + 2:
			var p := xf * Vector3((i / (int(sx) + 1.0) - 0.5) * sx, 0, (j / (int(sz) + 1.0) - 0.5) * sz)
			taken[Vector2i(floori(p.x), floori(p.z))] = true


func _box3(mat: String, xf: Transform3D, x: float, y: float, z: float, sx: float, sy: float, sz: float, color := Color.WHITE, basis := Basis.IDENTITY) -> void:
	kit.box(mat, _at(xf, x, y, z, basis), Vector3(sx, sy, sz), color, 0.04)


func _solid3(mat: String, xf: Transform3D, x: float, y: float, z: float, sx: float, sy: float, sz: float, color := Color.WHITE, basis := Basis.IDENTITY) -> void:
	_solid_box(mat, _at(xf, x, y, z, basis), Vector3(sx, sy, sz), color, 0.04)


## Bourrelet de neige au pied d'une construction : elle paraît plantée là depuis longtemps.
func _drift(xf: Transform3D, w: float, d: float) -> void:
	for side: Array in [[0, 1, w], [0, -1, w], [1, 0, d], [-1, 0, d]]:
		var length: float = side[2]
		var n := maxi(int(length / 1.5), 1)
		for i in n:
			var along := ((i + 0.5) / n - 0.5) * length
			var p := xf * (Vector3(along, 0, side[1] * (d * 0.5 + 0.1)) if side[0] == 0 else Vector3(side[0] * (w * 0.5 + 0.1), 0, along))
			var ground := terrain.height(p.x, p.z)
			if ground > xf.origin.y + 0.5:
				continue  # adossé à une pente : la neige entrerait dans le bâtiment
			p.y = ground - 0.05
			var s := rng.randf_range(0.7, 1.15)
			if not Biome.snowy():  # touffes d'herbe au lieu de la neige
				if Biome.current.plants and rng.randf() < 0.6:
					flora.add(Biome.current.plants[0][0], Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s * 0.7), p))
				continue
			flora.add("mound", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s * 0.8)), p))


func _collide(shape: Shape3D, xf: Transform3D, ice := false) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	(slippery if ice else solid).add_child(cs)
	if shape is BoxShape3D:
		_mark(xf, shape.size.x, shape.size.z)
	elif shape is CylinderShape3D:
		_mark(xf, shape.radius * 2.0, shape.radius * 2.0)


func _collide_box(xf: Transform3D, size: Vector3, ice := false) -> void:
	var s := BoxShape3D.new()
	s.size = size
	_collide(s, xf, ice)


func _collide_cylinder(xf: Transform3D, radius: float, h: float, ice := false) -> void:
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = h
	_collide(s, _at(xf, 0, h * 0.5, 0), ice)


func _solid_box(mat: String, xf: Transform3D, size: Vector3, color := Color.WHITE, bevel := 0.05) -> void:
	kit.box(mat, xf, size, color, bevel)
	_collide_box(xf, size, mat == "ice")


## Rebord de neige : dépasse sur les côtés, arasé sur le dessus réellement solide.
func _snow_cap(xf: Transform3D, w: float, d: float, thick := 0.16) -> void:
	kit.box("snow", _at(xf, 0, 0.03 - thick * 0.5, 0), Vector3(w + 0.14, thick, d + 0.14), Color.WHITE, thick * 0.45)


func _light(pos: Vector3, color: Color, energy: float, reach: float, group := "lamps") -> void:
	if DisplayServer.get_name() == "headless":
		return
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_volumetric_fog_energy = 1.4
	l.distance_fade_enabled = true
	l.distance_fade_begin = 55.0
	l.distance_fade_length = 20.0
	l.add_to_group(group)
	root.add_child(l)


## Repère orienté le long du segment a → b (axe -Z vers b), centré.
func _along(a: Vector3, b: Vector3) -> Transform3D:
	var dir := b - a
	if Vector2(dir.x, dir.z).length() < 0.05:
		dir = Vector3(0, 0, -1)
	return Transform3D(Basis.looking_at(dir.normalized()), (a + b) * 0.5)


func _ends(o: Dictionary) -> Array[Vector3]:
	var dy := _num(o, "dy", 0.0, -100, 100)
	return [_point(o.get("from"), dy), _point(o.get("to"), dy)]


## Bouts d'un passage : à hauteur imposée, ou affleurant le sol pour ne pas faire de marche.
func _landing(o: Dictionary) -> Array[Vector3]:
	var e := _ends(o)
	for i in 2:
		if o.get(["from", "to"][i], []).size() == 2:
			e[i].y += 0.1
	return e


func _bulbs(a: Vector3, b: Vector3, sag: float) -> void:
	var length := a.distance_to(b)
	var n := maxi(int(length / 0.55), 2)
	var last := a
	for i in range(1, n + 1):
		var k := float(i) / n
		var p := a.lerp(b, k) - Vector3(0, sin(k * PI) * length * sag, 0)
		kit.box("clean", _along(last, p), Vector3(0.025, 0.025, last.distance_to(p)), Color(0.05, 0.08, 0.06), 0.0)
		kit.box("glow", Transform3D(Basis.IDENTITY, p - Vector3(0, 0.08, 0)), Vector3(0.1, 0.14, 0.1), BULBS[i % BULBS.size()], 0.04)
		last = p
