class_name Player
extends CharacterBody3D
## Un joueur : humain sur cette machine, bot (sur l'hôte) ou joueur distant.
## Les deux premiers remplissent les mêmes intentions (`wish`, `want_*`), puis
## `_move` et `_act` s'appliquent à l'identique.

const HEIGHT := 1.8
const LOW_HEIGHT := 1.15
const RADIUS := 0.38

const RUN := 8.6
const CRAWL := 4.2
const SWIM := 3.6
const ACCEL := 11.0
const AIR_ACCEL := 2.6
const FRICTION := 9.0
const ICE_FRICTION := 0.9
const GRAVITY := 23.0
const JUMP := 8.4
const SLIDE_SPEED := 13.2
const SLIDE_FRICTION := 0.85
const SLIDE_PAUSE := 0.9
const MAX_SPEED := 19.0

const AMMO := 8
const THROW_DELAY := 0.27
const HEAVY_COST := 3
const HEAVY_TIME := 0.75
const RELOAD_TIME := 1.05
const WALL_PAUSE := 7.0
const NET_DELAY := 0.1  ## retard d'affichage des joueurs distants (lisse le réseau)

var game: Game
var pid := 0
var peer := 0  ## identifiant réseau, 0 pour un bot
var nick := ""
var team := -1
var color := Color.WHITE
var kind := 0  ## classe, voir Kinds
var next_kind := 0  ## classe choisie pour la prochaine apparition
var max_hp := 100.0
var kills := 0
var streak := 0
var deaths := 0
var hp := 100.0
var alive := false
var local := false  ## joueur humain de cette machine
var brain: Bot

var yaw := 0.0
var pitch := 0.0
var wish := Vector2.ZERO  ## x = droite, y = avant, dans le repère du joueur
var want_jump := false
var want_low := false
var want_throw := false
var want_heavy := false
var want_reload := false
var want_wall := false
var want_power := false

var ammo := AMMO
var reload_left := 0.0
var charge := 0.0
var wall_left := 0.0
var power_left := 0.0
var burst_until := 0.0  ## rafale de l'artilleur
var slow_until := 0.0
var bonus := ""  ## cadeau en cours, voir Stakes
var bonus_until := 0.0
var low := false
var sliding := false
var on_ice := false
var swimming := false
var motion := Vector3.ZERO  ## vitesse réelle, y compris pour un joueur distant
var safe_until := 0.0
var respawn_in := 0.0
var last_hurt := -100.0
var cold := 0.0
var eye := HEIGHT - 0.16

var model := PlayerModel.new()
var label := Label3D.new()

var _prev := Vector3.ZERO
var _throw_left := 0.0
var _slide_left := 0.0
var _spray := Fx.spray()
var _air_time := 0.0
var _jumps := 0
var _jump_held := false
var _dash_left := 0.0
var _dash := Vector3.ZERO
var _jump_buffer := 0.0
var _net_floor := true
var _step := 0.0
var _track: Array[Array] = []
var _capsule := CapsuleShape3D.new()
var _collider := CollisionShape3D.new()


func _ready() -> void:
	collision_layer = 2
	collision_mask = GameMap.WORLD_LAYER
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.45
	floor_constant_speed = true
	_capsule.radius = RADIUS
	_capsule.height = HEIGHT
	_collider.shape = _capsule
	_collider.position.y = HEIGHT * 0.5
	add_child(_collider)
	model.top_level = true
	add_child(model)
	label.text = nick
	label.position.y = 2.25
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 26
	label.outline_size = 8
	label.modulate = color.lightened(0.5)
	label.visibility_range_end = 60.0
	model.add_child(label)
	add_child(_spray)
	model.visible = false


func simulated() -> bool:
	return local or brain != null


