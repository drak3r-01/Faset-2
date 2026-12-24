class_name PlayerModel
extends Node3D
## Personnage en tenue d'hiver, une silhouette par classe, animé par le code. Regarde vers -Z.
## La couleur du joueur ou de l'équipe domine toujours : on sait d'un coup d'œil qui viser.

const SKINS: Array[Color] = [Color("ffd9b8"), Color("e9b78e"), Color("b9804f"), Color("8a5836")]
const TEAM_COLORS: Array[Color] = [Color("e23d43"), Color("2f7df0")]
const SOLO_COLORS: Array[Color] = [Color("e8483f"), Color("2f86f0"), Color("38b266"), Color("f0a22e"),
	Color("9b57e0"), Color("ec5fa4"), Color("22b5bd"), Color("d9d14a"), Color("6a5acd"), Color("ff7f50"),
	Color("4c8c4a"), Color("5b6b8c")]
const WHITE := Color(0.95, 0.97, 1.0)
const DARK := Color(0.17, 0.2, 0.3)
const LEATHER := Color(0.36, 0.23, 0.16)
const GOLD := Color("ffcf4a")

static var _meshes := {}
static var _overlays := {}

var _torso := Node3D.new()
var _head := Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _ball := MeshInstance3D.new()
var _parts: Array[MeshInstance3D] = []
var _built := ""
var _aura := ""
var _stride := 0.0
var _swing := 0.0
var _lean := 0.0
var _clock := 0.0


func _init() -> void:
	add_child(_torso)
	_torso.add_child(_head)
	_head.position.y = 1.32
	for s: float in [-1, 1]:
		var arm := Node3D.new()
		arm.position = Vector3(s * 0.33, 1.2, 0)
		_torso.add_child(arm)
		_arms.append(arm)
		var leg := Node3D.new()
		leg.position = Vector3(s * 0.15, 0.62, 0)
		add_child(leg)
		_legs.append(leg)
		var wing := Node3D.new()
		wing.position = Vector3(s * 0.06, 1.1, 0.2)
		_torso.add_child(wing)
		_wings.append(wing)
	_ball.mesh = ball_mesh()
	_ball.scale = Vector3.ONE * 0.8
	_ball.position = Vector3(0, -0.62, -0.05)
	_arms[1].add_child(_ball)


func setup(color: Color, pid: int, kind := 0) -> void:
	var key := "%s|%d|%d" % [color.to_html(), pid % SKINS.size(), kind]
	if key == _built:
		return
	_built = key
	for p in _parts:
		p.free()
	_parts.clear()
	scale = Vector3.ONE * float(Kinds.stat(kind, "size", 1.0))
	_part(_torso, "torso", color, pid, kind)
	_part(_head, "head", color, pid, kind)
	for i in 2:
		_part(_arms[i], "arm", color, pid, kind)
		_part(_legs[i], "leg", color, pid, kind)
		if kind == Kinds.FAIRY:
			_part(_wings[i], "wing%d" % i, color, pid, kind)


func throw() -> void:
	_swing = 1.0


## Halo doré quand un pouvoir est actif, givre bleu quand le joueur est ralenti.
func glow(boosted: bool, slowed: bool) -> void:
	var want := "slow" if slowed else ("boost" if boosted else "")
	if want == _aura:
		return
	_aura = want
	for p in _parts:
		p.material_overlay = _overlay(want)


static func _overlay(id: String) -> Material:
	if id == "":
		return null
	if not _overlays.has(id):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/aura.gdshader")
		m.set_shader_parameter("color", Color("7fd4ff") if id == "slow" else Color("ffc14a"))
		_overlays[id] = m
	return _overlays[id]


