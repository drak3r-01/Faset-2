class_name PropsBuildings
extends PropsDecor
## Constructions : maisons où l'on entre, remparts, passages, base polaire.


func _box(o: Dictionary) -> void:
	var size := _size(o, Vector3.ONE)
	var xf := _frame(o)
	var mat := _mat(o, "wood")
	_solid_box(mat, _at(xf, 0, size.y * 0.5, 0), size, _color(o), 0.07)
	if o.get("snow", true) and mat not in ["ice", "snow"]:
		_snow_cap(_at(xf, 0, size.y, 0), size.x, size.z)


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
			kit.box("wood", _at(xf, x * width * 0.38, -0.26, 0), Vector3(0.2, 0.26, length), shade(DARK, 1.5), 0.03)
	else:
		kit.box(mat, _at(xf, 0, -0.2, 0), Vector3(width, 0.4, length), _color(o), 0.08)
	if o.get("rails", true):
		_rails(xf, width, length)
	_exits(e)


func _rails(xf: Transform3D, width: float, length: float) -> void:
	var posts := maxi(int(length / 2.4), 1)
	for x: float in [-1, 1]:
		for i in posts + 1:
			var z := (float(i) / posts - 0.5) * (length - 0.2)
			var base := _at(xf, x * width * 0.5, 0, z)
			base.basis = Basis(Vector3.UP, xf.basis.get_euler().y)
			kit.box("wood", _at(base, 0, 0.42, 0), Vector3(0.13, 1.1, 0.13), shade(DARK, 1.6), 0.03)
			kit.box("snow", _at(base, 0, 1.0, 0), Vector3(0.18, 0.09, 0.18), Color.WHITE, 0.04)
		for y: float in [0.45, 0.86]:
			kit.box("wood", _at(xf, x * width * 0.5, y, 0), Vector3(0.07, 0.09, length), shade(DARK, 1.8), 0.02)


func _stairs(o: Dictionary) -> void:
	var e := _landing(o)
	_flight(e[0], e[1], _num(o, "width", 2.4), _mat(o, "wood"), _color(o), o.get("rails", true) is bool and o.get("rails", true))
	_exits(e)


## Bouts d'un passage, mémorisés pour vérifier qu'ils débouchent bien quelque part.
func _exits(e: Array[Vector3]) -> void:
	for i in 2:
		var out := e[i] - e[1 - i]
		out.y = 0.0
		landings.append([_type, e[i], out.normalized()])


## Volée de marches de a (bas) à b (haut). On marche sur une rampe lisse, les marches
## sont dessinées ; en pierre elles descendent jusqu'au sol.
func _flight(a: Vector3, b: Vector3, width: float, mat: String, color: Color, rails: bool) -> void:
	var slope := _along(a, b)
	var length := a.distance_to(b)
	_collide_box(_at(slope, 0, -0.2, 0), Vector3(width, 0.4, length + 0.1), mat == "ice")
	var n := maxi(int(absf(b.y - a.y) / 0.24), 1)
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var yaw := Basis.looking_at(flat.normalized()) if flat.length() > 0.05 else Basis.IDENTITY
	var tread := flat.length() / n
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var top := p.y + 0.08
		var low := top - 0.12
		if mat not in ["wood", "floor"]:
			low = minf(terrain.height(p.x, p.z) - 0.4, top - 0.3) if top - terrain.height(p.x, p.z) < 7.0 else top - 0.5
		kit.box(mat, Transform3D(yaw, Vector3(p.x, (top + low) * 0.5, p.z)), Vector3(width, top - low, tread + 0.05), color, 0.03)
	if mat in ["wood", "floor"]:
		var tilt := slope.basis
		for x: float in [-1, 1]:  # limons
			kit.box("wood", Transform3D(tilt, slope * Vector3(x * (width * 0.5 - 0.08), -0.14, 0)), Vector3(0.12, 0.34, length), shade(DARK, 1.5), 0.02)
	if rails:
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
				_solid_box(mat, _at(top, 0, -leg * 0.5, 0), Vector3(0.34, leg, 0.34), shade(DARK, 1.6) if mat == "wood" else Color.WHITE)
	var open := str(o.get("open", ""))  # côtés sans rambarde : "n", "s", "e", "o"
	if o.get("rails", true):
		for side: Array in [["n", 0, -1], ["s", 0, 1], ["e", 1, 0], ["o", -1, 0]]:
			if side[0] in open:
				continue
			var long := size.x if side[1] == 0 else size.z
			var r := _at(xf, side[1] * size.x * 0.5, 0, side[2] * size.z * 0.5, Basis(Vector3.UP, PI / 2 if side[1] == 0 else 0.0))
			_collide_box(_at(r, 0, 0.45, 0), Vector3(0.1, 0.9, long))
			for y: float in [0.45, 0.86]:
				kit.box("wood", _at(r, 0, y, 0), Vector3(0.09, 0.1, long), shade(DARK, 1.8), 0.02)
			for i in int(long / 1.8) + 2:
				var z := (float(i) / (int(long / 1.8) + 1) - 0.5) * (long - 0.12)
				kit.box("wood", _at(r, 0, 0.45, z), Vector3(0.13, 1.0, 0.13), shade(DARK, 1.6), 0.03)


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
		kit.box("glow", _at(c, r * 1.0, h * 0.62, 0), Vector3(0.12, 1.1, 0.4), shade(WARM, 0.8), 0.02)


