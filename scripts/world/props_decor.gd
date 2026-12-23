class_name PropsDecor
extends PropsNature
## Petit décor et couverts.


func _crate(o: Dictionary) -> void:
	var s := _num(o, "size_m", 1.2)
	var xf := _frame(o)
	_solid_box("wood", _at(xf, 0, s * 0.5, 0), Vector3.ONE * s, Color(1.1, 1.0, 0.9))
	for x: float in [-1, 1]:
		for y: float in [0.06, 0.94]:
			for z: float in [-1, 1]:
				kit.box("wood", _at(xf, 0, y * s, z * s * 0.49), Vector3(s * 1.03, 0.13, 0.08), shade(DARK, 1.4), 0.02)
			kit.box("wood", _at(xf, x * s * 0.49, y * s, 0), Vector3(0.08, 0.13, s * 1.03), shade(DARK, 1.4), 0.02)
	_snow_cap(_at(xf, 0, s, 0), s, s)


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
	kit.box("glow", _at(xf, 0, 3.2, 0), Vector3(0.26, 0.4, 0.26), shade(WARM, 1.2), 0.03)
	kit.lathe("plain", _at(xf, 0, 3.4, 0), PackedVector2Array([Vector2(0.3, 0), Vector2(0.06, 0.25), Vector2(0, 0.35)]), 6, iron)
	_collide_cylinder(xf, 0.14, 3.6)
	_light(_at(xf, 0, 3.15, 0).origin, WARM, 3.2, 11.0)


func _lights(o: Dictionary) -> void:
	var e := _ends(o)
	_bulbs(e[0], e[1], _num(o, "sag", 0.12, 0.0, 0.5))


func _gift(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 5.0)
	var color := _color(o, BULBS[rng.randi() % BULBS.size()])
	var ribbon := Color(1, 0.95, 0.8) if color.r < 0.95 or color.g > 0.8 else Color(1, 0.85, 0.35)
	_solid_box("clean", _at(xf, 0, 0.45 * s, 0), Vector3(1, 0.9, 1) * s, shade(color, 0.85), 0.04)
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
	kit.lathe("wood", xf, PackedVector2Array([Vector2(0.35, -0.3) * s, Vector2(0.25, 1.2) * s]), 8, shade(DARK, 1.3))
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
	_light(xf.origin + Vector3(0, 0.9, 0), Color(1, 0.5, 0.18), 2.6, 10.0, "fires")
	Fx.fire(root, xf.origin + Vector3(0, 0.25, 0))


## Télésiège complet : une gare à chaque bout, des pylônes, le câble et ses sièges.
func _cable(o: Dictionary) -> void:
	var e := _ends(o)
	var h := _num(o, "height", 9.0)
	var n := int(_num(o, "pylons", 3, 1, 12))
	var steel := Color(0.35, 0.42, 0.5)
	var line := _along(Vector3(e[0].x, 0, e[0].z), Vector3(e[1].x, 0, e[1].z))
	var side := line.basis.x * 1.6
	var tops: Array[Vector3] = [_lift_station(e[0], line.basis)]
	for i in n:
		var p := e[0].lerp(e[1], (i + 1.0) / (n + 1.0))
		p.y = terrain.height(p.x, p.z)
		var xf := Transform3D(line.basis, p)
		kit.lathe("clean", xf, PackedVector2Array([Vector2(0.55, -1.2), Vector2(0.45, 0.3), Vector2(0.22, h)]), 10, steel)
		_box3("clean", xf, 0, h, 0, 3.8, 0.28, 0.34, shade(steel, 1.2))
		for x: float in [-1.6, 1.6]:
			_box3("clean", xf, x, h + 0.12, 0, 0.16, 0.24, 1.4, IRON)
		_collide_cylinder(xf, 0.45, h)
		_foot(xf, 0, -1.2, 0)
		tops.append(_at(xf, 0, h + 0.22, 0).origin)
	tops.append(_lift_station(e[1], line.basis * Basis(Vector3.UP, PI)))
	for i in tops.size() - 1:
		for s: float in [-1, 1]:
			var a := tops[i] + side * s
			var b := tops[i + 1] + side * s
			kit.box("clean", _along(a, b), Vector3(0.05, 0.05, a.distance_to(b)), IRON, 0.0)
			var seats := int(a.distance_to(b) / 8.0)
			for j in seats:
				var c := Transform3D(line.basis, a.lerp(b, (j + 0.5) / seats))
				if c.origin.y - terrain.height(c.origin.x, c.origin.z) < 3.6:
					continue  # jamais de siège à hauteur de joueur
				_box3("clean", c, 0, -0.8, 0, 0.07, 1.6, 0.07, steel)
				_box3("clean", c, 0, -1.65, 0, 1.3, 0.1, 0.5, Color("d6453a"))
				_box3("clean", c, 0, -1.35, 0.25, 1.3, 0.6, 0.08, Color("d6453a"))
				_box3("snow", c, 0, -1.58, 0, 1.2, 0.07, 0.45)