## speed : vitesse au sol ; low : glissade ou accroupi ; charge : 0 à 1.
func animate(dt: float, speed: float, pitch: float, on_floor: bool, low: bool, charge: float) -> void:
	_clock += dt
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
	var bob := absf(cos(_stride)) * 0.05 * run + sin(_clock * 2.2) * 0.008
	for leg in _legs:
		leg.position.y = 0.62 - _lean * 0.4
	_torso.position = Vector3(0, bob - _lean * 0.5, _lean * 0.18)
	_torso.rotation = Vector3(-0.12 * run + _lean * 0.35, step * 0.09 * run, 0)
	_head.rotation.x = clampf(pitch, -0.9, 0.9) - _torso.rotation.x
	_arms[0].rotation.x = -step * 0.7 * run + 0.25 + _lean * 0.5
	var ready_ := 0.9 + pitch + charge * 1.6
	_arms[1].rotation.x = lerpf(ready_, ready_ + 2.0, sin(_swing * PI)) + step * 0.25 * run
	_ball.visible = _swing < 0.3
	_ball.scale = Vector3.ONE * (0.8 + charge * 1.2)
	var flap := sin(_clock * (22.0 if not on_floor else 6.0)) * 0.3
	_wings[0].rotation.y = -0.35 + flap
	_wings[1].rotation.y = 0.35 - flap


static func ball_mesh() -> ArrayMesh:
	if not _meshes.has("ball"):
		var k := Kit.new()
		k.ball("toon", Transform3D.IDENTITY, Vector3.ONE * 0.12, Color(0.93, 0.96, 1.0), 16)
		var mesh := k.to_mesh()
		mesh.surface_set_material(0, Mats.toon())
		_meshes["ball"] = mesh
	return _meshes["ball"]


func _part(parent: Node3D, id: String, color: Color, pid: int, kind: int) -> void:
	var skin := pid % SKINS.size()
	var key := "%s|%s|%d|%d" % [id, color.to_html(), kind, skin if id == "head" else 0]
	if not _meshes.has(key):
		var k := Kit.new()
		k.fine = true
		match id:
			"torso": _torso_shape(k, color, kind)
			"head": _head_shape(k, color, SKINS[skin], kind)
			"arm": arm_shape(k, color, kind)
			"leg": _leg_shape(k, color, kind)
			_: _wing_shape(k, -1.0 if id == "wing0" else 1.0)
		var mesh := k.to_mesh()
		mesh.surface_set_material(0, Mats.toon() if not id.begins_with("wing") else _wing_material())
		_meshes[key] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_overlay = _overlay(_aura)
	parent.add_child(mi)
	_parts.append(mi)


static func _at(x: float, y: float, z: float, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b, Vector3(x, y, z))


static func fur(color: Color) -> Color:
	return Color(0.9, 0.95, 1.0).lerp(color, 0.12)


## Collier ou ourlet de fourrure : un anneau de boules inégales.
static func _ruff(k: Kit, y: float, rx: float, rz: float, size: float, color := WHITE) -> void:
	for i in 14:
		var a := TAU * i / 14.0
		var s := size * (1.0 + 0.18 * sin(i * 2.7))
		k.ball("t", _at(cos(a) * rx, y + 0.012 * sin(i * 4.1), sin(a) * rz), Vector3(s, s * 0.9, s), color, 7)


