class_name Props
## Objets posables dans une map. Pour en ajouter un : écrire une fonction ici
## et l'inscrire dans TYPES. `o` est l'objet lu dans le fichier de la map.

const DARK := Color("5a4636")
const WARM := Color("ffb35c")
const BULBS: Array[Color] = [Color("ff5a4a"), Color("ffd34a"), Color("5ad86a"), Color("4aa8ff"), Color("ff7ad0")]

var TYPES := {
	"box": _box, "cylinder": _cylinder, "bridge": _bridge, "stairs": _stairs, "platform": _platform,
	"wall": _wall, "tower": _tower, "cabin": _cabin, "igloo": _igloo, "fence": _fence,
	"pine": _pine, "rock": _rock, "floe": _floe, "crystal": _crystal, "snowman": _snowman,
	"lamp": _lamp, "lights": _lights, "gift": _gift, "candy": _candy, "bigtree": _bigtree,
	"campfire": _campfire, "cable": _cable, "banner": _banner, "crate": _crate,
}

var kit := Kit.new()
var root: Node3D
var solid: StaticBody3D
var slippery: StaticBody3D
var terrain: Terrain
var rng := RandomNumberGenerator.new()


func place(o: Dictionary) -> void:
	var type := str(o.get("type", ""))
	if TYPES.has(type):
		TYPES[type].call(o)
	else:
		push_warning("Objet inconnu dans la map : « %s »" % type)


# ------------------------------------------------------------------ outils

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


func _collide(shape: Shape3D, xf: Transform3D, ice := false) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	(slippery if ice else solid).add_child(cs)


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


func _light(pos: Vector3, color: Color, energy: float, reach: float) -> void:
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
	l.add_to_group("lamps")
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


# ------------------------------------------------------------ constructions

func _box(o: Dictionary) -> void:
	var size := _size(o, Vector3.ONE)
	var xf := _frame(o)
	var mat := _mat(o, "wood")
	_solid_box(mat, _at(xf, 0, size.y * 0.5, 0), size, _color(o), 0.07)
	if o.get("snow", true) and mat not in ["ice", "snow"]:
		_snow_cap(_at(xf, 0, size.y, 0), size.x, size.z)


func _crate(o: Dictionary) -> void:
	var s := _num(o, "size_m", 1.2)
	var xf := _frame(o)
	_solid_box("wood", _at(xf, 0, s * 0.5, 0), Vector3.ONE * s, Color(1.1, 1.0, 0.9))
	for x: float in [-1, 1]:
		for y: float in [0.06, 0.94]:
			for z: float in [-1, 1]:
				kit.box("wood", _at(xf, 0, y * s, z * s * 0.49), Vector3(s * 1.03, 0.13, 0.08), DARK * 1.4, 0.02)
			kit.box("wood", _at(xf, x * s * 0.49, y * s, 0), Vector3(0.08, 0.13, s * 1.03), DARK * 1.4, 0.02)
	_snow_cap(_at(xf, 0, s, 0), s, s)


func _cylinder(o: Dictionary) -> void:
	var r := _num(o, "radius", 1.0)
	var h := _num(o, "height", 2.0)
	var mat := _mat(o, "stone")
	kit.lathe(mat, _frame(o), PackedVector2Array([Vector2(r, 0), Vector2(r, h - 0.06), Vector2(r - 0.06, h), Vector2(0, h)]), 16, _color(o))
	_collide_cylinder(_frame(o), r, h, mat == "ice")


func _bridge(o: Dictionary) -> void:
	var e := _landing(o)
	var width := _num(o, "width", 2.6)
	var mat := _mat(o, "wood")
	var xf := _along(e[0], e[1])
	var length := e[0].distance_to(e[1])
	_collide_box(_at(xf, 0, -0.15, 0), Vector3(width, 0.3, length), mat == "ice")
	if mat == "wood":
		var n := maxi(int(length / 0.42), 1)
		for i in n:
			var z := (float(i) + 0.5) / n * length - length * 0.5
			var tone := rng.randf_range(0.8, 1.15)
			kit.box("wood", _at(xf, rng.randf_range(-0.05, 0.05), -0.07, z, Basis(Vector3.UP, rng.randf_range(-0.02, 0.02))), Vector3(width + 0.1, 0.14, length / n - 0.04), Color(tone, tone, tone), 0.03)
		for x: float in [-1, 1]:
			kit.box("wood", _at(xf, x * width * 0.38, -0.26, 0), Vector3(0.2, 0.26, length), DARK * 1.5, 0.03)
	else:
		kit.box(mat, _at(xf, 0, -0.2, 0), Vector3(width, 0.4, length), _color(o), 0.08)
	if o.get("rails", true):
		_rails(xf, width, length)