## Gare : dalle, quatre piliers, toit et grande roue où le câble fait demi-tour.
func _lift_station(at: Vector3, basis: Basis) -> Vector3:
	var xf := Transform3D(basis, Vector3(at.x, terrain.height(at.x, at.z), at.z))
	var deep := _depth(xf, 3.2, 3.8)
	_solid3("stone", xf, 0, 0.1 - deep * 0.5, 0, 6.2, deep + 0.1, 7.2)
	for x: float in [-2.6, 2.6]:
		for z: float in [-2.9, 2.9]:
			_solid3("metal", xf, x, 2.2, z, 0.35, 4.3, 0.35, Color(0.5, 0.58, 0.68))
	_solid3("metal", xf, 0, 4.45, 0, 6.6, 0.35, 7.6, Color("c23b34"))
	_box3("snow", xf, 0, 4.7, 0, 6.5, 0.24, 7.5)
	_solid3("wood", xf, 1.9, 1.35, 2.3, 1.4, 2.5, 1.2)
	_box3("glow", xf, 1.17, 1.7, 2.3, 0.06, 0.7, 0.7, shade(WARM, 0.8))
	kit.lathe("clean", _at(xf, 0, 3.55, 0.6), PackedVector2Array([Vector2(1.5, 0), Vector2(1.62, 0.03), Vector2(1.62, 0.2), Vector2(1.5, 0.22), Vector2(0.2, 0.16), Vector2(0, 0.16)]), 22, Color("e8b64a"))
	kit.lathe("clean", _at(xf, 0, 3.5, 0.6), PackedVector2Array([Vector2(0, 0), Vector2(1.5, 0.05)]), 22, IRON)
	_box3("clean", xf, 0, 4.0, 0.6, 0.3, 0.9, 0.3, IRON)
	_light(_at(xf, 0, 3.2, 0).origin, WARM, 2.0, 7.0)
	_drift(xf, 6.2, 7.2)
	_foot(xf, 0, -deep, 0)
	return _at(xf, 0, 3.66, 0.6).origin


func _banner(o: Dictionary) -> void:
	var xf := _frame(o)
	var h := _num(o, "height", 4.0)
	kit.lathe("wood", xf, PackedVector2Array([Vector2(0.08, -0.5), Vector2(0.06, h)]), 6, shade(DARK, 1.4))
	kit.box("wood", _at(xf, 0, h - 0.1, 0), Vector3(1.3, 0.08, 0.08), shade(DARK, 1.4), 0.02)
	var color := _color(o, Color("c8323c"))
	for i in 4:
		color.a = 1.0 - 0.14 * (i + 1)
		kit.box("clean", _at(xf, 0, h - 0.42 - i * 0.52, 0.07), Vector3(1.05, 0.54, 0.03), color, 0.0)
	color.a = 0.6
	kit.box("clean", _at(xf, 0, h - 1.1, 0.1), Vector3(0.36, 0.36, 0.02), Color(1, 0.9, 0.6, 0.65), 0.0)
	_collide_cylinder(xf, 0.1, h)