static func _torso_shape(k: Kit, color: Color, kind: int) -> void:
	var accent := color.darkened(0.35)
	if kind == Kinds.YETI:
		var f := fur(color)
		k.ball("t", _at(0, 0.98, 0), Vector3(0.37, 0.42, 0.28), f, 16)
		k.ball("t", _at(0, 0.72, -0.02), Vector3(0.34, 0.28, 0.28), f, 14)
		k.ball("t", _at(0, 0.86, -0.13), Vector3(0.23, 0.26, 0.17), Color(1, 1, 1), 12)
		for i in 26:  # mèches de poils
			var a := TAU * i * 0.382
			var y := 0.62 + 0.62 * (i / 26.0)
			var r := 0.36 - 0.06 * absf(y - 0.95)
			if sin(a) < -0.55:
				continue
			var out := Vector3(cos(a), -0.75, sin(a) * 0.8).normalized()
			k.lathe("t", _at(cos(a) * r * 0.92, y, sin(a) * r * 0.72, Basis(Quaternion(Vector3.UP, out))), PackedVector2Array([Vector2(0.07, 0), Vector2(0, 0.17)]), 4, f.darkened(0.06 * (i % 3)), true)
		k.lathe("t", _at(0, 0.52, 0), PackedVector2Array([Vector2(0.31, 0), Vector2(0.35, 0.1), Vector2(0.35, 0.2)]), 14, color)
		k.lathe("t", _at(0, 1.2, 0), PackedVector2Array([Vector2(0.24, 0), Vector2(0.31, 0.06), Vector2(0.27, 0.14)]), 14, color, true)
		k.box("t", _at(-0.13, 1.02, -0.3, Basis(Vector3.BACK, 0.12)), Vector3(0.15, 0.4, 0.06), color, 0.025)
		k.box("t", _at(-0.13, 0.84, -0.31, Basis(Vector3.BACK, 0.12)), Vector3(0.155, 0.06, 0.065), WHITE, 0.02)
		return
	if kind == Kinds.FAIRY:
		k.lathe("t", _at(0, 0.36, 0), PackedVector2Array([Vector2(0, 0.06), Vector2(0.44, 0), Vector2(0.4, 0.16), Vector2(0.24, 0.46), Vector2(0.21, 0.56), Vector2(0.25, 0.78), Vector2(0.2, 0.92), Vector2(0, 0.95)]), 18, color, true)
		for i in 9:  # pans de glace sur la robe
			var a := TAU * i / 9.0
			k.lathe("t", _at(cos(a) * 0.36, 0.52, sin(a) * 0.36, Basis(Quaternion(Vector3.UP, Vector3(cos(a) * 0.35, -1, sin(a) * 0.35).normalized()))), PackedVector2Array([Vector2(0.07, 0), Vector2(0.05, 0.1), Vector2(0, 0.24)]), 4, color.lightened(0.45))
		_ruff(k, 0.38, 0.42, 0.42, 0.065)
		_ruff(k, 1.22, 0.19, 0.16, 0.075)
		k.lathe("t", _at(0, 0.86, 0), PackedVector2Array([Vector2(0.225, 0), Vector2(0.235, 0.04), Vector2(0.225, 0.08)]), 16, GOLD, true)
		k.box("t", _at(0, 0.9, -0.23, Basis(Vector3.BACK, PI / 4)), Vector3(0.09, 0.09, 0.03), Color("bff0ff"), 0.01)
		return
	# buste commun : doudoune ronde, col, ceinture
	var broad := 0.32 if kind != Kinds.ELF else 0.28
	k.lathe("t", _at(0, 0.56, 0), PackedVector2Array([Vector2(0, 0), Vector2(broad * 0.92, 0.02), Vector2(broad, 0.12), Vector2(broad * 0.94, 0.3), Vector2(broad * 0.98, 0.5), Vector2(broad * 0.72, 0.7), Vector2(0, 0.76)]), 18, color, true)
	for y: float in ([0.78, 0.98] if kind == Kinds.GUNNER else []):  # boudins de la doudoune
		k.lathe("t", _at(0, y, 0), PackedVector2Array([Vector2(broad * 0.95, 0), Vector2(broad * 1.07, 0.09), Vector2(broad * 0.95, 0.18)]), 18, color, true)
	k.box("t", _at(0, 0.9, -broad * 0.93), Vector3(0.09, 0.5, 0.05), WHITE if kind != Kinds.BUILDER else accent, 0.02)
	match kind:
		Kinds.ELF:
			for i in 10:  # collerette à pointes
				var a := TAU * i / 10.0
				var tone := WHITE if i % 2 else color.lightened(0.25)
				k.lathe("t", _at(cos(a) * 0.17, 1.24, sin(a) * 0.17, Basis(Quaternion(Vector3.UP, Vector3(cos(a), -0.75, sin(a)).normalized()))), PackedVector2Array([Vector2(0.085, 0), Vector2(0.07, 0.08), Vector2(0, 0.22)]), 4, tone)
			k.lathe("t", _at(0, 0.66, 0), PackedVector2Array([Vector2(0.285, 0), Vector2(0.3, 0.05), Vector2(0.285, 0.1)]), 18, LEATHER, true)
			k.box("t", _at(0, 0.71, -0.29), Vector3(0.13, 0.12, 0.04), GOLD, 0.02)
			for i in 9:
				var a := TAU * i / 9.0
				k.lathe("t", _at(cos(a) * 0.25, 0.62, sin(a) * 0.25, Basis(Quaternion(Vector3.UP, Vector3(cos(a) * 0.3, -1, sin(a) * 0.3).normalized()))), PackedVector2Array([Vector2(0.1, 0), Vector2(0, 0.17)]), 4, accent if i % 2 else color)
		Kinds.GUNNER:
			_ruff(k, 1.23, 0.21, 0.19, 0.085, Color("c79a6b"))
			for i in 8:  # cartouchière de boules
				var t := i / 7.0
				var a := lerpf(-2.6, -0.45, t)
				k.ball("t", _at(cos(a) * 0.33, lerpf(0.72, 1.18, t), sin(a) * 0.33), Vector3.ONE * 0.062, WHITE, 8)
			k.box("t", _at(0, 0.95, -0.325, Basis(Vector3.BACK, 0.62)), Vector3(0.62, 0.07, 0.03), LEATHER, 0.012)
			k.box("t", _at(0, 0.95, 0.36), Vector3(0.42, 0.5, 0.2), LEATHER.lightened(0.1), 0.07)
			k.ball("t", _at(0, 1.24, 0.36), Vector3(0.2, 0.12, 0.14), WHITE, 10)
			k.lathe("t", _at(0, 0.62, 0), PackedVector2Array([Vector2(0.325, 0), Vector2(0.345, 0.05), Vector2(0.325, 0.1)]), 18, LEATHER, true)
		Kinds.BUILDER:
			for y: float in [0.8, 1.0]:
				k.lathe("t", _at(0, y, 0), PackedVector2Array([Vector2(0.315, 0), Vector2(0.332, 0.01), Vector2(0.332, 0.05), Vector2(0.315, 0.06)]), 18, Color("e9ff5a"), true)
			for s: float in [-1, 1]:
				k.box("t", _at(s * 0.16, 1.05, -0.27), Vector3(0.07, 0.4, 0.05), Color("e9ff5a"), 0.015)
				k.box("t", _at(s * 0.25, 0.6, -0.16), Vector3(0.14, 0.18, 0.13), LEATHER, 0.03)
			k.lathe("t", _at(0, 0.64, 0), PackedVector2Array([Vector2(0.325, 0), Vector2(0.345, 0.05), Vector2(0.325, 0.1)]), 18, LEATHER, true)
			k.box("t", _at(0, 0.69, -0.34), Vector3(0.12, 0.1, 0.03), GOLD, 0.015)
			# pelle dans le dos
			var back := Basis(Vector3.BACK, 0.5)
			k.box("t", _at(0.02, 1.0, 0.36, back), Vector3(0.05, 1.0, 0.05), Color("b98a5a"), 0.02)
			k.box("t", _at(-0.27, 1.5, 0.36, back), Vector3(0.24, 0.3, 0.045), Color("9fb2c8"), 0.02)
			_ruff(k, 1.22, 0.19, 0.17, 0.06, color.lightened(0.25))