func _rails(xf: Transform3D, width: float, length: float) -> void:
	var posts := maxi(int(length / 2.4), 1)
	for x: float in [-1, 1]:
		for i in posts + 1:
			var z := (float(i) / posts - 0.5) * (length - 0.2)
			var base := _at(xf, x * width * 0.5, 0, z)
			base.basis = Basis(Vector3.UP, xf.basis.get_euler().y)
			kit.box("wood", _at(base, 0, 0.42, 0), Vector3(0.13, 1.1, 0.13), DARK * 1.6, 0.03)
			kit.box("snow", _at(base, 0, 1.0, 0), Vector3(0.18, 0.09, 0.18), Color.WHITE, 0.04)
		for y: float in [0.45, 0.86]:
			kit.box("wood", _at(xf, x * width * 0.5, y, 0), Vector3(0.07, 0.09, length), DARK * 1.8, 0.02)


func _stairs(o: Dictionary) -> void:
	var e := _landing(o)
	var a := e[0]
	var b := e[1]
	var width := _num(o, "width", 2.4)
	var mat := _mat(o, "wood")
	var color := _color(o)
	var slope := _along(a, b)
	var length := a.distance_to(b)
	# on marche sur une rampe lisse ; les marches sont seulement dessinées
	_collide_box(_at(slope, 0, -0.2, 0), Vector3(width, 0.4, length + 0.1), mat == "ice")
	var n := maxi(int(absf(b.y - a.y) / 0.24), 1)
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var yaw := Basis.looking_at(flat.normalized()) if flat.length() > 0.05 else Basis.IDENTITY
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var drop := 0.3 if mat == "wood" else 0.6
		kit.box(mat, Transform3D(yaw, p + Vector3(0, 0.08 - drop * 0.5, 0)), Vector3(width, drop, flat.length() / n + 0.06), color, 0.03)
	if mat == "wood":
		_rails(slope, width, length)


## Plancher sur pilotis ; « pos » donne le dessus du plancher si 3 nombres.
func _platform(o: Dictionary) -> void:
	var size := _size(o, Vector3(5, 0.3, 5))
	var h := _num(o, "height", 0.0, 0.0, 60.0)
	var xf := _at(_frame(o), 0, h, 0)
	var mat := _mat(o, "wood")
	_solid_box(mat, _at(xf, 0, -size.y * 0.5, 0), size, _color(o))
	for x: float in [-1, 1]:
		for z: float in [-1, 1]:
			var top := _at(xf, x * (size.x * 0.5 - 0.25), -size.y, z * (size.z * 0.5 - 0.25))
			var ground := terrain.height(top.origin.x, top.origin.z) - 0.5
			var leg := top.origin.y - ground
			if leg > 0.2:
				_solid_box(mat, _at(top, 0, -leg * 0.5, 0), Vector3(0.34, leg, 0.34), DARK * 1.6 if mat == "wood" else Color.WHITE)
	var open := str(o.get("open", ""))  # côtés sans rambarde : "n", "s", "e", "o"
	if o.get("rails", true):
		for side: Array in [["n", 0, -1], ["s", 0, 1], ["e", 1, 0], ["o", -1, 0]]:
			if side[0] in open:
				continue
			var long := size.x if side[1] == 0 else size.z
			var r := _at(xf, side[1] * size.x * 0.5, 0, side[2] * size.z * 0.5, Basis(Vector3.UP, PI / 2 if side[1] == 0 else 0.0))
			_collide_box(_at(r, 0, 0.45, 0), Vector3(0.1, 0.9, long))
			for y: float in [0.45, 0.86]:
				kit.box("wood", _at(r, 0, y, 0), Vector3(0.09, 0.1, long), DARK * 1.8, 0.02)
			for i in int(long / 1.8) + 2:
				var z := (float(i) / (int(long / 1.8) + 1) - 0.5) * (long - 0.12)
				kit.box("wood", _at(r, 0, 0.45, z), Vector3(0.13, 1.0, 0.13), DARK * 1.6, 0.03)