func _barrel(o: Dictionary) -> void:
	var xf := _frame(o)
	var metal := str(o.get("mat", "")) == "metal"
	var c := _color(o, Color("3f7fc4") if metal else Color.WHITE)
	kit.lathe("clean" if metal else "wood", xf, PackedVector2Array([Vector2(0.33, -0.1), Vector2(0.33 if metal else 0.4, 0.5), Vector2(0.33, 1.0), Vector2(0, 1.0)]), 12, c, true)
	for y: float in [0.22, 0.78]:
		kit.lathe("clean", _at(xf, 0, y, 0), PackedVector2Array([Vector2(0.385, -0.04), Vector2(0.4, 0), Vector2(0.385, 0.04)]), 12, shade(c, 0.7) if metal else IRON, true)
	kit.lathe("snow", _at(xf, 0, 0.98, 0), PackedVector2Array([Vector2(0.34, 0), Vector2(0.3, 0.1), Vector2(0, 0.15)]), 12, Color.WHITE, true)
	_collide_cylinder(xf, 0.4, 1.05)


func _bench(o: Dictionary) -> void:
	var xf := _frame(o)
	for z: float in [-0.16, 0.04, 0.24]:
		_box3("wood", xf, 0, 0.46, z, 1.8, 0.07, 0.17, shade(Color.WHITE, 0.9))
	for y: float in [0.72, 0.94]:
		_box3("wood", xf, 0, y, -0.32, 1.8, 0.16, 0.06, shade(Color.WHITE, 0.9), Basis(Vector3.RIGHT, -0.15))
	for x: float in [-0.75, 0.75]:
		_box3("clean", xf, x, 0.2, 0.05, 0.07, 0.5, 0.5, IRON)
		_box3("clean", xf, x, 0.7, -0.3, 0.07, 0.6, 0.06, IRON, Basis(Vector3.RIGHT, -0.15))
	_box3("snow", xf, 0, 0.53, 0.04, 1.7, 0.09, 0.5)
	_collide_box(_at(xf, 0, 0.3, 0), Vector3(1.8, 0.6, 0.6))


func _table(o: Dictionary) -> void:
	var xf := _frame(o)
	_box3("wood", xf, 0, 0.8, 0, 1.9, 0.09, 0.95)
	for x: float in [-0.75, 0.75]:
		_box3("wood", xf, x, 0.38, 0, 0.1, 0.8, 0.7, shade(Color.WHITE, 0.7))
	for z: float in [-0.75, 0.75]:
		_box3("wood", xf, 0, 0.45, z, 1.8, 0.07, 0.28, shade(Color.WHITE, 0.85))
		for x: float in [-0.7, 0.7]:
			_box3("wood", xf, x, 0.2, z, 0.08, 0.48, 0.2, shade(Color.WHITE, 0.7))
	for i in 3:  # chopes
		kit.lathe("clean", _at(xf, -0.6 + i * 0.55, 0.84, 0.15 * (i - 1)), PackedVector2Array([Vector2(0.06, 0), Vector2(0.07, 0.15), Vector2(0, 0.13)]), 8, BULBS[i])
	_collide_box(_at(xf, 0, 0.42, 0), Vector3(1.9, 0.86, 0.95))


## Étal de marché : auvent rayé, comptoir garni, lampion.
func _stall(o: Dictionary) -> void:
	var xf := _frame(o)
	var c := _color(o, Color("d63a3a"))
	_solid3("wood", xf, 0, 0.42, 0.75, 3.2, 1.1, 0.6)
	_box3("wood", xf, 0, 1.0, 0.78, 3.4, 0.08, 0.8, shade(Color.WHITE, 1.1))
	_solid3("wood", xf, 0, 1.15, -0.95, 3.2, 2.5, 0.12, shade(Color.WHITE, 0.8))
	for x: float in [-1.6, 1.6]:
		_solid3("wood", xf, x, 1.1, 1.0, 0.13, 2.6, 0.13, shade(DARK, 1.6))
		_solid3("wood", xf, x, 0.8, -0.1, 0.09, 1.9, 1.7, shade(Color.WHITE, 0.8))
	var tilt := Basis(Vector3.RIGHT, 0.24)
	for i in 8:
		_box3("clean", xf, -1.58 + i * 0.451, 2.58, 0.12, 0.452, 0.07, 2.7, c if i % 2 else Color(0.97, 0.95, 0.9), tilt)
		_box3("clean", xf, -1.58 + i * 0.451, 2.13, 1.42, 0.452, 0.24, 0.05, c if i % 2 else Color(0.97, 0.95, 0.9))
	_box3("snow", xf, 0, 2.68, 0.08, 3.65, 0.13, 2.55, Color.WHITE, tilt)
	_collide_box(_at(xf, 0, 2.6, 0.12, tilt), Vector3(3.6, 0.2, 2.7))
	for i in 12:
		var kind := i % 3
		var p := _at(xf, -1.4 + (i % 6) * 0.55, 1.06, 0.62 + 0.3 * (i / 6))
		if kind == 0:
			kit.lathe("clean", p, PackedVector2Array([Vector2(0.05, 0), Vector2(0.14, 0.1), Vector2(0.05, 0.22), Vector2(0, 0.24)]), 8, BULBS[i % 5], true)
		else:
			_box3("clean", p, 0, 0.1, 0, 0.26, 0.2, 0.24, Color("e0a35a") if kind == 1 else BULBS[(i + 2) % 5])
	_box3("glow", xf, 0, 2.15, 0.2, 0.22, 0.28, 0.22, WARM)
	_light(_at(xf, 0, 1.9, 0.5).origin, WARM, 1.8, 5.5)
	_foot(xf, 0, -0.13, 0.75)


