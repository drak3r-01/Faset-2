class_name Kit
## Fabrique de géométrie. Regroupe tout ce qui partage un matériau et un secteur
## en un seul maillage : peu d'appels de dessin, et le hors-champ n'est pas dessiné.

const CHUNK := 48.0

class Buffer:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()


## Boîte aux arêtes adoucies : positions = coin + direction * arrondi.
static var _box_n := PackedVector3Array()

var fine := false  ## garder les arêtes douces même sur les petites pièces (personnages)

var _buffers := {}
var _materials := {}


func box(mat: String, xf: Transform3D, size: Vector3, color := Color.WHITE, bevel := 0.05) -> void:
	if _box_n.is_empty():
		_make_box_template()
	if bevel <= 0.0 or (not fine and minf(size.x, minf(size.y, size.z)) < 0.13):
		_plain_box(mat, xf, size, color)  # l'arrondi serait invisible : 12 triangles au lieu de 108
		return
	var r := minf(bevel, minf(size.x, minf(size.y, size.z)) * 0.45)
	var inner := size * 0.5 - Vector3.ONE * r
	var v := PackedVector3Array()
	v.resize(_box_n.size() / 2)
	var n := v.duplicate()
	for i in v.size():
		var side := _box_n[i * 2]
		var normal := _box_n[i * 2 + 1]
		v[i] = side * inner + normal * r
		n[i] = normal
	add(mat, xf, v, n, color)


func _plain_box(mat: String, xf: Transform3D, size: Vector3, color: Color) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for axis in 3:
		for dir: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = dir
			var u := Vector3.ZERO
			var w := Vector3.ZERO
			u[(axis + 1) % 3] = dir
			w[(axis + 2) % 3] = 1.0
			for q: Vector3 in [normal - u - w, normal + u + w, normal + u - w, normal - u - w, normal - u + w, normal + u + w]:
				v.append(q * size * 0.5)
				n.append(normal)
	add(mat, xf, v, n, color)


## Forme de révolution : `profile` liste des (rayon, hauteur) de bas en haut.
## `star` creuse un côté sur deux (sapins), `jitter` déforme (rochers).
func lathe(mat: String, xf: Transform3D, profile: PackedVector2Array, sides := 8, color := Color.WHITE,
		smooth := false, star := 0.0, jitter := 0.0, seed_ := 0) -> PackedVector3Array:
	var rings: Array[PackedVector3Array] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for p in profile:
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			var r := p.x * (1.0 - star * (s % 2))
			if jitter > 0.0:
				r *= 1.0 + rng.randf_range(-jitter, jitter)
			var y := p.y + (rng.randf_range(-jitter, jitter) * p.x * 0.5 if jitter > 0.0 else 0.0)
			ring.append(Vector3(cos(a) * r, y, sin(a) * r))
		rings.append(ring)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for k in rings.size() - 1:
		var slope := profile[k + 1] - profile[k]
		for s in sides:
			var s2 := (s + 1) % sides
			var a := rings[k][s]
			var b := rings[k][s2]
			var c := rings[k + 1][s2]
			var d := rings[k + 1][s]
			var na := Vector3.ZERO
			var nb := Vector3.ZERO
			if smooth:
				na = _lathe_normal(TAU * s / sides, slope)
				nb = _lathe_normal(TAU * s2 / sides, slope)
			for t: Array in [[a, b, c, na, nb, nb], [a, c, d, na, nb, na]]:
				var flat: Vector3 = (t[2] - t[0]).cross(t[1] - t[0])
				if flat.length_squared() < 1e-10:
					continue
				flat = flat.normalized()
				# le triangle doit se présenter dans le sens horaire vu de l'extérieur
				v.append_array(PackedVector3Array([t[0], t[1], t[2]]))
				if smooth:
					n.append_array(PackedVector3Array([t[3], t[4], t[5]]))
				else:
					n.append_array(PackedVector3Array([flat, flat, flat]))
	add(mat, xf, v, n, color)
	return v


## Ellipsoïde lisse ; `radii` : demi-axes.
func ball(mat: String, xf: Transform3D, radii: Vector3, color := Color.WHITE, sides := 12) -> void:
	var rows := maxi(sides / 2, 3)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for i in rows:
		for j in sides:
			var q: Array[Vector3] = []
			for ij: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				var up := PI * (float(ij.x) / rows - 0.5)
				var a := TAU * ij.y / sides
				q.append(Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)))
			for t: int in ([0, 2, 3] if i == 0 else []) + ([0, 1, 2] if i == rows - 1 else []) + ([0, 1, 2, 0, 2, 3] if i > 0 and i < rows - 1 else []):
				v.append(q[t] * radii)
				n.append((q[t] / radii).normalized())
	add(mat, xf, v, n, color)