## Rempart : chemin de ronde sur le dessus et créneaux des deux côtés.
func _wall(o: Dictionary) -> void:
	var a := MapFile.vec3(o.get("from"))
	var b := MapFile.vec3(o.get("to"))
	var ground := minf(terrain.height(a.x, a.z), terrain.height(b.x, b.z)) - 1.5
	var top := _num(o, "top", ground + 6.0, -100, 200)  # altitude du chemin de ronde
	var thick := _num(o, "thick", 2.4)
	var mat := _mat(o, "stone")
	a.y = 0
	b.y = 0
	var length := a.distance_to(b)
	var xf := _along(a, b)
	xf.origin.y = 0
	var h := maxf(top - ground, 0.5)
	var gate := _num(o, "gate", 0.0, 0.0, 30.0)  # largeur du passage au milieu
	if gate > 0.0:
		var side := (length - gate) * 0.5
		var gate_top := _num(o, "gate_top", top - 1.2, -100, 200)
		for s: float in [-1, 1]:
			_solid_box(mat, _at(xf, 0, ground + h * 0.5, s * (gate + side) * 0.5), Vector3(thick, h, side), _color(o))
		if top - gate_top > 0.1:
			_solid_box(mat, _at(xf, 0, (top + gate_top) * 0.5, 0), Vector3(thick, top - gate_top, gate + 0.1), _color(o))
	else:
		_solid_box(mat, _at(xf, 0, ground + h * 0.5, 0), Vector3(thick, h, length), _color(o))
	if not o.get("crenels", true):
		return
	for s: float in [-1, 1]:
		_solid_box(mat, _at(xf, s * (thick * 0.5 - 0.15), top + 0.25, 0), Vector3(0.36, 0.5, length), _color(o))
		var n := maxi(int(length / 2.0), 1)
		for i in n:
			var c := _at(xf, s * (thick * 0.5 - 0.15), top + 0.85, ((i + 0.5) / n - 0.5) * length)
			_solid_box(mat, c, Vector3(0.42, 0.8, 1.0), _color(o))
			_snow_cap(_at(c, 0, 0.4, 0), 0.42, 1.0)


func _tower(o: Dictionary) -> void:
	var xf := _frame(o)
	var r := _num(o, "radius", 3.0)
	var h := _num(o, "height", 8.0)
	var mat := _mat(o, "stone")
	var low := _at(xf, 0, -2.0, 0)
	kit.lathe(mat, low, PackedVector2Array([Vector2(r * 1.12, 0), Vector2(r * 1.06, 3), Vector2(r, 3.4), Vector2(r, h + 1.2), Vector2(r * 1.12, h + 2), Vector2(0, h + 2)]), 16, _color(o))
	_collide_cylinder(low, r * 1.05, h + 2.0, mat == "ice")
	if o.get("roof", false):
		kit.lathe("roof", _at(xf, 0, h, 0), PackedVector2Array([Vector2(r * 1.3, 0), Vector2(r * 0.7, r * 1.0), Vector2(0, r * 2.4)]), 16, _color({"color": o.get("roof_color", "")}, Color(0.75, 0.9, 1.4)))
		_collide_cylinder(_at(xf, 0, h, 0), r * 0.8, r)
	else:
		for i in 10:
			var c := _at(xf, 0, h, 0) * Transform3D(Basis(Vector3.UP, TAU * i / 10.0), Vector3.ZERO)
			_solid_box(mat, _at(c, r * 1.0, 0.45, 0), Vector3(0.4, 0.9, r * 0.36), _color(o))
			_snow_cap(_at(c, r * 1.0, 0.9, 0), 0.4, r * 0.36)
	for i in 4:
		var c := xf * Transform3D(Basis(Vector3.UP, TAU * i / 4.0 + 0.4), Vector3.ZERO)
		kit.box("glow", _at(c, r * 1.0, h * 0.62, 0), Vector3(0.12, 1.1, 0.4), WARM * 0.8, 0.02)