## Chalet. « open » : on peut entrer et traverser.
## Sans « size » : le modèle 3D détaillé (6 x 6 m, traversable).
func _cabin(o: Dictionary) -> void:
	if not o.has("size"):
		_chalet(_frame(o))
		return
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
		kit.box("wood", _at(xf, 0, h - 0.05, 0), Vector3(w - 0.3, 0.1, d - 0.3), shade(DARK, 1.6))
		_light(_at(xf, 0, h - 0.7, 0).origin, WARM, 2.2, 7.0)
		kit.box("glow", _at(xf, 0, h - 0.35, 0), Vector3(0.3, 0.35, 0.3), WARM)
	else:
		_solid_box("wood", _at(xf, 0, h * 0.5, 0), Vector3(w, h, d), color)
		kit.box("wood", _at(xf, 0, 1.05, d * 0.5), Vector3(1.1, 2.1, 0.12), Color(0.9, 0.35, 0.3))
		kit.box("wood", _at(xf, 0, 2.2, d * 0.5 + 0.02), Vector3(1.4, 0.16, 0.18), shade(DARK, 1.5))
		kit.lathe("leaf", _at(xf, 0, 1.55, d * 0.5 + 0.1, Basis(Vector3.RIGHT, PI / 2)), PackedVector2Array([Vector2(0.17, 0), Vector2(0.3, 0.05), Vector2(0.17, 0.1)]), 10, Color(0.2, 0.55, 0.3))
	for x: float in [-1, 1]:  # poutres d'angle
		for z: float in [-1, 1]:
			kit.box("wood", _at(xf, x * w * 0.5, h * 0.5, z * d * 0.5), Vector3(0.32, h, 0.32), shade(DARK, 1.5))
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


func _chalet(xf: Transform3D) -> void:
	Models.place("cabin", xf, root, solid)
	var points: Dictionary = Models.info("cabin").points
	Fx.smoke(root, xf * (points.smoke as Vector3))
	_light(xf * (points.light_in as Vector3), WARM, 2.2, 7.0)
	_light(xf * (points.light_fire as Vector3), Color(1, 0.5, 0.18), 2.6, 5.0, "fires")
	for side: String in ["light_front", "light_back"]:
		_light(xf * (points[side] as Vector3), WARM, 1.5, 6.0)
	_mark(xf, 7.0, 7.0)
	_drift(xf, 6.6, 6.6)
	_foot(xf, 0, -1.9, 0)


func _gable(xf: Transform3D, w: float, rise: float, z: float, color: Color, mat := "wood") -> void:
	var v := PackedVector3Array([Vector3(-w * 0.5, 0, 0), Vector3(0, rise, 0), Vector3(w * 0.5, 0, 0)])
	var n := Vector3(0, 0, z)
	if z < 0.0:
		v.reverse()
	kit.add(mat, _at(xf, 0, 0, z * 0.1), v, PackedVector3Array([n, n, n]), color)


func _window(xf: Transform3D) -> void:
	kit.box("glow", xf, Vector3(0.8, 0.9, 0.06), Color(1.0, 0.62, 0.26) * 0.75, 0.01)
	kit.box("wood", xf, Vector3(0.07, 0.95, 0.12), DARK, 0.01)
	kit.box("wood", xf, Vector3(0.85, 0.07, 0.12), DARK, 0.01)
	for s: float in [-1, 1]:
		kit.box("wood", _at(xf, s * 0.45, 0, 0), Vector3(0.1, 1.05, 0.14), shade(DARK, 1.6), 0.01)
		kit.box("wood", _at(xf, 0, s * 0.5, 0), Vector3(1.0, 0.1, 0.18), shade(DARK, 1.6), 0.01)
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
			kit.box("wood", _at(xf, 0, y, 0), Vector3(0.07, 0.14, length), shade(DARK, 1.9), 0.02)
		kit.box("wood", Transform3D(Basis.IDENTITY, p + Vector3(0, 0.45, 0)), Vector3(0.16, 1.3, 0.16), shade(DARK, 1.6), 0.03)
		kit.box("snow", Transform3D(Basis.IDENTITY, p + Vector3(0, 1.12, 0)), Vector3(0.22, 0.12, 0.22), Color.WHITE, 0.05)


## Mur percé d'ouvertures. `holes` : [centre, largeur, bas, haut] ; axe X = longueur, +Z = dehors.
func _pierced(mat: String, xf: Transform3D, length: float, h: float, thick: float, holes: Array, color: Color) -> void:
	var cuts: Array[float] = [-length * 0.5, length * 0.5]
	for q: Array in holes:
		cuts.append(clampf(q[0] - q[1] * 0.5, -length * 0.5, length * 0.5))
		cuts.append(clampf(q[0] + q[1] * 0.5, -length * 0.5, length * 0.5))
	cuts.sort()
	for i in cuts.size() - 1:
		var a := cuts[i]
		var b := cuts[i + 1]
		if b - a < 0.02:
			continue
		var y := 0.0
		for q: Array in holes:
			if (a + b) * 0.5 > q[0] - q[1] * 0.5 and (a + b) * 0.5 < q[0] + q[1] * 0.5:
				if q[2] > 0.02:
					_wall_piece(mat, xf, a, b, 0.0, q[2], thick, color)
				y = q[3]
		_wall_piece(mat, xf, a, b, y, h, thick, color)


