class_name View
extends Camera3D
## Vue à la première personne : caméra, mains, secousses et champ de vision.

const MOUSE := 0.0021

var game: Game

var _hands := Node3D.new()
var _right := Node3D.new()
var _left := Node3D.new()
var _ball := MeshInstance3D.new()
var _built_for := Color.TRANSPARENT
var _bob := 0.0
var _swing := 0.0
var _shake := 0.0
var _kick := 0.0
var _sway := Vector2.ZERO
var _fall := 0.0
var _place := 0.0
var _last_ammo := 0
var _last_wall := 0.0


func _ready() -> void:
	near = 0.05
	far = 900.0
	add_child(_hands)
	_hands.add_child(_right)
	_hands.add_child(_left)
	_right.scale = Vector3.ONE * 0.72
	_left.scale = Vector3.ONE * 0.72
	_ball.mesh = PlayerModel.ball_mesh()
	_ball.material_override = _hand_material()
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_right.add_child(_ball)
	_ball.position = Vector3(-0.02, 0.095, -0.05)
	game.hurt.connect(func(_from: Vector3) -> void: _shake = 1.0)
	game.hit_landed.connect(func(_d: float, killed: bool) -> void: _kick = 1.0 if killed else 0.4)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and game.me and game.me.alive:
		var move: Vector2 = event.screen_relative * MOUSE * Settings.sensitivity
		game.me.look(move)
		_sway = (_sway + move * 0.35).limit_length(0.09)


## Suit le joueur local. Appelé à chaque image par Main.
func follow(dt: float) -> void:
	var p := game.me
	if p == null:
		return
	if p.color != _built_for:
		_build_hands(p.color)
	_hands.visible = p.alive
	_shake = move_toward(_shake, 0.0, dt * 3.5)
	_kick = move_toward(_kick, 0.0, dt * 5.0)
	if not p.alive:
		_fall = minf(_fall + dt * 1.6, 1.0)
		position.y = lerpf(position.y, p.global_position.y + 2.6, 1.0 - exp(-dt * 3.0))
		rotation.x = lerp_angle(rotation.x, -0.5, 1.0 - exp(-dt * 3.0))
		return
	_fall = 0.0
	var speed := Vector2(p.motion.x, p.motion.z).length()
	var running := p.is_on_floor() and not p.low
	_bob += dt * speed * 1.25 * float(running)
	var bob := Vector2(sin(_bob) * 0.018, absf(cos(_bob)) * 0.03) * clampf(speed / 8.0, 0.0, 1.0) * float(running)
	position = p.smooth_pos() + Vector3(0, p.eye + bob.y, 0)
	var jolt := _shake * _shake * 0.035
	rotation = Vector3(p.pitch + randf_range(-jolt, jolt), p.yaw + randf_range(-jolt, jolt),
		lerpf(rotation.z, (0.05 if p.sliding else 0.0) - p.wish.x * 0.012, 1.0 - exp(-dt * 10.0)))
	fov = lerpf(fov, Settings.fov * 0.72 + clampf(speed - 8.0, 0.0, 9.0) * 1.1 - p.charge * 5.0 - _kick * 1.5, 1.0 - exp(-dt * 9.0))
	_animate_hands(p, dt, bob)


func _animate_hands(p: Player, dt: float, bob: Vector2) -> void:
	if p.ammo < _last_ammo:
		_swing = 1.0
	_last_ammo = p.ammo
	if p.wall_left > _last_wall:
		_place = 1.0
	_last_wall = p.wall_left
	_swing = move_toward(_swing, 0.0, dt * 4.6)
	_place = move_toward(_place, 0.0, dt * 2.6)
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-dt * 11.0))
	_hands.position = Vector3(bob.x + _sway.x, -bob.y * 0.7 - _sway.y + clampf(-p.velocity.y * 0.004, -0.05, 0.05), 0)
	var s := sin(_swing * PI)
	var reload := sin(clampf(p.reload_left / Player.RELOAD_TIME, 0.0, 1.0) * PI)
	var pack := sin(p.reload_left * 22.0) * 0.03 * reload
	var place := sin(_place * PI)
	_right.position = Vector3(0.33 - s * 0.16 - reload * 0.17 + pack, -0.31 + s * 0.13 - reload * 0.1 + p.charge * 0.12, -0.6 - s * 0.25 + p.charge * 0.1)
	_right.rotation = Vector3(-s * 1.1 + p.charge * 0.7 + reload * 0.3, -s * 0.3, 0)
	_left.position = Vector3(-0.34 + reload * 0.19 - pack, -0.4 + reload * 0.06 + place * 0.2, -0.46 - place * 0.25)
	_left.rotation = Vector3(place * 0.6, -reload * 0.4, 0)
	_ball.visible = p.ammo > 0 and _swing < 0.35 or reload > 0.0
	_ball.scale = Vector3.ONE * (0.5 + p.charge * 0.75) * (1.0 - clampf(reload, 0.0, 0.6))


func _build_hands(color: Color) -> void:
	_built_for = color
	for hand: Node3D in [_right, _left]:
		for c in hand.get_children():
			if c != _ball:
				c.queue_free()
		var side := 1.0 if hand == _right else -1.0
		var k := Kit.new()
		k.fine = true
		var arm := Transform3D(Basis.from_euler(Vector3(0.5, side * 0.25, 0)), Vector3.ZERO)
		k.box("t", arm.translated_local(Vector3(0, -0.03, 0.27)), Vector3(0.15, 0.15, 0.42), color, 0.06)
		k.box("t", arm.translated_local(Vector3(0, -0.02, 0.09)), Vector3(0.18, 0.18, 0.09), Color(0.96, 0.97, 1), 0.04)
		k.box("t", arm, Vector3(0.14, 0.12, 0.19), color.darkened(0.35), 0.055)
		k.box("t", arm.translated_local(Vector3(-side * 0.08, 0.05, -0.01)), Vector3(0.055, 0.1, 0.07), color.darkened(0.35), 0.025)
		var mi := MeshInstance3D.new()
		mi.mesh = k.to_mesh()
		mi.material_override = _hand_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hand.add_child(mi)


## Les mains ne traversent pas les murs et gardent la même taille quel que soit le champ de vision.
static func _hand_material() -> StandardMaterial3D:
	var m: StandardMaterial3D = Mats.toon().duplicate()
	m.use_z_clip_scale = true
	m.z_clip_scale = 0.15
	m.use_fov_override = true
	m.fov_override = 62.0
	m.rim = 0.2
	return m