## Chalet. « open » : on peut entrer et traverser.
func _cabin(o: Dictionary) -> void:
	var size := _size(o, Vector3(6, 3, 7))
	var xf := _frame(o)
	var color := _color(o, Color(1, 0.95, 0.9))
	var w := size.x
	var h := size.y
	var d := size.z
	var base := _at(xf, 0, -1.0, 0)
	_solid_box("stone", _at(base, 0, 0.55, 0), Vector3(w + 0.5, 1.3, d + 0.5))  # soubassement : 0,2 m hors sol
	xf = _at(xf, 0, 0.2, 0)
	var is_open: bool = o.get("open") is bool and o.open
	if is_open:
		for x: float in [-1, 1]:
			_solid_box("wood", _at(xf, x * (w * 0.5 - 0.12), h * 0.5, 0), Vector3(0.24, h, d), color)
		for z: float in [-1, 1]:
			var part := (w - 1.9) * 0.5
			for x: float in [-1, 1]:
				_solid_box("wood", _at(xf, x * (0.95 + part * 0.5), h * 0.5, z * (d * 0.5 - 0.12)), Vector3(part, h, 0.24), color)
			_solid_box("wood", _at(xf, 0, (h + 2.3) * 0.5, z * (d * 0.5 - 0.12)), Vector3(1.9, maxf(h - 2.3, 0.1), 0.24), color)
		kit.box("wood", _at(xf, 0, h - 0.05, 0), Vector3(w - 0.3, 0.1, d - 0.3), DARK * 1.6)
		_light(_at(xf, 0, h - 0.7, 0).origin, WARM, 2.2, 7.0)
		kit.box("glow", _at(xf, 0, h - 0.35, 0), Vector3(0.3, 0.35, 0.3), WARM)
	else:
		_solid_box("wood", _at(xf, 0, h * 0.5, 0), Vector3(w, h, d), color)
		kit.box("wood", _at(xf, 0, 1.05, d * 0.5), Vector3(1.1, 2.1, 0.12), Color(0.9, 0.35, 0.3))
		kit.box("wood", _at(xf, 0, 2.2, d * 0.5 + 0.02), Vector3(1.4, 0.16, 0.18), DARK * 1.5)
		kit.lathe("leaf", _at(xf, 0, 1.55, d * 0.5 + 0.1, Basis(Vector3.RIGHT, PI / 2)), PackedVector2Array([Vector2(0.17, 0), Vector2(0.3, 0.05), Vector2(0.17, 0.1)]), 10, Color(0.2, 0.55, 0.3))
	for x: float in [-1, 1]:  # poutres d'angle
		for z: float in [-1, 1]:
			kit.box("wood", _at(xf, x * w * 0.5, h * 0.5, z * d * 0.5), Vector3(0.32, h, 0.32), DARK * 1.5)
	for x: float in [-1, 1]:
		for z: float in [-0.27, 0.27]:
			_window(_at(xf, x * w * 0.5, h * 0.52, z * d, Basis(Vector3.UP, x * PI / 2)))
	for x: float in [-1, 1]:
		_window(_at(xf, x * w * 0.32, h * 0.52, d * 0.5))
		_window(_at(xf, x * w * 0.32, h * 0.52, -d * 0.5, Basis(Vector3.UP, PI)))
	# toit à deux pentes : plancher de combles + deux pans marchables
	var rise := w * 0.42
	var pan := Vector2(w * 0.5 + 0.55, rise * (w * 0.5 + 0.55) / (w * 0.5)).length()
	var tilt := atan2(rise, w * 0.5)
	for s: float in [-1, 1]:
		var r := xf * Transform3D(Basis(Vector3.BACK, -s * tilt), Vector3(s * (w * 0.25 + 0.27), h + rise * 0.5 - 0.23, 0))
		_solid_box("roof", _at(r, 0, 0.05, 0), Vector3(pan, 0.2, d + 1.0), _color({"color": o.get("roof_color", "")}))
		kit.box("snow", _at(r, s * 0.06, 0.2, 0), Vector3(pan - 0.05, 0.24, d + 1.1), Color.WHITE, 0.1)
	for z: float in [-1, 1]:
		_gable(_at(xf, 0, h, z * (d * 0.5 - 0.1)), w, rise, z, color)
	for i in int(d / 0.45):  # glaçons au bord du toit
		for s: float in [-1, 1]:
			var len_ := rng.randf_range(0.15, 0.6)
			kit.lathe("ice", _at(xf, s * (w * 0.5 + 0.5), h - rise * 0.5 / (w * 0.5) * 0.9 - len_ + 0.05, (i + rng.randf()) * 0.45 - d * 0.5), PackedVector2Array([Vector2(0, 0), Vector2(0.06, len_)]), 5)
	if o.get("chimney", true):
		var c := _at(xf, w * 0.25, h + rise * 0.5, -d * 0.22)
		_solid_box("brick", _at(c, 0, 0.7, 0), Vector3(0.8, 2.0, 0.8))
		_snow_cap(_at(c, 0, 1.7, 0), 0.8, 0.8)
		Fx.smoke(root, _at(c, 0, 1.9, 0).origin)
	if o.get("lights", true):
		_bulbs(_at(xf, -w * 0.5 - 0.45, h - 0.3, d * 0.5 + 0.5).origin, _at(xf, 0, h + rise - 0.25, d * 0.5 + 0.5).origin, 0.05)
		_bulbs(_at(xf, 0, h + rise - 0.25, d * 0.5 + 0.5).origin, _at(xf, w * 0.5 + 0.45, h - 0.3, d * 0.5 + 0.5).origin, 0.05)
		_light(_at(xf, 0, 2.4, d * 0.5 + 1.2).origin, WARM, 1.5, 7.0)