static func _head_shape(k: Kit, color: Color, skin: Color, kind: int) -> void:
	var accent := color.darkened(0.3)
	if kind == Kinds.YETI:
		var f := fur(color)
		k.ball("t", _at(0, 0.24, 0), Vector3(0.29, 0.29, 0.27), f, 16)
		k.ball("t", _at(0, 0.21, -0.12), Vector3(0.21, 0.2, 0.17), Color("8fc6ee"), 14)
		k.box("t", _at(0, 0.36, -0.25), Vector3(0.3, 0.05, 0.08), f.darkened(0.12), 0.02)
		k.box("t", _at(0, 0.09, -0.27), Vector3(0.17, 0.05, 0.03), Color("27405e"), 0.015)
		for s: float in [-1, 1]:
			k.lathe("t", _at(s * 0.055, 0.07, -0.285), PackedVector2Array([Vector2(0.018, 0), Vector2(0, 0.06)]), 5, WHITE)
			var last := Vector3(s * 0.2, 0.42, 0)  # cornes recourbées
			for i in 5:
				var a := i * 0.36
				var next := last + Vector3(s * cos(a) * 0.075, sin(a) * 0.075, 0)
				k.limb("t", last, next, 0.062 - i * 0.011, 0.052 - i * 0.011, Color("e8d9b4").darkened(i * 0.05), 8)
				last = next
		for i in 11:
			var a := TAU * i / 11.0 + 0.2
			k.lathe("t", _at(cos(a) * 0.12, 0.45, sin(a) * 0.12, Basis(Quaternion(Vector3.UP, Vector3(cos(a), 0.9, sin(a)).normalized()))), PackedVector2Array([Vector2(0.075, 0), Vector2(0, 0.16)]), 4, f, true)
		_eyes(k, 0.27, -0.27, 0.088, 0.045)
		return
	k.ball("t", _at(0, 0.2, 0), Vector3(0.215, 0.215, 0.205), skin, 18)
	k.ball("t", _at(0, 0.165, -0.21), Vector3(0.036, 0.034, 0.04), skin.lerp(Color("ff7a6a"), 0.4), 8)
	for s: float in [-1, 1]:
		k.ball("t", _at(s * 0.125, 0.135, -0.158), Vector3(0.042, 0.03, 0.02), skin.lerp(Color("ff6a6a"), 0.45), 8)
	_eyes(k, 0.215, -0.19, 0.08, 0.042)
	for i in 5:  # sourire
		var a := (i - 2) * 0.42
		k.box("t", _at(sin(a) * 0.075, 0.115 - cos(a) * 0.05, -0.186 + 0.012 * absf(i - 2), Basis(Vector3.BACK, a)), Vector3(0.036, 0.017, 0.02), Color("7a3030"), 0.007)
	for s: float in [-1, 1]:
		k.box("t", _at(s * 0.082, 0.29, -0.19, Basis(Vector3.BACK, s * (-0.12 if kind != Kinds.GUNNER else 0.22))), Vector3(0.085, 0.022, 0.03), Color("5a3a26") if kind != Kinds.FAIRY else Color("b9cfe6"), 0.008)
	match kind:
		Kinds.ELF:
			for s: float in [-1, 1]:
				k.lathe("t", _at(s * 0.19, 0.19, 0.01, Basis(Vector3.BACK, -s * 1.15)), PackedVector2Array([Vector2(0.055, 0), Vector2(0.05, 0.07), Vector2(0, 0.22)]), 7, skin, true)
			var last := Vector3(0, 0.33, 0.0)  # bonnet pointu qui retombe
			var r := 0.215
			for i in 7:
				var a := i * 0.27
				var next := last + Vector3(sin(a) * 0.05, cos(a) * 0.1, sin(a) * 0.09)
				k.limb("t", last, next, r, r * 0.78, color if i % 2 == 0 else color.lightened(0.12), 12)
				r *= 0.78
				last = next
			k.ball("t", _at(last.x, last.y - 0.02, last.z), Vector3.ONE * 0.06, GOLD, 9)
			_ruff(k, 0.33, 0.21, 0.2, 0.062)
		Kinds.GUNNER:
			var hide := Color("7a4e32")
			k.lathe("t", _at(0, 0.27, 0.005), PackedVector2Array([Vector2(0.235, 0), Vector2(0.245, 0.1), Vector2(0.2, 0.2), Vector2(0, 0.235)]), 16, color, true)
			k.box("t", _at(0, 0.38, -0.215), Vector3(0.36, 0.17, 0.09), hide.lightened(0.25), 0.04)
			for s: float in [-1, 1]:
				k.box("t", _at(s * 0.225, 0.17, 0.02), Vector3(0.08, 0.28, 0.2), hide.lightened(0.25), 0.04)
				k.ball("t", _at(s * 0.085, 0.37, -0.262), Vector3(0.075, 0.062, 0.035), Color("2a2f3a"), 10)
				k.ball("t", _at(s * 0.085, 0.37, -0.283), Vector3(0.056, 0.045, 0.025), Color("ff9a2e"), 10)
			k.box("t", _at(0, 0.115, -0.2), Vector3(0.13, 0.03, 0.03), hide, 0.012)
		Kinds.BUILDER:
			k.lathe("t", _at(0, 0.3, 0), PackedVector2Array([Vector2(0.3, -0.015), Vector2(0.3, 0.015), Vector2(0.24, 0.03), Vector2(0.235, 0.12), Vector2(0.17, 0.2), Vector2(0, 0.235)]), 18, Color("ffcb2e"), true)
			k.box("t", _at(0, 0.48, 0), Vector3(0.07, 0.1, 0.36), Color("ffdc62"), 0.03)
			k.box("t", _at(0, 0.32, -0.26), Vector3(0.26, 0.025, 0.12), Color("ffcb2e"), 0.01)
			k.lathe("t", _at(0, 0.42, -0.2, Basis(Vector3.RIGHT, -PI / 2)), PackedVector2Array([Vector2(0.055, 0), Vector2(0.06, 0.05), Vector2(0, 0.055)]), 10, Color("fffbe0"))
			k.lathe("t", _at(0, 0.335, 0), PackedVector2Array([Vector2(0.243, 0), Vector2(0.247, 0.04)]), 18, color)
			for i in 9:  # barbe
				var a := lerpf(0.35, PI - 0.35, i / 8.0)
				k.ball("t", _at(cos(a) * 0.16, 0.05 - sin(a) * 0.035, -sin(a) * 0.15), Vector3(0.055, 0.075, 0.05), Color("c8763a"), 7)
		Kinds.FAIRY:
			var hair := Color("eaf6ff").lerp(color, 0.15)
			k.ball("t", _at(0, 0.25, 0.035), Vector3(0.24, 0.225, 0.22), hair, 16)
			for s: float in [-1, 1]:
				k.limb("t", Vector3(s * 0.19, 0.22, 0.02), Vector3(s * 0.23, -0.08, 0.05), 0.075, 0.03, hair, 8)
				k.ball("t", _at(s * 0.09, 0.37, -0.14), Vector3(0.12, 0.06, 0.08), hair, 9)
			k.limb("t", Vector3(0, 0.2, 0.16), Vector3(0, -0.2, 0.24), 0.14, 0.04, hair, 10)
			for i in 7:  # couronne de glace
				var a := lerpf(-0.25, PI + 0.25, i / 6.0)
				var h := 0.12 + 0.12 * (1.0 - absf(i - 3) / 3.0)
				k.lathe("t", _at(cos(a) * 0.17, 0.4, -sin(a) * 0.16, Basis(Quaternion(Vector3.UP, Vector3(cos(a) * 0.25, 1, -sin(a) * 0.25).normalized()))), PackedVector2Array([Vector2(0.02, 0), Vector2(0.034, h * 0.55), Vector2(0, h)]), 5, Color("a8ecff"))
			k.lathe("t", _at(0, 0.385, 0), PackedVector2Array([Vector2(0.195, 0), Vector2(0.2, 0.02), Vector2(0.19, 0.04)]), 16, GOLD, true)