func _fountain(o: Dictionary) -> void:
	var xf := _frame(o)
	var deep := _depth(xf, 2.6)
	kit.lathe("stone", xf, PackedVector2Array([Vector2(2.7, -deep), Vector2(2.7, 0.25), Vector2(2.45, 0.3), Vector2(2.4, 0.85), Vector2(2.55, 0.95), Vector2(2.15, 0.95), Vector2(2.1, 0.6), Vector2(0, 0.6)]), 16)
	kit.lathe("ice", _at(xf, 0, 0.62, 0), PackedVector2Array([Vector2(2.12, 0), Vector2(0, 0.05)]), 16)
	kit.lathe("stone", _at(xf, 0, 0.6, 0), PackedVector2Array([Vector2(0.45, 0), Vector2(0.28, 0.3), Vector2(0.24, 1.2), Vector2(1.15, 1.55), Vector2(1.2, 1.7), Vector2(0.2, 1.62), Vector2(0.16, 2.3), Vector2(0.55, 2.5), Vector2(0, 2.55)]), 12)
	for i in 14:  # eau prise en glace
		var a := TAU * i / 14.0
		var l := rng.randf_range(0.6, 1.4)
		kit.lathe("ice", _at(xf, cos(a) * 1.12, 2.25 - l, sin(a) * 1.12), PackedVector2Array([Vector2(0, 0), Vector2(0.1, l * 0.7), Vector2(0.06, l)]), 5)
	kit.lathe("ice", _at(xf, 0, 3.1, 0), PackedVector2Array([Vector2(0.35, 0), Vector2(0.2, 0.5), Vector2(0, 1.0)]), 7)
	_collide_cylinder(_at(xf, 0, -deep, 0), 2.6, deep + 0.95)
	_collide_cylinder(xf, 0.75, 3.2)
	_foot(xf, 0, -deep, 0)


func _well(o: Dictionary) -> void:
	var xf := _frame(o)
	kit.lathe("stone", xf, PackedVector2Array([Vector2(1.0, -0.4), Vector2(0.95, 0.9), Vector2(0.7, 0.92), Vector2(0.68, 0.4), Vector2(0, 0.4)]), 12)
	for x: float in [-0.9, 0.9]:
		_box3("wood", xf, x, 1.3, 0, 0.14, 1.9, 0.14, shade(DARK, 1.5))
	_box3("wood", xf, 0, 1.75, 0, 1.8, 0.12, 0.12, shade(DARK, 1.5))
	for s: float in [-1, 1]:
		_box3("roof", xf, 0, 2.4, s * 0.45, 2.4, 0.09, 1.15, Color.WHITE, Basis(Vector3.RIGHT, s * 0.7))
		_box3("snow", xf, 0, 2.49, s * 0.45, 2.35, 0.11, 1.1, Color.WHITE, Basis(Vector3.RIGHT, s * 0.7))
	kit.lathe("wood", _at(xf, 0, 0.95, 0), PackedVector2Array([Vector2(0.15, 0), Vector2(0.2, 0.3), Vector2(0, 0.25)]), 8)
	_box3("clean", xf, 0, 1.5, 0, 0.03, 0.5, 0.03, IRON)
	_collide_cylinder(_at(xf, 0, -0.3, 0), 1.0, 1.25)