func _wall_piece(mat: String, xf: Transform3D, a: float, b: float, y0: float, y1: float, thick: float, color: Color) -> void:
	if y1 - y0 > 0.02:
		_solid_box(mat, _at(xf, (a + b) * 0.5, (y0 + y1) * 0.5, 0), Vector3(b - a, y1 - y0, thick), color, 0.0)


## Maison où l'on entre. Côtés notés n, s, e, o dans le repère de la maison (s = façade).
## doors / doors_up : portes du rez-de-chaussée et de l'étage ; balcony : balcons à l'étage.
func _house(o: Dictionary) -> void:
	var size := _size(o, Vector3(9, 3.4, 8)).clamp(Vector3(5, 2.8, 5), Vector3(40, 9, 40))
	var w := size.x
	var h := size.y
	var d := size.z
	var xf := _at(_frame(o), 0, 0.12, 0)
	var floors := int(_num(o, "floors", 1, 1, 2))
	var doors := str(o.get("doors", "s"))
	var balcony := str(o.get("balcony", ""))
	var doors_up := str(o.get("doors_up", "")) + balcony
	var mat := _mat(o, "plaster")
	var color := _color(o)
	var timber: bool = mat == "plaster" or mat == "wood"
	var beam := shade(DARK, 1.25)
	var deep := _depth(xf, w * 0.5 + 0.2, d * 0.5 + 0.2)
	_solid3("stone", xf, 0, -deep * 0.5 - 0.02, 0, w + 0.3, deep + 0.04, d + 0.3)
	_box3("floor", xf, 0, 0.0, 0, w - 0.3, 0.04, d - 0.3, shade(Color.WHITE, 0.8))
	_foot(xf, 0, -deep, 0)
	for f in floors:
		for side: Array in [["s", 0.0, w, d], ["n", PI, w, d], ["e", PI / 2, d, w], ["o", -PI / 2, d, w]]:
			var length: float = side[2]
			var face := xf * Transform3D(Basis(Vector3.UP, side[1]), Vector3.ZERO)
			face = _at(face, 0, f * h, side[3] * 0.5 - 0.13)
			var holes := []
			var has_door: bool = side[0] in (doors if f == 0 else doors_up)
			if has_door:
				holes.append([0.0, 1.8, 0.0, 2.35])
				_door_frame(face, beam)
			var spots := [-length * 0.31, length * 0.31] if length > 6.0 else [0.0]
			if length > 11.0:
				spots.append_array([-length * 0.155, length * 0.155])
			for x: float in spots:
				if has_door and absf(x) < 1.6:
					continue
				if f > 0:  # étage : fenêtres ouvertes, on tire au travers
					holes.append([x, 1.3, 0.95, 2.2])
					_box3("wood", face, x, 0.93, 0.1, 1.5, 0.1, 0.42, beam)
					_box3("snow", face, x, 1.0, 0.24, 1.4, 0.07, 0.2)
					for s: float in [-1, 1]:
						_box3("wood", face, x + s * 0.98, 1.58, 0.17, 0.6, 1.3, 0.06, Color(0.45, 0.75, 0.6) if timber else Color(0.6, 0.7, 0.8))
				else:
					_window(_at(face, x, h * 0.5, 0.13))
					_window(_at(face, x, h * 0.5, -0.13, Basis(Vector3.UP, PI)))
			_pierced(mat, face, length, h, 0.26, holes, color)
			if timber:
				_box3("wood", face, 0, h - 0.12, 0.13, length + 0.1, 0.24, 0.1, beam)
				for s: float in [-1, 1]:
					_box3("wood", face, s * (length * 0.5 - 0.06), h * 0.5, 0.06, 0.26, h, 0.26, beam)
					var bx: float = s * length * 0.17
					if not has_door and length > 6.0:
						_box3("wood", face, bx, h * 0.5, 0.13, 0.15, h, 0.07, beam)
						_box3("wood", face, bx * 0.5, h * 0.5, 0.12, 0.13, Vector2(bx, h).length() * 0.96, 0.06, beam, Basis(Vector3.BACK, -s * atan2(absf(bx), h)))
			elif mat == "metal":
				for i in int(length / 2.2) + 1:
					var x := -length * 0.5 + 0.1 + i * (length - 0.2) / int(length / 2.2)
					if holes.all(func(q: Array) -> bool: return absf(x - q[0]) > q[1] * 0.5 + 0.3) and (f > 0 or spots.all(func(q: float) -> bool: return absf(x - q) > 0.65)):
						_box3("metal", face, x, h * 0.5, 0.14, 0.14, h, 0.1, shade(color, 0.75))
			else:  # chaînes d'angle et bandeau de pierre
				_box3("stone", face, 0, h - 0.1, 0.1, length + 0.1, 0.24, 0.16, shade(Color.WHITE, 1.1))
				for i in int(h / 0.4):
					for s: float in [-1, 1]:
						_box3("stone", face, s * (length * 0.5 - (0.2 if i % 2 else 0.32)), (i + 0.5) * 0.4, 0.06, 0.45 if i % 2 else 0.7, 0.38, 0.24, shade(Color.WHITE, 1.1))
			if f == 1 and side[0] in balcony:
				_balcony(face, minf(length - 0.6, 5.0))
	if floors == 2:
		_inner_stairs(xf, w, h, d, "o" in doors or "o" in doors_up)
	var top := floors * h
	_solid3("metal" if mat == "metal" else "floor", xf, 0, top + 0.08, 0, w, 0.16, d, shade(Color.WHITE, 0.75))
	_furnish(xf, w, h, d, doors, "o" in doors or "o" in doors_up)
	if str(o.get("roof", "")) == "flat":
		_solid3(mat, xf, 0, top + 0.3, 0, w + 0.3, 0.3, d + 0.3, shade(color, 0.85))
		_snow_cap(_at(xf, 0, top + 0.46, 0), w + 0.1, d + 0.1)
	else:
		_gable_roof(_at(xf, 0, top + 0.1, 0), w, d, mat, color, _color({"color": o.get("roof_color", "")}), o.get("chimney", true) is bool and o.get("chimney", true))
	if o.get("lights", true) and timber:
		for s: float in [-1, 1]:
			_bulbs(_at(xf, s * (w * 0.5 + 0.5), top - 0.25, d * 0.5 + 0.55).origin, _at(xf, 0, top + w * 0.4, d * 0.5 + 0.55).origin, 0.05)
	_drift(xf, w + 0.3, d + 0.3)


