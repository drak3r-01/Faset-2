class_name Bot
## Cerveau d'un bot : choisit une cible, un trajet et vise, avec des défauts humains.

const NAMES: Array[String] = ["Flocon", "Moufle", "Glaçon", "Yéti", "Pingouin", "Rudolphe", "Lutin", "Marmotte",
	"Blizzard", "Bouboule", "Chamois", "Igloo", "Cannelle", "Husky", "Verglas", "Bonnet"]

## Par niveau : erreur de visée (rad), temps de réaction (s), vitesse de rotation (rad/s), cadence,
## vivacité des esquives, envie de se servir du pouvoir (par image).
const LEVELS: Array[Dictionary] = [
	{"error": 0.1, "react": 0.85, "turn": 3.2, "delay": 0.85, "lead": 0.5, "dodge": 0.55, "power": 0.006},
	{"error": 0.058, "react": 0.48, "turn": 5.5, "delay": 0.5, "lead": 0.8, "dodge": 0.75, "power": 0.015},
	{"error": 0.022, "react": 0.24, "turn": 10.0, "delay": 0.3, "lead": 1.0, "dodge": 1.0, "power": 0.05},
]

var me: Player
var game: Game
var skill: Dictionary

var _target: Player
var _seen_for := 0.0
var _lost_for := 0.0
var _path := PackedVector3Array()
var _at := 0
var _repath := 0.0
var _look := 0.0
var _strafe := 1.0
var _strafe_left := 0.0
var _error := Vector2.ZERO
var _fire_left := 0.0
var _heavy_hold := 0.0
var _stuck := 0.0
var _anchor := Vector3.ZERO
var _jump_left := 0.0


func _init(player: Player, game_: Game, level: int) -> void:
	me = player
	game = game_
	skill = LEVELS[clampi(level, 0, LEVELS.size() - 1)]


func reset() -> void:
	_target = null
	_path.clear()
	_repath = 0.0
	_stuck = 0.0
	_look = randf() * 0.2  # étale les décisions des bots sur plusieurs images


func think(dt: float) -> void:
	me.want_throw = false
	me.want_wall = false
	me.want_jump = false
	me.want_low = false
	me.want_power = false
	_look -= dt
	if _look <= 0.0:
		_look = 0.18
		_choose_target()
	if _target and (not is_instance_valid(_target) or not _target.alive):
		_target = null
	var visible_ := _target != null and _lost_for <= 0.0
	if _target:
		if visible_:
			_seen_for += dt
		else:
			_lost_for += dt
			if _lost_for > 3.0:
				_target = null
	_navigate(dt, visible_)
	if visible_ and _target:
		_fight(dt)
	else:
		me.want_heavy = false
		_heavy_hold = 0.0
		me.want_reload = me.ammo < me.max_ammo() - 3
		if me.wish != Vector2.ZERO:
			var ahead := _path[_at] - me.global_position if _at < _path.size() else -me.basis.z
			_turn(atan2(-ahead.x, -ahead.z), 0.0, dt, 0.6)
	_unstick(dt)


func _choose_target() -> void:
	var best: Player = null
	var best_score := INF
	var eye := me.eye_pos()
	for p: Player in game.players.values():
		if p == me or not p.alive or game.allies(me, p) or p.safe_until > game.now:
			continue
		var to := p.global_position - me.global_position
		var dist := to.length()
		if dist > 75.0 * (1.0 - game.map.weather.storm * 0.45):
			continue
		var facing := me.aim().dot(to / maxf(dist, 0.1))
		if facing < 0.1 and dist > 7.0 and game.now - me.last_hurt > 1.5:
			continue
		var score := dist * (0.65 if p == _target else 1.0)
		if score < best_score and game.ray(eye, p.eye_pos() - Vector3(0, 0.25, 0)).is_empty():
			best = p
			best_score = score
	if best:
		if best != _target:
			_seen_for = 0.0
			_new_error()
		_target = best
		_lost_for = 0.0
	elif _target and _lost_for <= 0.0:
		_lost_for = 0.01