func _sled(o: Dictionary) -> void:
	var xf := _frame(o)
	var c := _color(o, Color("c43c34"))
	for x: float in [-0.5, 0.5]:
		_box3("wood", xf, x, 0.08, 0, 0.08, 0.1, 2.6, shade(Color.WHITE, 1.1))
		_box3("wood", xf, x, 0.32, -1.42, 0.08, 0.1, 0.62, shade(Color.WHITE, 1.1), Basis(Vector3.RIGHT, -0.9))
		for z: float in [-0.8, 0.7]:
			_box3("wood", xf, x, 0.28, z, 0.07, 0.36, 0.08, shade(DARK, 1.5))
	_box3("clean", xf, 0, 0.48, 0, 1.2, 0.1, 2.2, c)
	_box3("clean", xf, 0, 0.85, 1.05, 1.2, 0.75, 0.1, c)
	for x: float in [-0.58, 0.58]:
		_box3("clean", xf, x, 0.68, 0.45, 0.08, 0.4, 1.2, c)
	for i in 4:
		_box3("clean", xf, (i % 2 - 0.5) * 0.52, 0.74 + 0.4 * (i / 3), 0.55 - 0.5 * (i / 2), 0.46, 0.42, 0.44, BULBS[i])
	_collide_box(_at(xf, 0, 0.55, 0), Vector3(1.25, 1.15, 2.5))


func _signpost(o: Dictionary) -> void:
	var xf := _frame(o)
	_box3("wood", xf, 0, 1.1, 0, 0.14, 2.8, 0.14, shade(DARK, 1.6))
	for i in 3:
		var b := Basis(Vector3.UP, -0.5 + i * 0.7)
		_box3("wood", xf, 0, 2.2 - i * 0.36, 0, 1.25, 0.26, 0.07, shade(Color.WHITE, 1.1 - i * 0.1), b)
		_box3("snow", xf, 0, 2.35 - i * 0.36, 0, 1.25, 0.05, 0.1, Color.WHITE, b)
	_collide_cylinder(xf, 0.1, 2.5)


## Casse-noisette géant : repère visuel.
func _nutcracker(o: Dictionary) -> void:
	var s := _num(o, "scale", 1.6, 0.4, 6.0)
	var xf := _frame(o) * Transform3D(Basis().scaled(Vector3.ONE * s), Vector3.ZERO)
	var red := _color(o, Color("c8323c"))
	var gold := Color("f2c14a")
	var white := Color(0.97, 0.96, 0.94)
	var parts: Array[Array] = [["stone", 0, -0.05, 0, 1.3, 0.5, 1.1, Color.WHITE]]
	for x: float in [-1, 1]:
		parts.append_array([["clean", x * 0.2, 0.42, 0, 0.27, 0.45, 0.32, IRON], ["clean", x * 0.2, 0.86, 0, 0.24, 0.46, 0.26, white],
			["clean", x * 0.46, 1.42, 0, 0.17, 0.72, 0.2, red], ["clean", x * 0.44, 1.8, 0, 0.28, 0.1, 0.3, gold], ["clean", x * 0.46, 1.02, 0, 0.17, 0.14, 0.2, white],
			["clean", x * 0.1, 2.17, 0.24, 0.07, 0.08, 0.03, IRON], ["clean", x * 0.24, 2.08, 0, 0.08, 0.4, 0.36, white]])
	parts.append_array([["clean", 0, 1.45, 0, 0.72, 0.75, 0.42, red], ["clean", 0, 1.14, 0, 0.76, 0.12, 0.46, IRON], ["clean", 0, 1.14, 0.23, 0.16, 0.14, 0.04, gold],
		["clean", 0, 2.1, 0, 0.44, 0.52, 0.42, Color("ffd2ae")], ["clean", 0, 1.93, 0.22, 0.26, 0.16, 0.03, white], ["clean", 0, 1.8, 0.16, 0.3, 0.26, 0.16, white],
		["clean", 0, 2.6, 0, 0.5, 0.6, 0.48, IRON], ["clean", 0, 2.4, 0, 0.54, 0.09, 0.52, gold], ["clean", 0, 2.7, 0.25, 0.18, 0.2, 0.04, gold], ["snow", 0, 2.93, 0, 0.5, 0.1, 0.48, white]])
	for i in 3:
		parts.append(["clean", 0, 1.32 + i * 0.16, 0.22, 0.42, 0.05, 0.03, gold])
	for p in parts:
		_box3(p[0], xf, p[1], p[2], p[3], p[4], p[5], p[6], p[7])
	_collide_box(_at(_frame(o), 0, 1.4 * s, 0), Vector3(1.2, 3.0, 0.8) * s)
	_foot(xf, 0, -0.3, 0)


