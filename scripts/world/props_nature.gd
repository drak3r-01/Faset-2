class_name PropsNature
extends PropTools
## Nature : arbres, rochers, falaises, glace.


func _pine(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 6.0)
	pine(xf, s)
	_collide_cylinder(xf, 0.28 * s, 4.0 * s)


func pine(xf: Transform3D, s: float) -> void:
	var type: String = ["pine0", "pine1", "spruce", "laden", "young", "pine0"][rng.randi() % 6] if Biome.snowy() else Biome.pick(Biome.current.trees, rng)[0]
	tree(type, xf, s)


## Teinte et proportions varient d'un arbre à l'autre : deux voisins ne se ressemblent jamais.
func tree(type: String, xf: Transform3D, s: float) -> void:
	var tone := rng.randf_range(0.8, 1.12)
	var cool := rng.randf_range(-0.09, 0.09)
	var spin := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)).scaled(Vector3(s * rng.randf_range(0.9, 1.1), s * rng.randf_range(0.88, 1.2), s * rng.randf_range(0.9, 1.1)))
	flora.add(type, xf * Transform3D(spin, Vector3(0, -0.15, 0)), Color(tone * (1.0 - cool), tone, tone * (1.0 + cool)))


## Arbre choisi : « kind » est un nom de Flora.TREES.
func _tree(o: Dictionary) -> void:
	var kind := str(o.get("kind", ""))
	if kind not in Flora.TREES:
		kind = Biome.pick(Biome.current.trees, rng)[0] if Biome.current.trees else "snag"
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 6.0)
	tree(kind, xf, s)
	_collide_cylinder(xf, float(Flora.TRUNK.get(kind, 0.28)) * s, 3.4 * s)


## Petite plante sans obstacle : « kind » est un nom de Flora.NEAR.
func _plant(o: Dictionary) -> void:
	var kind := str(o.get("kind", ""))
	if Flora.NEAR.has(kind):
		flora.add(kind, _frame(o) * Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * _num(o, "scale", 1.0, 0.2, 4.0)), Vector3(0, -0.03, 0)))


func _birch(o: Dictionary) -> void:
	o = o.duplicate()
	o.kind = "birch%d" % (rng.randi() % 3)
	_tree(o)


func _bush(o: Dictionary) -> void:
	var s := _num(o, "scale", 1.0, 0.2, 4.0)
	flora.add("bush", _frame(o) * Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3.ZERO))


func _rock(o: Dictionary) -> void:
	var r := _num(o, "radius", 1.5)
	_boulder(_mat(o, "rock"), _frame(o), r, _num(o, "height", r * 1.1), _color(o))


## Rocher irrégulier, fermé dessous et prolongé sous le point le plus bas du sol.
func _boulder(mat: String, xf: Transform3D, r: float, h: float, color := Color.WHITE) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(xf.origin.x * 31.0 + xf.origin.z * 17.0)
	noise.frequency = 0.55
	noise.fractal_octaves = 3
	var sides := clampi(int(8 + r * 1.6), 10, 26)
	var rows := clampi(int(5 + h * 0.8), 6, 16)
	var deep := _depth(xf, r) + 0.3
	var rings: Array[PackedVector3Array] = []
	for k in rows + 1:
		var q := float(k) / rows
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			var dir := Vector3(cos(a), 0, sin(a))
			# flancs raides, sommet aplati : praticable et crédible
			var profile := pow(maxf(1.0 - pow(q, 3.2), 0.0), 0.5)
			var bulge := 1.0 + noise.get_noise_3dv(Vector3(dir.x * 1.6, q * h / r * 1.4, dir.z * 1.6) * 1.4) * 0.55
			var y := lerpf(-deep, h, q)
			ring.append(dir * r * profile * bulge + Vector3(0, y + (noise.get_noise_2d(a * 3.0, q * 9.0) * 0.3 * minf(r, 2.0) if k > 0 and k < rows else 0.0), 0))
		rings.append(ring)
	var hull := ConvexPolygonShape3D.new()
	hull.points = kit.skin(mat, xf, rings, color)
	_collide(hull, xf, mat == "ice")
	_mark(xf, r * 1.8, r * 1.8)
	_foot(xf, 0, -deep, 0)


## Falaise : muraille naturelle continue entre deux points, pour fermer un couloir.
func _cliff(o: Dictionary) -> void:
	var a := MapFile.vec3(o.get("from"))
	var b := MapFile.vec3(o.get("to"))
	var h := _num(o, "height", 5.0, 0.5, 60.0)
	var r := _num(o, "thick", 4.0, 1.0, 30.0) * 0.5
	var mat := _mat(o, "rock")
	a.y = 0.0
	b.y = 0.0
	var length := a.distance_to(b)
	var n := maxi(ceili(length / (r * 1.15)), 1)
	var side := (b - a).normalized().cross(Vector3.UP)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n) + side * rng.randf_range(-0.2, 0.2) * r
		p.y = terrain.height(p.x, p.z)
		_boulder(mat, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), r * rng.randf_range(0.95, 1.2), h * rng.randf_range(0.8, 1.15), _color(o))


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


func _logs(o: Dictionary) -> void:
	var xf := _laid(o, 1.6, 3.0)
	var length := _num(o, "length", 3.4, 0.5, 12.0)
	var y := 0.0
	for row: Array in [[-0.62, 0.0, 0.62], [-0.31, 0.31], [0.0]]:
		for x: float in row:
			var r := rng.randf_range(0.28, 0.33)
			var tone := rng.randf_range(0.8, 1.1)
			var log_ := _at(xf, x, 0.26 + y, 0, Basis(Vector3.RIGHT, PI / 2))
			kit.lathe("bark", log_, PackedVector2Array([Vector2(r, -length * 0.5), Vector2(r, length * 0.5)]), 9, shade(Color.WHITE, tone), true)
			for e: float in [-1, 1]:
				kit.lathe("clean", log_, PackedVector2Array([Vector2(0, e * length * 0.5), Vector2(r, e * length * 0.5)]) if e < 0 else PackedVector2Array([Vector2(r, length * 0.5), Vector2(0, length * 0.5)]), 9, Color("c99b66"))
		y += 0.52
	kit.box("snow", _at(xf, 0, 1.56, 0), Vector3(0.5, 0.14, length * 0.96), Color.WHITE, 0.06)
	_collide_box(_at(xf, 0, 0.3, 0), Vector3(1.85, 0.75, length))
	_collide_box(_at(xf, 0, 0.95, 0), Vector3(0.95, 1.1, length))


func _stump(o: Dictionary) -> void:
	var xf := _frame(o)
	var s := _num(o, "scale", 1.0, 0.2, 4.0)
	kit.lathe("bark", xf, PackedVector2Array([Vector2(0.62, -0.4) * s, Vector2(0.42, 0.15) * s, Vector2(0.38, 0.62) * s]), 9, Color.WHITE, true)
	kit.lathe("snow", _at(xf, 0, 0.6 * s, 0), PackedVector2Array([Vector2(0.38, 0) * s, Vector2(0.4, 0.06) * s, Vector2(0.25, 0.14) * s, Vector2(0, 0.16) * s]), 9, Color.WHITE, true)
	_collide_cylinder(xf, 0.4 * s, 0.68 * s)