func _door_frame(face: Transform3D, beam: Color) -> void:
	for s: float in [-1, 1]:
		_box3("wood", face, s * 0.98, 1.2, 0.04, 0.2, 2.4, 0.42, beam)
	_box3("wood", face, 0, 2.45, 0.04, 2.3, 0.22, 0.46, beam)
	_box3("wood", face, 1.55, 1.12, 0.32, 1.0, 2.2, 0.08, Color(0.85, 0.35, 0.3), Basis(Vector3.UP, -0.35))
	_box3("glow", face, 0, 2.75, 0.3, 0.2, 0.28, 0.2, WARM)
	_light(_at(face, 0, 2.5, 0.9).origin, WARM, 1.6, 6.0)


func _balcony(face: Transform3D, length: float) -> void:
	_solid3("wood", face, 0, -0.08, 0.95, length, 0.16, 1.7)
	for s: float in [-1, 1]:
		_box3("wood", face, s * (length * 0.5 - 0.3), -0.5, 0.75, 0.14, 1.15, 0.14, shade(DARK, 1.4), Basis(Vector3.RIGHT, 0.8))
		_collide_box(_at(face, s * length * 0.5, 0.45, 0.95), Vector3(0.1, 0.9, 1.7))
		_box3("wood", face, s * length * 0.5, 0.86, 0.95, 0.1, 0.1, 1.7, shade(DARK, 1.7))
	_collide_box(_at(face, 0, 0.45, 1.75), Vector3(length, 0.9, 0.1))
	_box3("wood", face, 0, 0.86, 1.75, length + 0.1, 0.1, 0.12, shade(DARK, 1.7))
	for i in int(length / 0.45) + 1:
		_box3("wood", face, -length * 0.5 + i * length / int(length / 0.45), 0.42, 1.75, 0.09, 0.85, 0.06, shade(DARK, 1.7))
	_box3("snow", face, 0, 0.93, 1.75, length, 0.07, 0.16)


## Escalier le long d'un mur, avec trémie et garde-corps ; `east` : le placer à l'est.
func _inner_stairs(xf: Transform3D, w: float, h: float, d: float, east: bool) -> void:
	var s := 1.0 if east else -1.0
	var run := minf(d - 2.9, 5.6)
	var x := s * (w * 0.5 - 1.28)
	var hole := 2.2
	var inner := w - hole
	_solid3("floor", xf, -s * hole * 0.5, h - 0.1, 0, inner, 0.2, d - 0.3)
	var edge := (d - run) * 0.5
	for z: float in [-1, 1]:
		_solid3("floor", xf, s * (w - hole) * 0.5, h - 0.1, z * (run * 0.5 + edge * 0.5), hole, 0.2, edge - 0.15)
	var a := xf * Vector3(x, 0.02, run * 0.5)
	var b := xf * Vector3(x, h, -run * 0.5)
	_flight(a, b, 1.95, "floor", shade(Color.WHITE, 0.9), false)
	for i in 5:
		_box3("wood", xf, s * (w * 0.5 - hole), h + 0.45, (i / 4.0 - 0.5) * run, 0.09, 0.9, 0.09, shade(DARK, 1.6))
	_box3("wood", xf, s * (w * 0.5 - hole), h + 0.9, 0, 0.1, 0.09, run, shade(DARK, 1.6))


func _furnish(xf: Transform3D, w: float, h: float, d: float, doors: String, stairs_east: bool) -> void:
	_box3("glow", xf, 0, h - 0.55, 0, 0.3, 0.34, 0.3, WARM)
	_box3("clean", xf, 0, h - 0.25, 0, 0.04, 0.5, 0.04, IRON)
	_light(_at(xf, 0, h - 0.8, 0).origin, WARM, 3.0, maxf(w, d) * 0.95)
	_box3("clean", xf, 0, 0.03, 0, minf(w, 5.0) * 0.5, 0.03, minf(d, 6.0) * 0.5, Color("a8323a"))
	if w < 6.5:
		return
	# meubles dans l'angle opposé à l'escalier, loin des portes
	var s := -1.0 if stairs_east else 1.0
	var corner := _at(xf, s * (w * 0.5 - 0.65), 0, -d * 0.5 + 1.0)
	_solid3("floor", corner, 0, 0.95, 0, 0.55, 1.9, 1.5, shade(Color.WHITE, 0.75))
	for i in 6:
		_box3("clean", corner, -s * 0.24, 0.55 + 0.55 * (i / 3), -0.45 + (i % 3) * 0.45, 0.16, 0.3, 0.24, BULBS[i % 5])
	_barrel({"pos": _list(xf * Vector3(s * (w * 0.5 - 0.7), 0, d * 0.5 - 0.75))})
	_crate({"pos": _list(xf * Vector3(s * (w * 0.5 - 1.75), 0, d * 0.5 - 0.8)), "size_m": 0.9, "rot": rad_to_deg(xf.basis.get_euler().y) + 8.0})