func spawn(pos: Vector3, facing: float, kind_ := 0) -> void:
	set_kind(kind_)
	global_position = pos
	_prev = pos
	velocity = Vector3.ZERO
	motion = Vector3.ZERO
	yaw = facing
	pitch = 0.0
	hp = max_hp
	ammo = max_ammo()
	power_left = minf(power_left, 3.0)
	burst_until = 0.0
	slow_until = 0.0
	bonus = ""
	_dash_left = 0.0
	streak = 0
	reload_left = 0.0
	charge = 0.0
	cold = 0.0
	alive = true
	low = false
	sliding = false
	_track.clear()
	_set_low(false)
	safe_until = game.now + 1.5
	model.visible = not local
	if brain:
		brain.reset()


func die() -> void:
	alive = false
	hp = 0.0
	model.visible = false
	respawn_in = Game.RESPAWN
	charge = 0.0


func set_kind(value: int) -> void:
	kind = clampi(value, 0, Kinds.LIST.size() - 1)
	max_hp = stat("hp", 100.0)
	model.setup(color, pid, kind)


func stat(key: String, fallback: Variant) -> Variant:
	return Kinds.stat(kind, key, fallback)


func max_ammo() -> int:
	return stat("ammo", AMMO)


func has_bonus(id: String) -> bool:
	return bonus == id and game.now < bonus_until


func throw_delay() -> float:
	return THROW_DELAY * (0.42 if game.now < burst_until else 1.0)


func pace() -> float:
	return float(stat("speed", 1.0)) * (0.55 if game.now < slow_until else 1.0) * (1.28 if has_bonus("turbo") else 1.0)


## Élan imposé par un pouvoir : `time` secondes sans pesanteur.
func dash(push: Vector3, time: float) -> void:
	_dash = push
	_dash_left = time
	sliding = false


## Largeur du corps par rapport à un joueur normal.
func bulk() -> float:
	return stat("size", 1.0)


func height_now() -> float:
	return LOW_HEIGHT if low else HEIGHT


func eye_pos() -> Vector3:
	return global_position + Vector3(0, height_now() - 0.16, 0)


func aim() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func _physics_process(dt: float) -> void:
	_prev = global_position
	if not alive:
		return
	if simulated():
		if game.playing():
			if local:
				_read_input()
			else:
				brain.think(dt)
		else:
			_idle()
		_move(dt)
		_act(dt)
	else:
		_follow_track()
	motion = (global_position - _prev) / dt
	_footsteps(dt)


func _process(dt: float) -> void:
	if not alive:
		return
	model.global_position = smooth_pos()
	_spray.emitting = alive and sliding and is_on_floor()
	_spray.rotation.y = yaw
	if model.visible:
		model.rotation.y = yaw
		model.glow(game.now < burst_until or bonus != "" and game.now < bonus_until, game.now < slow_until)
		model.animate(dt, Vector2(motion.x, motion.z).length(), pitch, grounded(), low, charge)
		label.visible = team >= 0 and game.me != null and team == game.me.team
	eye = lerpf(eye, height_now() - 0.16, 1.0 - exp(-dt * 16.0))


## Position lissée entre deux pas de physique : fluide à 144 images par seconde.
func smooth_pos() -> Vector3:
	return _prev.lerp(global_position, Engine.get_physics_interpolation_fraction())


func grounded() -> bool:
	return is_on_floor() if simulated() else _net_floor


# -------------------------------------------------------------- intentions

func _idle() -> void:
	wish = Vector2.ZERO
	want_jump = false
	want_low = false
	want_throw = false
	want_heavy = false
	want_wall = false
	want_reload = false
	want_power = false


func _read_input() -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not game.scripted_input:
		_idle()
		return
	wish = Input.get_vector("left", "right", "back", "forward")
	want_jump = Input.is_action_pressed("jump")
	want_low = Input.is_action_pressed("slide")
	want_throw = Input.is_action_pressed("throw")
	want_heavy = Input.is_action_pressed("heavy")
	want_reload = Input.is_action_pressed("reload")
	want_wall = Input.is_action_pressed("wall")
	want_power = Input.is_action_pressed("power")


func look(relative: Vector2) -> void:
	yaw = wrapf(yaw - relative.x, -PI, PI)
	pitch = clampf(pitch - relative.y, -1.5, 1.5)


# ------------------------------------------------------------- déplacement