static func _eyes(k: Kit, y: float, z: float, x: float, size: float) -> void:
	for s: float in [-1, 1]:
		k.ball("t", _at(s * x, y, z), Vector3(size, size * 1.3, size * 0.45), Color(1, 1, 1), 9)
		k.ball("t", _at(s * x * 0.95, y - 0.004, z - size * 0.28), Vector3(size * 0.62, size * 0.85, size * 0.3), Color(0.07, 0.09, 0.14), 8)
		k.ball("t", _at(s * x * 0.95 + size * 0.2, y + size * 0.35, z - size * 0.52), Vector3.ONE * size * 0.2, Color(1, 1, 1), 5)


## Aussi utilisé pour les mains à la première personne.
static func arm_shape(k: Kit, color: Color, kind: int) -> void:
	var accent := color.darkened(0.35)
	match kind:
		Kinds.YETI:
			var f := fur(color)
			k.limb("t", Vector3(0, 0, 0), Vector3(0, -0.42, 0), 0.14, 0.115, f, 12)
			for i in 9:
				var a := TAU * i * 0.382
				k.lathe("t", _at(cos(a) * 0.1, -0.08 - i * 0.036, sin(a) * 0.1, Basis(Quaternion(Vector3.UP, Vector3(cos(a), -1.2, sin(a)).normalized()))), PackedVector2Array([Vector2(0.05, 0), Vector2(0, 0.13)]), 4, f, true)
			k.lathe("t", _at(0, -0.47, 0), PackedVector2Array([Vector2(0.11, 0), Vector2(0.125, 0.04), Vector2(0.11, 0.08)]), 12, color, true)
			k.ball("t", _at(0, -0.54, 0), Vector3(0.12, 0.12, 0.125), Color("8fc6ee"), 11)
		Kinds.FAIRY:
			k.limb("t", Vector3(0, 0, 0), Vector3(0, -0.4, 0), 0.075, 0.1, color.lightened(0.2), 10)
			for i in 8:
				var a := TAU * i / 8.0
				k.ball("t", _at(cos(a) * 0.09, -0.42, sin(a) * 0.09), Vector3.ONE * 0.045, WHITE, 6)
			k.ball("t", _at(0, -0.53, 0), Vector3(0.075, 0.09, 0.08), color.lightened(0.5), 9)
		_:
			k.limb("t", Vector3(0, 0, 0), Vector3(0, -0.4, 0), 0.115, 0.095, color, 12)
			var glove: Color = {Kinds.ELF: accent, Kinds.GUNNER: LEATHER, Kinds.BUILDER: Color("ffb52e")}[kind]
			k.lathe("t", _at(0, -0.47, 0), PackedVector2Array([Vector2(0.1, 0), Vector2(0.13, 0.03), Vector2(0.125, 0.07), Vector2(0.1, 0.1)]), 12, WHITE if kind != Kinds.GUNNER else Color("c79a6b"), true)
			k.ball("t", _at(0, -0.54, 0), Vector3(0.1, 0.105, 0.105), glove, 11)
			k.ball("t", _at(-0.08, -0.51, -0.04), Vector3(0.04, 0.06, 0.045), glove, 7)


