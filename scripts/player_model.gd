class_name PlayerModel
extends Node3D
## Personnage en tenue d'hiver, animé par le code. Regarde vers -Z.

const SKINS: Array[Color] = [Color("ffd9b8"), Color("e9b78e"), Color("b9804f"), Color("8a5836")]
const TEAM_COLORS: Array[Color] = [Color("e23d43"), Color("2f7df0")]
const SOLO_COLORS: Array[Color] = [Color("e8483f"), Color("2f86f0"), Color("38b266"), Color("f0a22e"),
	Color("9b57e0"), Color("ec5fa4"), Color("22b5bd"), Color("d9d14a"), Color("6a5acd"), Color("ff7f50"),
	Color("4c8c4a"), Color("5b6b8c")]

static var _meshes := {}

var _torso := Node3D.new()
var _head := Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _ball := MeshInstance3D.new()
var _stride := 0.0
var _swing := 0.0
var _lean := 0.0


func setup(color: Color, pid: int) -> void:
	add_child(_torso)
	_part(_torso, "torso", color, Vector3.ZERO)
	_torso.add_child(_head)
	_head.position.y = 1.32
	_part(_head, "head%d" % (pid % SKINS.size()), color, Vector3.ZERO)
	for s: float in [-1, 1]:
		var arm := Node3D.new()
		arm.position = Vector3(s * 0.33, 1.2, 0)
		_torso.add_child(arm)
		_part(arm, "arm", color, Vector3.ZERO)
		_arms.append(arm)
		var leg := Node3D.new()
		leg.position = Vector3(s * 0.15, 0.62, 0)
		add_child(leg)
		_part(leg, "leg", color, Vector3.ZERO)
		_legs.append(leg)
	_ball.mesh = ball_mesh()
	_ball.scale = Vector3.ONE * 0.8
	_ball.position = Vector3(0, -0.62, -0.05)
	_arms[1].add_child(_ball)


func throw() -> void:
	_swing = 1.0


## speed : vitesse au sol ; low : glissade ou accroupi ; charge : 0 à 1.
func animate(dt: float, speed: float, pitch: float, on_floor: bool, low: bool, charge: float) -> void:
	_stride += dt * minf(speed, 11.0) * 1.35
	_swing = move_toward(_swing, 0.0, dt * 4.5)
	_lean = lerpf(_lean, 1.0 if low else 0.0, 1.0 - exp(-dt * 14.0))
	var run := clampf(speed / 8.0, 0.0, 1.0) * (1.0 - _lean)
	var step := sin(_stride)
	if not on_floor:
		step = 0.6
		run = 0.8
	_legs[0].rotation.x = step * 0.85 * run + _lean * 1.35
	_legs[1].rotation.x = -step * 0.85 * run + _lean * 1.15
	var bob := absf(cos(_stride)) * 0.05 * run
	for leg in _legs:
		leg.position.y = 0.62 - _lean * 0.4
	_torso.position = Vector3(0, bob - _lean * 0.5, _lean * 0.18)
	_torso.rotation.x = -0.12 * run + _lean * 0.35
	_head.rotation.x = clampf(pitch, -0.9, 0.9) - _torso.rotation.x
	_arms[0].rotation.x = -step * 0.7 * run + 0.25 + _lean * 0.5
	var ready_ := 0.9 + pitch + charge * 1.6
	_arms[1].rotation.x = lerpf(ready_, ready_ + 2.0, sin(_swing * PI)) + step * 0.25 * run
	_arms[1].rotation.z = 0.0
	_ball.visible = _swing < 0.3
	_ball.scale = Vector3.ONE * (0.8 + charge * 1.2)