func _navigate(dt: float, fighting: bool) -> void:
	_repath -= dt
	if _repath <= 0.0 or (_at >= _path.size() and not fighting):
		_repath = randf_range(1.2, 2.2) if fighting else randf_range(3.0, 6.0)
		_plan()
	var forward := Vector3.ZERO
	while _at < _path.size():
		forward = _path[_at] - me.global_position
		if Vector2(forward.x, forward.z).length() > 0.8:
			break
		_at += 1
		forward = Vector3.ZERO
	forward.y = 0.0
	var move := forward.normalized()
	if fighting:
		var to := _target.global_position - me.global_position
		to.y = 0.0
		var dist := to.length()
		to = to.normalized()
		_strafe_left -= dt
		if _strafe_left <= 0.0:
			_strafe_left = randf_range(0.5, 1.4)
			_strafe = -_strafe if randf() < 0.75 else _strafe
		var side := to.cross(Vector3.UP) * _strafe
		if dist > 24.0:
			move = move * 0.8 + side * 0.6
		elif dist < 6.0:
			move = side - to * 0.7
		else:
			move = side + move * 0.35
		if not _safe(move):
			_strafe = -_strafe
			_strafe_left = 0.8
			move = forward.normalized()
		_jump_left -= dt
		if _jump_left <= 0.0:
			_jump_left = randf_range(1.2, 4.0)
			me.want_jump = randf() < 0.6
		me.want_low = me.sliding or (_strafe_left < 0.25 and randf() < 0.02)
	else:
		me.want_low = me.sliding or (forward.length() > 9.0 and randf() < 0.004)
	var here := Basis(Vector3.UP, -me.yaw) * move.normalized() * (float(skill.dodge) if fighting else 1.0)
	me.wish = Vector2(here.x, -here.z)


## Évite de se jeter à l'eau ou hors de la zone en esquivant.
func _safe(move: Vector3) -> bool:
	var p := me.global_position + move.normalized() * 1.8
	if game.map.outside(p) > -1.0:
		return false
	var hit := game.ray(p + Vector3(0, 0.8, 0), p - Vector3(0, 3.0, 0))
	return not hit.is_empty() and not game.map.in_water(hit.position)


func _plan() -> void:
	var goal := _prize()
	if goal != Vector3.INF:
		pass
	elif _target:
		goal = _target.global_position
	elif randf() < 0.6:  # aller là où il y a de l'action
		var best := INF
		for p: Player in game.players.values():
			if p != me and p.alive and not game.allies(me, p):
				var d := p.global_position.distance_to(me.global_position) * randf_range(0.6, 1.4)
				if d < best:
					best = d
					goal = p.global_position
	var points := game.map.walk_points
	if goal == Vector3.INF:
		if points.is_empty():
			return
		goal = points[randi() % points.size()]
	_path = NavigationServer3D.map_get_path(game.map.nav, me.global_position, goal, true)
	_at = 1 if _path.size() > 1 else 0


## Ce qui vaut le détour : se soigner, tenir la zone, attraper un cadeau proche.
func _prize() -> Vector3:
	var stakes := game.stakes
	if game.mode == Game.Mode.ZONE and not stakes.zones.is_empty() and me.pid % 4 != 0:
		var spot := stakes.zones[stakes.zone]
		var a := me.pid * 2.4 + game.now * 0.2  # chacun son coin de la zone, sans rester planté
		if me.global_position.distance_to(spot) > Stakes.ZONE_RADIUS * 0.8 or _target == null:
			return spot + Vector3(cos(a), 0, sin(a)) * Stakes.ZONE_RADIUS * 0.6
	var best := Vector3.INF
	var near := 26.0
	for i in stakes.items:
		if i.ready and (i.kind == "gift" or me.hp < me.max_hp * 0.55):
			var d := me.global_position.distance_to(i.pos)
			if d < near:
				near = d
				best = i.pos
	return best


