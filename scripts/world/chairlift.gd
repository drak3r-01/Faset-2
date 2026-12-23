class_name Chairlift
## Ligne de télésiège complète : deux gares, pylônes, câbles qui pendent et sièges.
## `ground` : Callable(x, z) -> altitude du sol. Renvoie les repères des modèles placés.

const LANE := 1.6
const SPACING := 9.0  ## mètres entre deux sièges
const CLEAR := 5.2  ## hauteur minimale du câble pour qu'un siège passe au-dessus des joueurs


static func build(from: Vector3, to: Vector3, pylons: int, ground: Callable, parent: Node3D, body: PhysicsBody3D) -> Array[Transform3D]:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var line := Basis.looking_at(flat.normalized())
	var placed: Array[Transform3D] = []
	var cable := Models.info("chairlift_station").points.cable as Vector3
	var tops: Array[Vector3] = []
	for i in pylons + 2:
		var at := from.lerp(to, i / (pylons + 1.0))
		at.y = ground.call(at.x, at.z)
		var end := i == 0 or i == pylons + 1
		var xf := Transform3D(line * Basis(Vector3.UP, PI) if i == pylons + 1 else line, at)
		var model := "chairlift_station" if end else "chairlift_pylon"
		Models.place(model, xf, parent, body)
		placed.append(xf)
		tops.append(xf * (cable if end else Models.info(model).points.cable as Vector3))
		if end:  # sièges à l'embarquement ; celui de gauche redescend
			var points: Dictionary = Models.info(model).points
			Models.place("chairlift_chair", xf * Transform3D(Basis(), points.chair_1), parent, body)
			Models.place("chairlift_chair", xf * Transform3D(Basis(Vector3.UP, PI), points.chair_2), parent, body)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := SPACING * 0.5
	for i in tops.size() - 1:
		var span := tops[i].distance_to(tops[i + 1])
		var steps := maxi(int(span / 1.5), 4)
		for s: float in [-1, 1]:
			var last := Vector3.ZERO
			for k in steps + 1:
				var p := _hang(tops[i], tops[i + 1], float(k) / steps, span) + line.x * LANE * s
				if k > 0:
					_segment(st, last, p)
				last = p
		var next := run
		while next < span:
			for s: float in [-1, 1]:
				# les deux voies sont décalées : on ne se croise pas toujours au même endroit
				var q := next / span if s > 0 else 1.0 - next / span
				var p := _hang(tops[i], tops[i + 1], q, span) + line.x * LANE * s
				if p.y - float(ground.call(p.x, p.z)) >= CLEAR:
					Models.place("chairlift_chair", Transform3D(line if s > 0 else line * Basis(Vector3.UP, PI), p), parent)
			next += SPACING
		run = next - span
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Models.material("clean")
	parent.add_child(mi)
	return placed


static func _hang(a: Vector3, b: Vector3, t: float, span: float) -> Vector3:
	return a.lerp(b, t) - Vector3(0, span * 0.025 * 4.0 * t * (1.0 - t), 0)


static func _segment(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var f := Basis.looking_at((b - a).normalized())
	for i in 4:
		var n0 := f * Vector3(cos(TAU * i / 4.0), sin(TAU * i / 4.0), 0)
		var n1 := f * Vector3(cos(TAU * (i + 1) / 4.0), sin(TAU * (i + 1) / 4.0), 0)
		for v: Array in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]:
			st.set_color(Color(0.16, 0.17, 0.2))
			st.set_normal(v[1])
			st.add_vertex(v[0] + v[1] * 0.027)