func _gable(xf: Transform3D, w: float, rise: float, z: float, color: Color) -> void:
	var v := PackedVector3Array([Vector3(-w * 0.5, 0, 0), Vector3(0, rise, 0), Vector3(w * 0.5, 0, 0)])
	var n := Vector3(0, 0, z)
	if z < 0.0:
		v.reverse()
	kit.add("wood", _at(xf, 0, 0, z * 0.1), v, PackedVector3Array([n, n, n]), color)


func _window(xf: Transform3D) -> void:
	kit.box("glow", xf, Vector3(0.8, 0.9, 0.06), Color(1.0, 0.62, 0.26) * 0.75, 0.01)
	kit.box("wood", xf, Vector3(0.07, 0.95, 0.12), DARK, 0.01)
	kit.box("wood", xf, Vector3(0.85, 0.07, 0.12), DARK, 0.01)
	for s: float in [-1, 1]:
		kit.box("wood", _at(xf, s * 0.45, 0, 0), Vector3(0.1, 1.05, 0.14), DARK * 1.6, 0.01)
		kit.box("wood", _at(xf, 0, s * 0.5, 0), Vector3(1.0, 0.1, 0.18), DARK * 1.6, 0.01)
	kit.box("snow", _at(xf, 0, -0.4, 0.09), Vector3(0.95, 0.12, 0.16), Color.WHITE, 0.05)


func _igloo(o: Dictionary) -> void:
	var xf := _frame(o)
	var r := _num(o, "radius", 2.6)
	var prof := PackedVector2Array()
	for i in 7:
		var a := PI * 0.5 * i / 6.0
		prof.append(Vector2(cos(a) * r, sin(a) * r * 0.85 - 0.1))
	var v := kit.lathe("snow", xf, prof, 16, Color(0.93, 0.97, 1.05))
	var hull := ConvexPolygonShape3D.new()
	hull.points = v
	_collide(hull, xf)
	for i in 5:  # arceau d'entrée
		var a := PI * i / 4.0
		kit.box("snow", _at(xf, cos(a) * 0.85, sin(a) * 1.2 + 0.1, r + 0.1, Basis(Vector3.BACK, a)), Vector3(0.45, 0.75, 1.5), Color.WHITE, 0.12)
	kit.box("plain", _at(xf, 0, 0.5, r - 0.12), Vector3(1.3, 1.3, 0.7), Color(0.08, 0.12, 0.2))
	_collide_box(_at(xf, 0, 0.7, r + 0.1), Vector3(2.0, 1.5, 1.4))


func _fence(o: Dictionary) -> void:
	var a := MapFile.vec3(o.get("from"))
	var b := MapFile.vec3(o.get("to"))
	var n := maxi(int(a.distance_to(b) / 2.0), 1)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		p.y = terrain.height(p.x, p.z)
		q.y = terrain.height(q.x, q.z)
		var xf := _along(p, q)
		var length := p.distance_to(q)
		_collide_box(_at(xf, 0, 0.5, 0), Vector3(0.12, 1.1, length))
		for y: float in [0.4, 0.8]:
			kit.box("wood", _at(xf, 0, y, 0), Vector3(0.07, 0.14, length), DARK * 1.9, 0.02)
		kit.box("wood", Transform3D(Basis.IDENTITY, p + Vector3(0, 0.45, 0)), Vector3(0.16, 1.3, 0.16), DARK * 1.6, 0.03)
		kit.box("snow", Transform3D(Basis.IDENTITY, p + Vector3(0, 1.12, 0)), Vector3(0.22, 0.12, 0.22), Color.WHITE, 0.05)


# ------------------------------------------------------------------ nature

func _pine(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 6.0)
	pine(xf, s)
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.28 * s
	trunk.height = 4.0 * s
	_collide(trunk, _at(xf, 0, 2.0 * s, 0))


func pine(xf: Transform3D, s: float) -> void:
	xf = xf * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(0, -0.2, 0))
	var green := Color(0.13, 0.36, 0.27).lerp(Color(0.2, 0.42, 0.24), rng.randf())
	kit.lathe("wood", xf, PackedVector2Array([Vector2(0.26, 0) * s, Vector2(0.16, 1.7) * s]), 6, DARK * 1.3)
	var tiers := 4 if s > 0.8 else 3
	for i in tiers:
		var k := float(i) / tiers
		var r := lerpf(1.75, 0.65, k) * s * rng.randf_range(0.92, 1.08)
		var y := (1.1 + k * 4.1) * s
		green.a = 1.0 - 0.35 * k - 0.1
		kit.lathe("leaf", _at(xf, 0, y, 0, Basis(Vector3.UP, rng.randf() * TAU)), PackedVector2Array([Vector2(r * 0.25, 0.3 * s), Vector2(r, 0), Vector2(r * 0.55, 0.75 * s), Vector2(0, 1.9 * s)]), 12, green, false, 0.22)