func _move(dt: float) -> void:
	var map := game.map
	var floor_ := is_on_floor()
	swimming = map.in_water(global_position)
	if floor_ and Engine.get_physics_frames() % 6 == pid % 6:
		_check_ice()
	_slide_left = maxf(_slide_left - dt, 0.0)
	_air_time = 0.0 if floor_ else _air_time + dt
	_jump_buffer = 0.12 if want_jump else maxf(_jump_buffer - dt, 0.0)

	var dir := (Basis(Vector3.UP, yaw) * Vector3(wish.x, 0, -wish.y)).limit_length()
	var flat := Vector3(velocity.x, 0, velocity.z)
	var run := RUN * pace()
	if _dash_left > 0.0:
		_dash_left -= dt
		velocity = _dash
		move_and_slide()
		if _dash_left <= 0.0:
			velocity = _dash.limit_length(MAX_SPEED * 0.75)
		return

	if want_low and not low:
		_set_low(true)
	elif not want_low and low and _can_stand():
		_set_low(false)
	if low and floor_ and not sliding and _slide_left <= 0.0 and flat.length() > 5.5:
		sliding = true
		_slide_left = SLIDE_PAUSE
		flat = flat.normalized() * maxf(flat.length(), SLIDE_SPEED)
		game.sound("slide", self, 0.7)
	if sliding and (not low or flat.length() < CRAWL):
		sliding = false

	if swimming:
		flat = flat.move_toward(dir * SWIM, 26.0 * dt)
		var surface := map.terrain.water_level - 1.15
		velocity.y = move_toward(velocity.y, clampf((surface - global_position.y) * 5.0, -2.0, 4.0), 40.0 * dt)
		if want_jump and global_position.y > surface - 0.3:
			velocity.y = JUMP * 0.85
	elif floor_ and _jump_buffer <= 0.0:
		if sliding:
			flat = _accelerate(flat, dir, run * 0.5, 3.0, dt)
			flat *= exp(-SLIDE_FRICTION * dt)
			var downhill := get_floor_normal()
			flat += Vector3(downhill.x, 0, downhill.z) * GRAVITY * 0.75 * dt
		else:
			var grip := ICE_FRICTION if on_ice else FRICTION
			flat *= maxf(1.0 - grip * dt, 0.0)
			flat = _accelerate(flat, dir, CRAWL if low else run, ACCEL * (0.22 if on_ice else 1.0), dt)
	else:
		flat = _accelerate(flat, dir, run, AIR_ACCEL, dt)

	# au-delà de la limite de jeu : la neige profonde ralentit puis repousse
	var beyond := map.outside(global_position)
	if beyond > 0.0:
		flat *= exp(-beyond * 0.25 * dt)
		var home := -Vector3(global_position.x, 0, global_position.z).normalized()
		flat += home * maxf(beyond - 8.0, 0.0) * 6.0 * dt

	flat = flat.limit_length(MAX_SPEED)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if not swimming:
		if _jump_buffer > 0.0 and _air_time < 0.1 and velocity.y < 4.0:
			velocity.y = JUMP
			_jump_buffer = 0.0
			_air_time = 1.0
			sliding = false
			_jumps = 1
			game.sound("jump", self, 0.5)
		elif want_jump and not _jump_held and not floor_ and _air_time > 0.12 and _jumps < int(stat("jumps", 1)):
			velocity.y = JUMP * 0.95
			_jumps += 1
			_jump_buffer = 0.0
			game.fx.burst(global_position, Vector3.DOWN, 0.8)
			game.sound("jump", self, 0.6)
		elif not floor_:
			velocity.y = maxf(velocity.y - GRAVITY * float(Biome.current.gravity) * dt, -45.0)
	_jump_held = want_jump
	if floor_ and velocity.y <= 0.0:
		_jumps = 0
	move_and_slide()
	if global_position.y < -80.0:  # filet de sécurité : jamais sous le décor
		global_position.y = map.terrain.height(global_position.x, global_position.z) + 1.0
		velocity = Vector3.ZERO