## Membre arrondi de a à b : cône terminé par deux boules.
func limb(mat: String, a: Vector3, b: Vector3, ra: float, rb: float, color := Color.WHITE, sides := 10) -> void:
	var dir := (b - a).normalized()
	var turn := Basis(Quaternion(Vector3.UP, dir)) if dir.y > -0.999 else Basis(Vector3.RIGHT, PI)
	var length := a.distance_to(b)
	var prof := PackedVector2Array()
	for i in 4:
		var t := PI * 0.5 * i / 3.0
		prof.append(Vector2(sin(t) * ra, -cos(t) * ra))
	for i in 4:
		var t := PI * 0.5 * i / 3.0
		prof.append(Vector2(cos(t) * rb, length + sin(t) * rb))
	lathe(mat, Transform3D(turn, a), prof, sides, color, true)


## Peau facettée tendue entre des anneaux superposés, de bas en haut.
func skin(mat: String, xf: Transform3D, rings: Array[PackedVector3Array], color := Color.WHITE) -> PackedVector3Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var sides := rings[0].size()
	var closed: Array[PackedVector3Array] = [PackedVector3Array()]
	closed[0].resize(sides)
	closed[0].fill(_middle(rings[0]))  # le dessous est toujours fermé
	closed.append_array(rings)
	var tip := PackedVector3Array()
	tip.resize(sides)
	tip.fill(_middle(rings[-1]))
	closed.append(tip)
	for k in closed.size() - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			for t: Array in [[closed[k][s], closed[k][s2], closed[k + 1][s2]], [closed[k][s], closed[k + 1][s2], closed[k + 1][s]]]:
				var flat: Vector3 = (t[2] - t[0]).cross(t[1] - t[0])
				if flat.length_squared() < 1e-8:
					continue
				flat = flat.normalized()
				for p: Vector3 in t:  # arêtes à peine adoucies
					v.append(p)
					n.append((flat + Vector3(p.x, 0.0, p.z).normalized() * 0.3).normalized())
	add(mat, xf, v, n, color)
	return v


static func _middle(ring: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for p in ring:
		sum += p
	return sum / ring.size()


func add(mat: String, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, color: Color) -> void:
	if (mat == "snow" or mat == "ice") and not Biome.snowy():
		return  # ni neige sur les toits ni glaçons ; « powder » reste blanc partout
	if mat == "wood" and not Biome.snowy():
		mat = "board"  # la texture « wood » a de la neige peinte entre les planches
	var key := "%s|%d|%d" % [mat, floori(xf.origin.x / CHUNK), floori(xf.origin.z / CHUNK)]
	var b: Buffer = _buffers.get(key)
	if b == null:
		b = Buffer.new()
		_buffers[key] = b
		_materials[key] = mat
	b.v.append_array(xf * v)
	b.n.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * n)
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(color)
	b.c.append_array(c)


## Crée les maillages sous `parent`. Avec `material`, remplace ceux du décor.
func commit(parent: Node3D, material: Material = null) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for key: String in _buffers:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh(_buffers[key])
		mi.material_override = material if material else Mats.world(_materials[key])
		if _materials[key] == "glow":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		out.append(mi)
	_buffers.clear()
	return out


## Pour un petit objet mobile : tout dans un seul maillage, réutilisable.
func to_mesh() -> ArrayMesh:
	var all := Buffer.new()
	for b: Buffer in _buffers.values():
		all.v.append_array(b.v)
		all.n.append_array(b.n)
		all.c.append_array(b.c)
	_buffers.clear()
	return _mesh(all)


func _mesh(b: Buffer) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.v
	arrays[Mesh.ARRAY_NORMAL] = b.n
	arrays[Mesh.ARRAY_COLOR] = b.c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _lathe_normal(angle: float, slope: Vector2) -> Vector3:
	return Vector3(cos(angle) * slope.y, -slope.x, sin(angle) * slope.y).normalized()


static func _make_box_template() -> void:
	var steps: Array[Vector2] = [Vector2(-1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1)] # (côté, biseau)
	for axis in 3:
		for dir: float in [-1.0, 1.0]:
			for i in 3:
				for j in 3:
					var quad: Array[Array] = []
					for ij: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
						var side := Vector3.ZERO
						var normal := Vector3.ZERO
						side[axis] = dir
						normal[axis] = dir
						side[(axis + 1) % 3] = steps[ij[0]].x
						normal[(axis + 1) % 3] = steps[ij[0]].y
						side[(axis + 2) % 3] = steps[ij[1]].x
						normal[(axis + 2) % 3] = steps[ij[1]].y
						quad.append([side, normal.normalized()])
					var order := [0, 2, 1, 0, 3, 2] if dir > 0.0 else [0, 1, 2, 0, 2, 3]
					for q: int in order:
						_box_n.append(quad[q][0])
						_box_n.append(quad[q][1])