func _rock(o: Dictionary) -> void:
	var xf := _frame(o)
	var r := _num(o, "radius", 1.5)
	var h := _num(o, "height", r * 1.1)
	var mat := _mat(o, "rock")
	var seed_ := int(xf.origin.x * 31.0 + xf.origin.z * 17.0)
	var prof := PackedVector2Array([Vector2(r * 0.95, -0.6), Vector2(r, h * 0.25), Vector2(r * 0.86, h * 0.6), Vector2(r * 0.5, h * 0.93), Vector2(0, h)])
	var v := kit.lathe(mat, xf, prof, 9 if r < 3.0 else 13, _color(o), false, 0.0, 0.17, seed_)
	var hull := ConvexPolygonShape3D.new()
	hull.points = v
	_collide(hull, xf, mat == "ice")


## Plaque de glace flottante, plate et praticable.
func _floe(o: Dictionary) -> void:
	var p := MapFile.vec2(o.get("pos"))
	var r := _num(o, "radius", 4.0)
	var top := _num(o, "top", 0.35, -2.0, 20.0)
	var xf := Transform3D(Basis.IDENTITY, Vector3(p.x, terrain.water_level + top, p.y))
	var prof := PackedVector2Array([Vector2(r * 0.8, -1.6), Vector2(r * 0.97, -0.35), Vector2(r, -0.06), Vector2(r * 0.96, 0)])
	var v := kit.lathe("ice", xf, prof, 11, Color.WHITE, false, 0.0, 0.0)
	kit.lathe("snow", xf, PackedVector2Array([Vector2(r * 0.96, -0.02), Vector2(r * 0.86, 0.03), Vector2(0, 0.03)]), 11)
	var hull := ConvexPolygonShape3D.new()
	hull.points = v
	_collide(hull, xf)


func _crystal(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 8.0)
	for i in 6:
		var h := s * rng.randf_range(1.0, 2.6) * (1.3 if i == 0 else 0.8)
		var r := s * rng.randf_range(0.2, 0.36)
		var lean := Basis(Vector3.UP, TAU * i / 5.0) * Basis(Vector3.RIGHT, 0.0 if i == 0 else rng.randf_range(0.3, 0.7))
		kit.lathe("ice", _at(xf, 0, -0.2, 0, lean), PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r, h * 0.7), Vector2(0, h)]), 6, Color(0.75, 0.95, 1.2))
	_collide_cylinder(xf, s * 0.6, s * 1.8)
	_light(xf.origin + Vector3(0, s * 1.2, 0), Color(0.4, 0.75, 1.0), 1.6, 5.0 * s)


# ------------------------------------------------------------------- décor

func _snowman(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 6.0)
	snowman(kit, "snow", xf, s, Color("d63a3a"))
	_collide_cylinder(xf, 0.55 * s, 1.9 * s)


## Aussi utilisé quand un joueur est transformé en bonhomme de neige.
static func snowman(k: Kit, mat: String, xf: Transform3D, s: float, scarf: Color) -> void:
	for ball: Array in [[0.42, 0.55], [1.12, 0.42], [1.66, 0.3]]:
		var prof := PackedVector2Array()
		for i in 7:
			var a := PI * (i / 6.0 - 0.5)
			prof.append(Vector2(cos(a), sin(a)) * ball[1] * s)
		k.lathe(mat, xf.translated_local(Vector3(0, ball[0] * s, 0)), prof, 12, Color(0.96, 0.98, 1.0), true)
	var flat := "clean" if mat == "snow" else mat
	k.lathe(flat, xf.translated_local(Vector3(0, 1.4 * s, 0)), PackedVector2Array([Vector2(0.27, -0.06) * s, Vector2(0.35, 0) * s, Vector2(0.27, 0.07) * s]), 12, scarf)
	k.lathe(flat, xf.translated_local(Vector3(0, 1.68, 0.27) * s) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), PackedVector2Array([Vector2(0.06, 0) * s, Vector2(0, 0.36) * s]), 6, Color("ff8a2a"))
	for x: float in [-0.11, 0.11]:
		k.box(flat, xf.translated_local(Vector3(x, 1.77, 0.27) * s), Vector3.ONE * 0.06 * s, Color("15161c"))
	for y: float in [0.95, 1.12, 1.28]:
		k.box(flat, xf.translated_local(Vector3(0, y, 0.41) * s), Vector3.ONE * 0.06 * s, Color("15161c"))
	k.lathe(flat, xf.translated_local(Vector3(0, 1.9, 0) * s), PackedVector2Array([Vector2(0.36, 0) * s, Vector2(0.36, 0.05) * s, Vector2(0.21, 0.05) * s, Vector2(0.2, 0.36) * s, Vector2(0, 0.36) * s]), 10, Color("23242e"))