## Accélération à la Quake : garde l'élan en l'air et permet d'enchaîner les glissades.
func _accelerate(v: Vector3, dir: Vector3, top: float, rate: float, dt: float) -> Vector3:
	var add_ := top * dir.length() - v.dot(dir.normalized())
	return v + dir.normalized() * clampf(rate * top * dt, 0.0, maxf(add_, 0.0))


func _set_low(value: bool) -> void:
	low = value
	_capsule.height = height_now()
	_collider.position.y = height_now() * 0.5


func _can_stand() -> bool:
	return game.ray(global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, HEIGHT + 0.05, 0)).is_empty()


func _check_ice() -> void:
	var hit := game.ray(global_position + Vector3(0, 0.4, 0), global_position - Vector3(0, 0.6, 0))
	on_ice = not hit.is_empty() and hit.collider.is_in_group("ice")


func _footsteps(dt: float) -> void:
	var speed := Vector2(motion.x, motion.z).length()
	if speed < 2.0 or low or not grounded():
		return
	_step += speed * dt
	if _step > 2.9:
		_step = 0.0
		game.sound("step%d" % (randi() % 3), self, 0.35 if local else 0.8)


# ----------------------------------------------------------------- actions

func _act(dt: float) -> void:
	_throw_left = maxf(_throw_left - dt, 0.0)
	wall_left = maxf(wall_left - dt, 0.0)
	power_left = maxf(power_left - dt, 0.0)
	if want_power and power_left <= 0.0 and game.powers.use(self):
		power_left = stat("cooldown", 10.0)
	if want_wall and wall_left <= 0.0:
		wall_left = stat("wall", WALL_PAUSE)
		game.build_wall(self)
	if game.now < burst_until:
		reload_left = 0.0
		ammo = maxi(ammo, 1)
	if reload_left > 0.0:
		reload_left -= dt
		if reload_left <= 0.0:
			ammo = max_ammo()
		return
	if want_heavy and ammo >= 1 and _throw_left <= 0.0:
		charge = minf(charge + dt / float(stat("heavy", HEAVY_TIME)), 1.0)
	elif charge > 0.0:
		_throw(charge)
		charge = 0.0
	elif want_throw and ammo > 0 and _throw_left <= 0.0:
		_throw(0.0)
	if ammo <= 0 or (want_reload and ammo < max_ammo() and charge <= 0.0):
		reload_left = RELOAD_TIME
		game.sound("reload", self, 0.8)


func _throw(power: float) -> void:
	_throw_left = throw_delay() + power * 0.2
	if game.now >= burst_until:
		ammo = maxi(ammo - (HEAVY_COST if power > 0.5 else 1), 0)
	game.throw_ball(self, eye_pos(), aim(), power)


# ------------------------------------------------------------------ réseau

func flags() -> int:
	return int(low) | int(is_on_floor()) << 1 | int(charge > 0.1) << 2


func push_state(pos: Vector3, yaw_: float, pitch_: float, flags_: int) -> void:
	_track.append([Time.get_ticks_msec() / 1000.0, pos, yaw_, pitch_, flags_])
	if _track.size() > 12:
		_track.pop_front()


func _follow_track() -> void:
	if _track.is_empty():
		return
	var t := Time.get_ticks_msec() / 1000.0 - NET_DELAY
	while _track.size() >= 2 and _track[1][0] <= t:
		_track.pop_front()
	var a := _track[0]
	var pos: Vector3 = a[1]
	yaw = a[2]
	pitch = a[3]
	if _track.size() >= 2 and t > a[0]:
		var b := _track[1]
		var k := clampf((t - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0)
		pos = pos.lerp(b[1], k)
		yaw = lerp_angle(yaw, b[2], k)
		pitch = lerpf(pitch, b[3], k)
	if pos.distance_to(global_position) > 6.0:
		_prev = pos
	global_position = pos
	var f: int = a[4]
	if (f & 1) != int(low):
		_set_low(f & 1)
	_net_floor = f & 2
	charge = 1.0 if f & 4 else 0.0