func _use_power(dist: float) -> void:
	if me.power_left > 0.0 or randf() > float(skill.power):
		return
	match me.kind:
		Kinds.ELF: me.want_power = dist > 12.0 or me.hp < 50.0
		Kinds.YETI: me.want_power = dist < Powers.SLAM_REACH * 0.7
		Kinds.GUNNER: me.want_power = dist < 30.0
		Kinds.BUILDER: me.want_power = dist < Powers.TURRET_REACH
		Kinds.FAIRY: me.want_power = dist < 22.0


func _fight(dt: float) -> void:
	var speed := Game.HEAVY_SPEED if _heavy_hold > 0.0 else Game.BALL_SPEED
	var from := me.eye_pos()
	var chest := _target.global_position + Vector3(0, _target.height_now() * 0.62, 0)
	var time := from.distance_to(chest) / speed
	var lead := _target.motion * time * float(skill.lead)
	lead.y *= 0.3
	var to := chest + lead - from
	to.y += 0.5 * Game.BALL_GRAVITY * time * time
	var want_yaw := atan2(-to.x, -to.z) + _error.x
	var want_pitch := atan2(to.y, Vector2(to.x, to.z).length()) + _error.y
	_turn(want_yaw, want_pitch, dt, 1.0)

	_use_power(from.distance_to(chest))
	_fire_left -= dt
	var aligned := absf(angle_difference(me.yaw, want_yaw)) < 0.06 and absf(me.pitch - want_pitch) < 0.08
	if _heavy_hold > 0.0:
		_heavy_hold -= dt
		me.want_heavy = _heavy_hold > 0.0 or not aligned
		if not me.want_heavy:
			_fire_left = float(skill.delay) + 0.3
	elif _seen_for > float(skill.react) and aligned and _fire_left <= 0.0:
		_new_error()
		if me.ammo >= Player.HEAVY_COST and randf() < 0.16:
			_heavy_hold = float(me.stat("heavy", Player.HEAVY_TIME)) + 0.05
			me.want_heavy = true
		else:
			me.want_throw = true
			_fire_left = float(skill.delay) * randf_range(0.7, 1.4) * (0.35 if game.now < me.burst_until else 1.0)
	if me.hp < 55.0 and me.wall_left <= 0.0 and to.length() > 8.0 and randf() < 0.03:
		me.want_wall = true


func _new_error() -> void:
	# viser une cible rapide est plus difficile
	var spread := float(skill.error) * (1.0 + (_target.motion.length() * 0.05 if _target else 0.0))
	_error = Vector2(randfn(0.0, spread), randfn(0.0, spread * 0.6))


func _turn(to_yaw: float, to_pitch: float, dt: float, rate: float) -> void:
	var step := float(skill.turn) * rate * dt
	var gap := angle_difference(me.yaw, to_yaw)
	me.yaw = wrapf(me.yaw + clampf(gap * minf(12.0 * dt, 1.0), -step, step), -PI, PI)
	me.pitch = clampf(move_toward(me.pitch, to_pitch, step * 0.7), -1.4, 1.4)


func _unstick(dt: float) -> void:
	_stuck += dt
	if me.global_position.distance_to(_anchor) > 1.0:
		_anchor = me.global_position
		_stuck = 0.0
	elif _stuck > 0.9 and me.wish != Vector2.ZERO:
		me.want_jump = true
		if _stuck > 1.8:
			_stuck = 0.0
			_target = null
			var points := game.map.walk_points
			if not points.is_empty():
				_path = NavigationServer3D.map_get_path(game.map.nav, me.global_position, points[randi() % points.size()], true)
				_at = 1 if _path.size() > 1 else 0
				_repath = 4.0
	if me.swimming:
		me.want_jump = true