func _lamp(o: Dictionary) -> void:
	var xf := _frame(o)
	var iron := Color(0.12, 0.14, 0.18)
	kit.lathe("clean", xf, PackedVector2Array([Vector2(0.2, -0.3), Vector2(0.16, 0.3), Vector2(0.06, 0.4), Vector2(0.05, 2.9), Vector2(0.17, 3.0)]), 8, iron)
	kit.box("glow", _at(xf, 0, 3.2, 0), Vector3(0.26, 0.4, 0.26), WARM * 1.2, 0.03)
	kit.lathe("plain", _at(xf, 0, 3.4, 0), PackedVector2Array([Vector2(0.3, 0), Vector2(0.06, 0.25), Vector2(0, 0.35)]), 6, iron)
	_collide_cylinder(xf, 0.14, 3.6)
	_light(_at(xf, 0, 3.15, 0).origin, WARM, 3.2, 11.0)


func _lights(o: Dictionary) -> void:
	var e := _ends(o)
	_bulbs(e[0], e[1], _num(o, "sag", 0.12, 0.0, 0.5))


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


func _gift(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 5.0)
	var color := _color(o, BULBS[rng.randi() % BULBS.size()])
	var ribbon := Color(1, 0.95, 0.8) if color.r < 0.95 or color.g > 0.8 else Color(1, 0.85, 0.35)
	_solid_box("clean", _at(xf, 0, 0.45 * s, 0), Vector3(1, 0.9, 1) * s, color * 0.85, 0.04)
	kit.box("clean", _at(xf, 0, 0.455 * s, 0), Vector3(1.02, 0.92, 0.2) * s, ribbon, 0.04)
	kit.box("clean", _at(xf, 0, 0.455 * s, 0), Vector3(0.2, 0.92, 1.02) * s, ribbon, 0.04)
	for r: float in [-0.5, 0.5]:
		kit.box("clean", _at(xf, r * 0.32 * s, 1.0 * s, 0, Basis(Vector3.BACK, r)), Vector3(0.36, 0.14, 0.16) * s, ribbon, 0.06)


func _candy(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 6.0)
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(Vector2(0, i * 0.3))
	for i in range(1, 8):
		var a := PI * i / 7.0
		pts.append(Vector2(0.4 - cos(a) * 0.4, 2.4 + sin(a) * 0.4))
	for i in pts.size() - 1:
		var mid := (pts[i] + pts[i + 1]) * 0.5 * s
		var dir := pts[i + 1] - pts[i]
		kit.box("clean", _at(xf, mid.x, mid.y, 0, Basis(Vector3.BACK, dir.angle() - PI / 2)), Vector3(0.2, dir.length() * 1.15, 0.2) * s, Color("e8343e") if i % 2 else Color(1, 0.98, 0.96), 0.06)
	_collide_cylinder(xf, 0.14 * s, 2.6 * s)


func _bigtree(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 2.4, 0.5, 6.0)
	var green := Color(0.1, 0.34, 0.24, 0.96)
	kit.lathe("wood", xf, PackedVector2Array([Vector2(0.35, -0.3) * s, Vector2(0.25, 1.2) * s]), 8, DARK * 1.3)
	for i in 6:
		var k := i / 6.0
		var r := lerpf(2.3, 0.6, k) * s
		var y := (0.8 + k * 4.4) * s
		kit.lathe("leaf", _at(xf, 0, y, 0, Basis(Vector3.UP, i * 0.7)), PackedVector2Array([Vector2(r * 0.3, 0.25 * s), Vector2(r, 0), Vector2(r * 0.55, 0.6 * s), Vector2(0, 1.5 * s)]), 18, green, false, 0.13)
		var n := int(r * 5.0)
		for j in n:
			var a := TAU * j / n + i
			kit.box("glow", _at(xf, cos(a) * r * 0.93, y + 0.06, sin(a) * r * 0.93), Vector3.ONE * 0.17, BULBS[(i + j) % BULBS.size()], 0.07)
	for i in 5:
		var a := TAU * i / 5.0
		kit.box("glow", _at(xf, 0, 6.6 * s, 0, Basis(Vector3.BACK, a)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.13 * s, 0)), Vector3(0.09, 0.36, 0.08) * s, Color(1, 0.8, 0.3), 0.03)
	_collide_cylinder(xf, 0.9 * s, 2.0 * s)
	_light(_at(xf, 0, 2.6 * s, 2.6 * s).origin, WARM, 3.0, 9.0 * s)