static func _list(p: Vector3) -> Array:
	return [p.x, p.y, p.z]


func _gable_roof(xf: Transform3D, w: float, d: float, mat: String, color: Color, roof_color: Color, chimney: bool) -> void:
	var rise := w * 0.4
	var reach := w * 0.5 + 0.6
	var pan := Vector2(reach, rise * reach / (w * 0.5)).length()
	var tilt := atan2(rise, w * 0.5)
	for s: float in [-1, 1]:
		var r := xf * Transform3D(Basis(Vector3.BACK, -s * tilt), Vector3(s * reach * 0.5, rise - rise * reach / w, 0))
		_solid_box("roof", _at(r, 0, 0.1, 0), Vector3(pan, 0.2, d + 1.1), roof_color)
		kit.box("snow", _at(r, s * 0.05, 0.27, 0), Vector3(pan - 0.05, 0.26, d + 1.2), Color.WHITE, 0.11)
		for i in int(d / 0.4):
			var l := rng.randf_range(0.12, 0.65)
			kit.lathe("ice", _at(xf, s * (reach - 0.05), rise - rise * reach / (w * 0.5) - l + 0.1, (i + rng.randf()) * 0.4 - d * 0.5), PackedVector2Array([Vector2(0, 0), Vector2(0.06, l)]), 5)
	for z: float in [-1, 1]:
		for face: float in [-1, 1]:  # pignon visible des deux côtés
			_gable(_at(xf, 0, 0, z * (d * 0.5 - 0.1)), w, rise, z * face, color, mat)
		_box3("glow", xf, 0, rise * 0.42, z * (d * 0.5 + 0.01), 0.6, 0.6, 0.06, shade(Color(1.0, 0.62, 0.26), 0.7), Basis(Vector3.BACK, PI / 4))
		_box3("wood", xf, 0, rise * 0.42, z * (d * 0.5 + 0.01), 0.07, 0.8, 0.1, DARK)
	if chimney:
		var c := _at(xf, w * 0.25, rise * 0.5, -d * 0.22)
		_solid3("brick", c, 0, 0.7, 0, 0.85, 2.2, 0.85)
		_snow_cap(_at(c, 0, 1.8, 0), 0.85, 0.85)
		Fx.smoke(root, _at(c, 0, 2.0, 0).origin)


## Église : nef traversante, clocher à horloge et flèche. Grand repère de la map.
func _church(o: Dictionary) -> void:
	var xf := _frame(o)
	var nave := o.duplicate()
	nave.merge({"size": [9.5, 5.4, 15], "doors": "ns", "roof_color": "9fb4d6", "mat": "stone", "chimney": false}, true)
	_house(nave)
	for z: float in [-3.6, 0.6, 4.4]:
		for x: float in [-1, 1]:
			_solid3("wood", xf, x * 2.4, 0.4, z - 0.4, 2.4, 0.9, 0.5, shade(Color.WHITE, 0.8))
	var t := _at(xf, -7.0, 0, 4.4)
	var deep := _depth(t, 2.4)
	_solid3("stone", t, 0, 6.5 - deep * 0.5, 0, 4.4, 13.0 + deep, 4.4)
	for y: float in [4.6, 9.2, 13.0]:
		_box3("stone", t, 0, y, 0, 4.8, 0.35, 4.8, shade(Color.WHITE, 1.1))
	for i in 4:
		var f := t * Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		kit.lathe("glow", _at(f, 0, 11.1, 2.2, Basis(Vector3.RIGHT, PI / 2)), PackedVector2Array([Vector2(1.25, 0), Vector2(1.25, 0.06), Vector2(0, 0.08)]), 24, Color(0.42, 0.36, 0.26))
		_box3("clean", f, 0, 11.45, 2.32, 0.1, 0.8, 0.05, IRON)
		_box3("clean", f, 0.25, 11.1, 2.32, 0.55, 0.1, 0.05, IRON)
		_box3("glow", f, 0, 7.0, 2.2, 0.6, 1.5, 0.06, shade(WARM, 0.7))
	kit.lathe("roof", _at(t, 0, 13.1, 0, Basis(Vector3.UP, PI / 4)), PackedVector2Array([Vector2(3.6, 0), Vector2(2.2, 1.6), Vector2(0, 9.0)]), 4, Color(0.65, 0.8, 1.2))
	_box3("clean", t, 0, 22.3, 0, 0.1, 1.2, 0.1, Color("f2c14a"))
	_box3("clean", t, 0, 22.5, 0, 0.6, 0.1, 0.1, Color("f2c14a"))
	_drift(t, 4.4, 4.4)
	_foot(t, 0, -deep, 0)