static func _leg_shape(k: Kit, color: Color, kind: int) -> void:
	match kind:
		Kinds.YETI:
			k.limb("t", Vector3(0, 0, 0), Vector3(0, -0.42, 0), 0.155, 0.13, fur(color), 12)
			k.ball("t", _at(0, -0.53, -0.05), Vector3(0.14, 0.085, 0.2), Color("8fc6ee"), 11)
			for x: float in [-0.08, 0, 0.08]:
				k.ball("t", _at(x, -0.55, -0.22), Vector3(0.045, 0.045, 0.06), Color("8fc6ee"), 6)
		Kinds.ELF:
			for i in 5:  # collants rayés
				k.limb("t", Vector3(0, -0.09 * i, 0), Vector3(0, -0.09 * (i + 1), 0), 0.098, 0.098, WHITE if i % 2 else color.lightened(0.1), 10)
			k.ball("t", _at(0, -0.54, -0.05), Vector3(0.095, 0.08, 0.17), LEATHER, 10)
			k.limb("t", Vector3(0, -0.54, -0.2), Vector3(0, -0.46, -0.29), 0.05, 0.02, LEATHER, 7)
			k.ball("t", _at(0, -0.44, -0.3), Vector3.ONE * 0.035, GOLD, 6)
		Kinds.FAIRY:
			k.limb("t", Vector3(0, 0, 0), Vector3(0, -0.45, 0), 0.08, 0.07, Color("dff1ff"), 9)
			k.ball("t", _at(0, -0.54, -0.04), Vector3(0.08, 0.075, 0.14), color.lightened(0.35), 9)
			k.ball("t", _at(0, -0.42, 0), Vector3(0.1, 0.05, 0.1), WHITE, 8)
		_:
			var cloth := DARK if kind == Kinds.GUNNER else Color("3f5f8a")
			k.limb("t", Vector3(0, 0, 0), Vector3(0, -0.4, 0), 0.125, 0.11, cloth, 11)
			k.ball("t", _at(0, -0.53, -0.05), Vector3(0.115, 0.09, 0.18), LEATHER, 11)
			k.limb("t", Vector3(0, -0.38, 0), Vector3(0, -0.5, 0), 0.12, 0.115, LEATHER, 10)
			k.lathe("t", _at(0, -0.4, 0), PackedVector2Array([Vector2(0.12, 0), Vector2(0.145, 0.035), Vector2(0.12, 0.07)]), 11, WHITE if kind == Kinds.GUNNER else Color("ffb52e"), true)


static func _wing_shape(k: Kit, s: float) -> void:
	for w: Array in [[0.95, 0.62, 0.2], [0.35, 0.44, 0.15], [-0.35, 0.34, 0.12]]:
		var dir := Vector3(s * cos(w[0]), sin(w[0]), 0.25).normalized()
		k.ball("t", Transform3D(Basis(Quaternion(Vector3.UP, dir)), dir * float(w[1]) * 0.55), Vector3(w[2], w[1] * 0.55, 0.012), Color("bfeaff"), 12)


static func _wing_material() -> StandardMaterial3D:
	if not _meshes.has("wing_mat"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.7, 0.93, 1.0, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.3, 0.65, 0.9)
		m.emission_energy_multiplier = 0.7
		m.roughness = 0.15
		_meshes["wing_mat"] = m
	return _meshes["wing_mat"]