func _campfire(o: Dictionary) -> void:
	var xf := _frame(o)
	for i in 8:
		var a := TAU * i / 8.0
		kit.box("rock", _at(xf, cos(a) * 0.65, 0.1, sin(a) * 0.65, Basis(Vector3.UP, a)), Vector3(0.32, 0.32, 0.4), Color.WHITE, 0.1)
	for i in 4:
		kit.box("plain", _at(xf, 0, 0.22, 0, Basis(Vector3.UP, i * PI / 4) * Basis(Vector3.RIGHT, 0.35)), Vector3(0.14, 0.14, 1.0), Color(0.2, 0.12, 0.08))
	_collide_cylinder(xf, 0.6, 0.5)
	_light(xf.origin + Vector3(0, 0.9, 0), Color(1, 0.5, 0.18), 4.0, 10.0)
	Fx.fire(root, xf.origin + Vector3(0, 0.25, 0))


## Télésiège : pylônes, câble et sièges, purement décoratif sauf les pylônes.
func _cable(o: Dictionary) -> void:
	var e := _ends(o)
	var h := _num(o, "height", 9.0)
	var n := int(_num(o, "pylons", 3, 2, 12))
	var steel := Color(0.35, 0.42, 0.5)
	var tops: Array[Vector3] = []
	for i in n:
		var p := e[0].lerp(e[1], float(i) / (n - 1))
		p.y = terrain.height(p.x, p.z)
		var xf := _along(Vector3(e[0].x, 0, e[0].z), Vector3(e[1].x, 0, e[1].z))
		xf.origin = p
		kit.lathe("clean", xf, PackedVector2Array([Vector2(0.4, -1), Vector2(0.2, h)]), 8, steel)
		kit.box("clean", _at(xf, 0, h, 0), Vector3(3.6, 0.25, 0.3), steel * 1.2)
		_collide_cylinder(xf, 0.35, h)
		tops.append(_at(xf, 0, h + 0.15, 0).origin)
	var side := _along(Vector3(e[0].x, 0, e[0].z), Vector3(e[1].x, 0, e[1].z)).basis.x * 1.6
	for i in n - 1:
		for s: float in [-1, 1]:
			var a := tops[i] + side * s
			var b := tops[i + 1] + side * s
			kit.box("clean", _along(a, b), Vector3(0.05, 0.05, a.distance_to(b)), Color(0.08, 0.09, 0.1), 0.0)
			for j in int(a.distance_to(b) / 9.0):
				var c := Transform3D(_along(a, b).basis, a.lerp(b, (j + 0.5) / (a.distance_to(b) / 9.0)))
				c.basis = Basis(Vector3.UP, c.basis.get_euler().y)
				kit.box("clean", _at(c, 0, -0.8, 0), Vector3(0.07, 1.6, 0.07), steel, 0.01)
				kit.box("clean", _at(c, 0, -1.65, 0), Vector3(1.3, 0.1, 0.5), Color("d6453a"), 0.03)
				kit.box("clean", _at(c, 0, -1.35, 0.25), Vector3(1.3, 0.6, 0.08), Color("d6453a"), 0.03)


func _banner(o: Dictionary) -> void:
	var xf := _frame(o)
	var h := _num(o, "height", 4.0)
	kit.lathe("wood", xf, PackedVector2Array([Vector2(0.08, -0.5), Vector2(0.06, h)]), 6, DARK * 1.4)
	kit.box("wood", _at(xf, 0, h - 0.1, 0), Vector3(1.3, 0.08, 0.08), DARK * 1.4, 0.02)
	var color := _color(o, Color("c8323c"))
	for i in 4:
		color.a = 1.0 - 0.14 * (i + 1)
		kit.box("clean", _at(xf, 0, h - 0.42 - i * 0.52, 0.07), Vector3(1.05, 0.54, 0.03), color, 0.0)
	color.a = 0.6
	kit.box("clean", _at(xf, 0, h - 1.1, 0.1), Vector3(0.36, 0.36, 0.02), Color(1, 0.9, 0.6, 0.65), 0.0)
	_collide_cylinder(xf, 0.1, h)