## Tunnel couvert dans une tranchée : parois de roche, étais, lanternes. Le dessus est praticable.
func _tunnel(o: Dictionary) -> void:
	var a := _point(o.get("from"))
	var b := _point(o.get("to"))
	var width := _num(o, "width", 4.5)
	var h := _num(o, "height", 3.2)
	var xf := _along(a, b)
	var length := a.distance_to(b)
	var top := _num(o, "top", maxf(a.y, b.y) + h + 0.6, -50, 100)
	var flat := _along(Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
	flat.origin.y = 0.0
	var run := Vector2(b.x - a.x, b.z - a.z).length()
	var low := minf(a.y, b.y) - 0.8
	_solid_box("snow", _at(flat, 0, top - 0.25, 0), Vector3(width + 4.4, 0.5, run), Color.WHITE, 0.1)
	_box3("rock", flat, 0, top - 0.6, 0, width + 0.4, 0.4, run - 0.1, shade(Color.WHITE, 0.8))
	for s: float in [-1, 1]:
		_solid3("rock", flat, s * (width * 0.5 + 0.9), (low + top - 0.4) * 0.5, 0, 1.8, top - 0.4 - low, run - 0.1, shade(Color.WHITE, 0.85))
	var n := maxi(int(length / 3.6), 1)
	for i in n + 1:
		var p := a.lerp(b, clampf(float(i) / n, 0.03, 0.97))
		var beam := Transform3D(flat.basis, p)
		for s: float in [-1, 1]:
			_box3("wood", beam, s * (width * 0.5 - 0.12), h * 0.5, 0, 0.28, h + 0.6, 0.3, shade(DARK, 1.5))
			_box3("wood", beam, s * (width * 0.5 - 0.55), h - 0.42, 0, 0.18, 1.1, 0.2, shade(DARK, 1.5), Basis(Vector3.BACK, s * -0.8))
		_box3("wood", beam, 0, h, 0, width, 0.3, 0.34, shade(DARK, 1.5))
		_box3("glow", beam, 0, h - 0.45, 0, 0.24, 0.32, 0.24, WARM)
		if i % 2 == 0:
			_light(_at(beam, 0, h - 0.8, 0).origin, WARM, 3.0, 9.0)
	if o.get("rails", true):
		for s: float in [-0.5, 0.5]:
			_box3("clean", xf, s, 0.07, 0, 0.07, 0.1, length, Color(0.45, 0.42, 0.42))
		for i in int(length / 0.8):
			_box3("wood", xf, 0, 0.03, -length * 0.5 + (i + 0.5) * 0.8, 1.5, 0.08, 0.22, DARK)


func _arch(o: Dictionary) -> void:
	var xf := _frame(o)
	var width := _num(o, "width", 4.0, 2.0, 20.0)
	var h := _num(o, "height", 4.5, 2.5, 20.0)
	var mat := _mat(o, "stone")
	var deep := _depth(xf, width * 0.5 + 1.2, 1.0)
	for s: float in [-1, 1]:
		_solid3(mat, xf, s * (width * 0.5 + 0.6), (h - deep) * 0.5, 0, 1.2, h + deep, 1.5, _color(o))
		_box3(mat, xf, s * (width * 0.5 + 0.6), 0.3, 0, 1.5, 0.9, 1.8, shade(_color(o), 0.9))
		_box3("glow", xf, s * (width * 0.5 + 0.6), 2.3, 0.85, 0.24, 0.4, 0.2, WARM)
	for i in 7:
		var a := PI * i / 6.0
		_box3(mat, xf, cos(a) * width * 0.52, h - 0.5 + sin(a) * minf(width * 0.25, 1.1), 0, width * 0.32, 0.6, 1.4, shade(_color(o), 0.9 + 0.1 * (i % 2)), Basis(Vector3.BACK, (a - PI / 2) * 0.55))
	_solid3(mat, xf, 0, h + 0.95, 0, width + 2.8, 0.7, 1.7, _color(o))
	_snow_cap(_at(xf, 0, h + 1.3, 0), width + 2.8, 1.7, 0.24)
	_light(_at(xf, 0, h - 1.0, 1.4).origin, WARM, 1.8, 7.0)
	_foot(xf, width * 0.5 + 0.6, -deep, 0)


## Conteneur. « open » : ouvert aux deux bouts, on passe au travers.
func _container(o: Dictionary) -> void:
	var xf := _frame(o)
	var c := _color(o, Color("c4502e"))
	var length := _num(o, "length", 6.2, 2.5, 14.0)
	var deep := minf(_depth(xf, 1.3, length * 0.5), 1.2)
	var open: bool = o.get("open") is bool and o.open
	if open:
		_solid3("metal", xf, 0, 0.04 - deep * 0.5, 0, 2.6, 0.12 + deep, length, shade(c, 0.6))
		_solid3("metal", xf, 0, 2.62, 0, 2.6, 0.12, length, c)
		for s: float in [-1, 1]:
			_solid3("metal", xf, s * 1.25, 1.35, 0, 0.1, 2.5, length, c)
			for z: float in [-1, 1]:
				_box3("metal", xf, s * 1.75, 1.35, z * (length * 0.5 + 0.35), 0.08, 2.4, 1.2, shade(c, 0.9), Basis(Vector3.UP, s * z * 0.9))
		_box3("glow", xf, 0, 2.5, 0, 0.16, 0.08, 1.2, Color(0.8, 0.9, 1.0))
		_light(_at(xf, 0, 2.0, 0).origin, Color(0.8, 0.9, 1.0), 1.5, 5.0)
	else:
		_solid3("metal", xf, 0, 1.34 - deep * 0.5, 0, 2.6, 2.68 + deep, length, c)
		for x: float in [-0.35, 0.35]:
			_box3("clean", xf, x, 1.35, length * 0.5 + 0.05, 0.06, 2.3, 0.06, Color(0.75, 0.78, 0.82))
	for x: float in [-1.26, 1.26]:
		for z: float in [-1, 1]:
			_box3("metal", xf, x, 1.35, z * (length * 0.5 - 0.06), 0.16, 2.74, 0.18, shade(c, 0.7))
		for y: float in [0.1, 2.64]:
			_box3("metal", xf, x, y, 0, 0.14, 0.16, length, shade(c, 0.7))
	_snow_cap(_at(xf, 0, 2.7, 0), 2.6, length)
	_foot(xf, 0, -deep, 0)


func _radar(o: Dictionary) -> void:
	var xf := _frame(o)
	var r := _num(o, "radius", 3.4)
	var deep := _depth(xf, r)
	kit.lathe("metal", xf, PackedVector2Array([Vector2(r * 0.8, -deep), Vector2(r * 0.8, r * 0.7)]), 16, Color(0.75, 0.8, 0.86))
	var prof := PackedVector2Array()
	for i in 9:
		var a := lerpf(-0.55, PI / 2, i / 8.0)
		prof.append(Vector2(cos(a), sin(a)) * r)
	kit.lathe("clean", _at(xf, 0, r * 1.2, 0), prof, 14, Color(0.93, 0.95, 0.98))
	_collide_cylinder(_at(xf, 0, -deep, 0), r * 0.85, deep + r * 2.0)
	_box3("glow", xf, 0, r * 2.24, 0, 0.25, 0.25, 0.25, Color(1, 0.2, 0.15))
	_light(_at(xf, 0, r * 2.4, 0).origin, Color(1, 0.2, 0.15), 1.5, 8.0)
	_drift(xf, r * 1.6, r * 1.6)
	_foot(xf, 0, -deep, 0)


func _antenna(o: Dictionary) -> void:
	var xf := _frame(o)
	var h := _num(o, "height", 14.0, 3.0, 60.0)
	var red := Color("d2402f")
	for i in int(h / 1.6):
		var k := i * 1.6 / h
		var w := lerpf(1.3, 0.3, k)
		var c := red if i % 2 else Color(0.95, 0.95, 0.97)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_box3("clean", xf, q.x * w * 0.5, i * 1.6 + 0.6, q.y * w * 0.5, 0.09, 1.75, 0.09, c)
		for s: float in [-1, 1]:
			_box3("clean", xf, 0, i * 1.6 + 0.7, s * w * 0.5, 0.05, Vector2(w, 1.6).length(), 0.05, c, Basis(Vector3.BACK, s * atan2(w, 1.6)))
			_box3("clean", xf, s * w * 0.5, i * 1.6 + 0.7, 0, 0.05, Vector2(w, 1.6).length(), 0.05, c, Basis(Vector3.RIGHT, s * atan2(w, 1.6)))
	_box3("stone", xf, 0, -0.2, 0, 1.9, 0.8, 1.9)
	_collide_box(_at(xf, 0, 1.5, 0), Vector3(1.4, 4.0, 1.4))
	_box3("glow", xf, 0, h + 0.3, 0, 0.3, 0.3, 0.3, Color(1, 0.2, 0.15))
	_light(_at(xf, 0, h + 0.4, 0).origin, Color(1, 0.2, 0.15), 2.0, 12.0)


## Navire pris dans les glaces : pont accessible par deux passerelles, coque éventrée au milieu.
func _ship(o: Dictionary) -> void:
	var xf := _frame(o)
	var c := _color(o, Color("a8382e"))
	var deck := 3.3
	var half := 11.0
	var n := 11
	for i in n:
		var z0 := lerpf(-half, half, float(i) / n)
		var z1 := lerpf(-half, half, float(i + 1) / n)
		var w0 := _beam_width(z0 / half)
		var w1 := _beam_width(z1 / half)
		var w := maxf(w0, w1)
		_solid3("wood", xf, 0, deck - 0.12, (z0 + z1) * 0.5, w * 2.0, 0.24, z1 - z0 + 0.02)
		_box3("snow", xf, 0, deck + 0.02, (z0 + z1) * 0.5, w * 1.2, 0.05, z1 - z0)
		if i == n / 2:
			continue  # la brèche : on passe sous le pont
		for s: float in [-1, 1]:
			var p := Vector3(s * (w0 + w1) * 0.5, 0, (z0 + z1) * 0.5)
			var turn := Basis(Vector3.UP, atan2(s * (w1 - w0), z1 - z0))
			var long := Vector2(w1 - w0, z1 - z0).length() + 0.12
			_solid3("metal", xf, p.x, 1.15, p.z, 0.3, 4.3, long, c, turn)
			_solid3("wood", xf, p.x, deck + 0.45, p.z, 0.2, 0.75, long, shade(DARK, 1.5), turn)
			_box3("clean", xf, p.x, deck - 0.45, p.z, 0.36, 0.3, long, Color(0.95, 0.95, 0.95), turn)
			_box3("snow", xf, p.x, deck + 0.85, p.z, 0.28, 0.1, long, Color.WHITE, turn)
	_solid3("wood", xf, 0, 1.6, -half, 0.75, 5.4, 0.5, shade(DARK, 1.5))  # étrave
	# tableau arrière : la poupe est fermée, son pont reste ouvert pour une passerelle
	_solid3("metal", xf, 0, 1.15, half, _beam_width(1.0) * 2.0 + 0.3, 4.3, 0.3, shade(c, 0.85))
	for z: float in [-1.0, 1.0]:  # cloisons de part et d'autre de la brèche
		_solid3("metal", xf, 0, 1.15, z * 1.05, 7.0, 4.2, 0.2, shade(c, 0.6))
	_light(_at(xf, 0, 2.4, 0).origin, WARM, 2.5, 6.0)
	_box3("glow", xf, 0, 2.95, 0, 0.3, 0.2, 0.3, WARM)
	# passerelle de commandement, mât, treuil
	var cab := _at(xf, 0, deck, 6.0)
	_solid3("wood", cab, 0, 1.3, 0, 3.6, 2.6, 2.8, Color(1.0, 0.98, 0.95))
	for x: float in [-1.0, 0.0, 1.0]:
		_box3("glow", cab, x, 1.7, -1.42, 0.75, 0.7, 0.06, shade(WARM, 0.8))
	_solid3("wood", cab, 0, 2.7, 0, 4.2, 0.2, 3.4, shade(c, 0.9))
	_snow_cap(_at(cab, 0, 2.8, 0), 4.2, 3.4)
	kit.lathe("wood", _at(xf, 0, deck, -4.2), PackedVector2Array([Vector2(0.26, 0), Vector2(0.12, 9.5)]), 9, shade(DARK, 1.7))
	_collide_cylinder(_at(xf, 0, deck, -4.2), 0.26, 6.0)
	_box3("wood", xf, 0, deck + 7.0, -4.2, 5.5, 0.16, 0.16, shade(DARK, 1.7))
	for s: float in [-1, 1]:
		kit.box("clean", _along(xf * Vector3(0, deck + 9.2, -4.2), xf * Vector3(s * 3.2, deck + 0.8, -2.0)), Vector3(0.04, 0.04, 9.3), IRON, 0.0)
		_bulbs(xf * Vector3(0, deck + 9.2, -4.2), xf * Vector3(0, deck + (0.9 if s < 0 else 2.9), s * (9.5 if s < 0 else 4.7)), 0.05)
	_crate({"pos": _list(xf * Vector3(1.6, deck, -6.4)), "rot": 12})
	_barrel({"pos": _list(xf * Vector3(-1.9, deck, -1.8))})
	_barrel({"pos": _list(xf * Vector3(-2.4, deck, 2.6))})
	_crate({"pos": _list(xf * Vector3(2.2, deck, 1.2)), "rot": 40})


static func _beam_width(t: float) -> float:
	return 3.5 * (1.0 - pow(maxf(-t, 0.0), 2.6) * 0.92) * (1.0 - pow(maxf(t, 0.0), 5.0) * 0.35)


func _crane(o: Dictionary) -> void:
	var xf := _frame(o)
	var y := _color(o, Color("f2b632"))
	var deep := _depth(xf, 1.6)
	_solid3("stone", xf, 0, 0.35 - deep * 0.5, 0, 3.2, 0.7 + deep, 3.2)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_solid3("clean", xf, q.x * 0.8, 5.0, q.y * 0.8, 0.2, 9.0, 0.2, y)
	for i in 6:
		for s: float in [-1, 1]:
			_box3("clean", xf, 0, 1.6 + i * 1.5, s * 0.8, 0.1, 2.2, 0.1, y, Basis(Vector3.BACK, (1.0 if i % 2 else -1.0) * 0.82))
			_box3("clean", xf, s * 0.8, 1.6 + i * 1.5, 0, 0.1, 2.2, 0.1, y, Basis(Vector3.RIGHT, (1.0 if i % 2 else -1.0) * 0.82))
	_box3("clean", xf, 0, 9.7, 3.2, 0.7, 0.7, 13.0, y)
	_box3("stone", xf, 0, 9.3, -2.6, 1.6, 1.5, 1.4)
	_box3("glow", xf, 1.0, 8.8, 0.3, 1.1, 1.3, 1.3, shade(WARM, 0.6))
	_box3("clean", xf, 0, 7.4, 8.6, 0.05, 4.2, 0.05, IRON)
	_box3("metal", xf, 0, 4.6, 8.6, 2.0, 1.5, 2.6, Color("3f7fc4"))
	_box3("snow", xf, 0, 5.4, 8.6, 1.95, 0.14, 2.55)
	_foot(xf, 0, -deep, 0)


## Pan de mur en ruine, brisé en escalier.
func _ruin(o: Dictionary) -> void:
	var a := MapFile.vec3(o.get("from"))
	var b := MapFile.vec3(o.get("to"))
	var h := _num(o, "height", 2.6)
	var mat := _mat(o, "stone")
	var n := maxi(int(a.distance_to(b) / 1.1), 1)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		p.y = terrain.height(p.x, p.z)
		var xf := _along(Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
		xf.origin = p
		var top := h * rng.randf_range(0.5, 1.0)
		_solid3(mat, xf, 0, top * 0.5 - 0.5, 0, 0.8, top + 1.0, 1.12, _color(o))
		_snow_cap(_at(xf, 0, top, 0), 0.8, 1.12)