static func ball_mesh() -> ArrayMesh:
	if not _meshes.has("ball"):
		var k := Kit.new()
		var prof := PackedVector2Array()
		for i in 11:
			var a := PI * (i / 10.0 - 0.5)
			prof.append(Vector2(cos(a), sin(a)) * 0.12)
		k.lathe("toon", Transform3D.IDENTITY, prof, 16, Color(0.93, 0.96, 1.0), true)
		var mesh := k.to_mesh()
		mesh.surface_set_material(0, Mats.toon())
		_meshes["ball"] = mesh
	return _meshes["ball"]


func _part(parent: Node3D, id: String, color: Color, pos: Vector3) -> void:
	var key := id + color.to_html()
	if not _meshes.has(key):
		_meshes[key] = _build(id, color)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.position = pos
	parent.add_child(mi)


static func _build(id: String, color: Color) -> ArrayMesh:
	var k := Kit.new()
	k.fine = true
	var white := Color(0.96, 0.97, 1.0)
	var dark := Color(0.17, 0.2, 0.3)
	var accent := color.darkened(0.35)
	var at := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	if id == "torso":
		k.box("t", at.call(0, 0.93, 0), Vector3(0.56, 0.66, 0.36), color, 0.13)
		k.box("t", at.call(0, 0.63, 0), Vector3(0.6, 0.14, 0.4), white, 0.06)
		k.box("t", at.call(0, 0.92, -0.18), Vector3(0.09, 0.56, 0.05), white, 0.02)
		for y: float in [0.8, 0.95, 1.1]:
			k.box("t", at.call(0, y, -0.21), Vector3(0.06, 0.05, 0.03), dark, 0.0)
		k.box("t", at.call(0, 1.24, 0), Vector3(0.44, 0.16, 0.42), accent, 0.07)
		k.box("t", at.call(-0.13, 1.05, -0.21), Vector3(0.14, 0.36, 0.07), accent, 0.03)
	elif id.begins_with("head"):
		var skin: Color = SKINS[int(id.right(1))]
		k.box("t", at.call(0, 0.2, 0), Vector3(0.42, 0.4, 0.4), skin, 0.12)
		for x: float in [-0.1, 0.1]:
			k.box("t", at.call(x, 0.21, -0.2), Vector3(0.055, 0.09, 0.02), Color(0.08, 0.09, 0.13))
			k.box("t", at.call(x * 1.45, 0.12, -0.198), Vector3(0.07, 0.04, 0.012), Color(1.0, 0.55, 0.5))
		k.box("t", at.call(0, 0.15, -0.215), Vector3(0.07, 0.06, 0.06), Color(1.0, 0.6, 0.5))
		k.box("t", at.call(0, 0.33, 0), Vector3(0.48, 0.13, 0.46), white, 0.055)
		k.lathe("t", at.call(0, 0.37, 0), PackedVector2Array([Vector2(0.23, 0), Vector2(0.2, 0.13), Vector2(0.1, 0.23), Vector2(0, 0.26)]), 12, color, true)
		k.lathe("t", at.call(0, 0.58, 0), PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0.05), Vector2(0.1, 0.13), Vector2(0, 0.18)]), 8, white, true)
	elif id == "arm":
		k.box("t", at.call(0, -0.22, 0), Vector3(0.2, 0.52, 0.22), color, 0.085)
		k.box("t", at.call(0, -0.43, 0), Vector3(0.23, 0.09, 0.25), white, 0.04)
		k.box("t", at.call(0, -0.54, 0), Vector3(0.2, 0.18, 0.21), accent, 0.08)
	else:
		k.box("t", at.call(0, -0.22, 0), Vector3(0.22, 0.48, 0.25), dark, 0.07)
		k.box("t", at.call(0, -0.53, -0.04), Vector3(0.24, 0.18, 0.36), Color(0.36, 0.23, 0.16), 0.07)
		k.box("t", at.call(0, -0.42, 0), Vector3(0.26, 0.08, 0.29), white, 0.035)
	var mesh := k.to_mesh()
	mesh.surface_set_material(0, Mats.toon())
	return mesh