## Petit train du marché : la locomotive et deux wagons de cadeaux, sur leurs rails.
func _train(o: Dictionary) -> void:
	var xf := _frame(o)
	var c := _color(o, Color("c8323c"))
	for x: float in [-0.62, 0.62]:
		_box3("clean", xf, x, 0.1, 0, 0.09, 0.12, 11.5, Color(0.4, 0.42, 0.46))
	for i in 13:
		_box3("wood", xf, 0, 0.02, -5.5 + i * 0.92, 1.8, 0.12, 0.26, DARK)
	var lead := _at(xf, 0, 0, -3.9)
	kit.lathe("clean", _at(lead, 0, 1.15, -1.35, Basis(Vector3.RIGHT, PI / 2)), PackedVector2Array([Vector2(0, 0), Vector2(0.55, 0.02), Vector2(0.58, 0.1), Vector2(0.58, 1.9), Vector2(0, 1.9)]), 14, c, true)
	_box3("clean", lead, 0, 1.45, 0.95, 1.5, 1.9, 1.1, shade(c, 0.8))
	_box3("glow", lead, 0, 1.85, 0.95, 1.54, 0.5, 0.7, shade(WARM, 0.8))
	_box3("clean", lead, 0, 2.46, 0.95, 1.8, 0.13, 1.4, IRON)
	_box3("snow", lead, 0, 2.55, 0.95, 1.75, 0.1, 1.35)
	kit.lathe("clean", _at(lead, 0, 1.65, -0.95), PackedVector2Array([Vector2(0.14, 0), Vector2(0.14, 0.5), Vector2(0.28, 0.8), Vector2(0, 0.7)]), 10, IRON)
	_box3("glow", lead, 0, 1.25, -1.42, 0.3, 0.3, 0.1, Color(1, 0.9, 0.6))
	_box3("clean", lead, 0, 0.52, 0, 1.5, 0.22, 3.1, IRON)
	_collide_box(_at(lead, 0, 1.25, 0.05), Vector3(1.5, 2.5, 3.1))
	for w in 2:
		var car := _at(xf, 0, 0, -0.3 + w * 3.4)
		_box3("clean", car, 0, 0.52, 0, 1.4, 0.2, 2.9, IRON)
		_box3("wood", car, 0, 0.95, 0, 1.6, 0.75, 2.8, Color(0.6, 0.9, 0.65) if w else Color(0.65, 0.8, 1.0))
		for i in 6:
			_box3("clean", car, (i % 2 - 0.5) * 0.7, 1.5 + 0.12 * (i % 3), -0.9 + (i / 2) * 0.9, 0.6, 0.55, 0.62, BULBS[(i + w) % 5], Basis(Vector3.UP, i * 0.4))
		_collide_box(_at(car, 0, 0.95, 0), Vector3(1.6, 1.9, 2.8))
	for z: float in [-4.7, -3.7, -1.3, 0.7, 2.1, 4.1]:
		for x: float in [-0.68, 0.68]:
			kit.lathe("clean", _at(xf, x + 0.06, 0.45, z, Basis(Vector3.BACK, PI / 2)), PackedVector2Array([Vector2(0, 0), Vector2(0.34, 0), Vector2(0.34, 0.12), Vector2(0, 0.12)]), 12, Color("e8b64a"))
	Fx.smoke(root, _at(lead, 0, 2.5, -0.95).origin)


func _snowmobile(o: Dictionary) -> void:
	var xf := _frame(o)
	var c := _color(o, Color("f08a24"))
	_box3("clean", xf, 0, 0.3, 0.35, 0.55, 0.4, 1.9, IRON)
	_box3("clean", xf, 0, 0.72, -0.5, 0.85, 0.5, 1.1, c)
	_box3("clean", xf, 0, 0.95, -0.95, 0.6, 0.2, 0.4, shade(c, 0.8), Basis(Vector3.RIGHT, 0.4))
	_box3("clean", xf, 0, 0.8, 0.55, 0.45, 0.24, 1.2, IRON)
	_box3("clean", xf, 0, 1.2, -0.45, 0.9, 0.06, 0.06, IRON)
	_box3("glow", xf, 0, 0.8, -1.07, 0.45, 0.14, 0.05, Color(1, 0.95, 0.8))
	for x: float in [-0.5, 0.5]:
		_box3("clean", xf, x, 0.06, -0.9, 0.16, 0.06, 1.2, c)
		_box3("clean", xf, x, 0.25, -0.8, 0.06, 0.4, 0.06, IRON)
	_collide_box(_at(xf, 0, 0.55, 0), Vector3(1.0, 1.1, 2.3))


func _tent(o: Dictionary) -> void:
	var xf := _frame(o)
	var c := _color(o, Color("f07a2a"))
	for s: float in [-1, 1]:
		_solid3("clean", xf, s * 0.85, 0.95, 0, 0.07, 2.5, 3.2, c, Basis(Vector3.BACK, s * 0.72))
		_box3("snow", xf, s * 0.75, 1.15, 0, 0.09, 1.5, 3.1, Color.WHITE, Basis(Vector3.BACK, s * 0.72))
	_solid3("clean", xf, 0, 0.55, -1.5, 1.8, 1.2, 0.07, shade(c, 0.8))
	_box3("clean", xf, 0, 0.05, 0, 3.0, 0.1, 3.1, shade(c, 0.6))
	_box3("clean", xf, 0, 0.2, -0.3, 0.8, 0.2, 2.0, Color("3a6cc0"))
	_box3("glow", xf, 0, 1.2, -0.4, 0.15, 0.2, 0.15, WARM)
	_light(_at(xf, 0, 1.0, 0).origin, WARM, 1.2, 4.0)


## Guirlande de fanions.
func _bunting(o: Dictionary) -> void:
	var e := _ends(o)
	var length := e[0].distance_to(e[1])
	var n := maxi(int(length / 0.6), 2)
	var last := e[0]
	for i in range(1, n + 1):
		var k := float(i) / n
		var p := e[0].lerp(e[1], k) - Vector3(0, sin(k * PI) * length * 0.09, 0)
		kit.box("clean", _along(last, p), Vector3(0.02, 0.02, last.distance_to(p)), IRON, 0.0)
		var c := BULBS[i % 5]
		c.a = 0.75
		var f := _along(last, p)
		for y in 3:
			kit.box("clean", _at(f, 0, -0.08 - y * 0.12, 0), Vector3(0.02, 0.12, 0.34 - y * 0.11), c, 0.0)
		last = p


func _skis(o: Dictionary) -> void:
	var xf := _frame(o)
	_solid3("wood", xf, 0, 0.75, 0, 2.4, 0.1, 0.12, shade(DARK, 1.6))
	for x: float in [-1.15, 1.15]:
		_box3("wood", xf, x, 0.4, 0, 0.12, 1.2, 0.12, shade(DARK, 1.6))
	for i in 7:
		_box3("clean", xf, -0.95 + i * 0.32, 0.88, 0.14, 0.11, 1.85, 0.03, BULBS[i % 5], Basis(Vector3.RIGHT, -0.14))


func _hay(o: Dictionary) -> void:
	var xf := _frame(o)
	kit.lathe("wood", _at(xf, 0.65, 0.68, 0, Basis(Vector3.BACK, PI / 2)), PackedVector2Array([Vector2(0, 0), Vector2(0.7, 0), Vector2(0.74, 0.65), Vector2(0.7, 1.3), Vector2(0, 1.3)]), 14, Color(1, 0.86, 0.5))
	_box3("snow", xf, 0, 1.38, 0, 1.2, 0.12, 0.7)
	_collide_box(_at(xf, 0, 0.7, 0), Vector3(1.3, 1.4, 1.1))
