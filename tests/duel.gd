extends Node
## Tir et pouvoirs, sans affichage : godot --headless res://tests/duel.tscn
## Un tireur vise le corps d'une cible qui court de gauche à droite, avec l'imprécision
## d'une main humaine et sans anticiper. Avec l'aide, il doit toucher souvent ; sans, rarement.

const SHOTS := 60
const HAND := 0.02  ## imprécision de la main, en radians

var _failures := 0
var _game := Game.new()


func _ready() -> void:
	Engine.time_scale = 6.0
	Engine.physics_ticks_per_second = 360
	Engine.max_physics_steps_per_frame = 60
	seed(5)
	add_child(_game)
	_game.opts = {"map": 0, "mode": 0, "level": 1, "fill": 2, "duration": 1e6}
	_game._maps = [{"name": "Banc d'essai", "size": [200, 200], "terrain": {"bumps": 0, "horizon_height": 0}, "bonus": [{"kind": "cocoa", "pos": [60, 60]}]}]
	_game._begin(0)
	for p: Player in _game.players.values():
		if p.peer == 0:
			p.brain = Dummy.new(p, _game, 1)
	await get_tree().physics_frame
	for dist: float in [10.0, 20.0, 30.0]:
		var rates := []
		for level: int in [0, 2]:
			rates.append(await _shoot(dist, level))
		print("  à %d m : %d %% sans aide, %d %% avec" % [dist, rates[0] * 100, rates[1] * 100])
		_check(rates[1] >= [0.8, 0.6, 0.45][int(dist / 10) - 1], "toucher est facile à %d m" % dist)
	_check(await _shoot(20.0, 2, 0.3) < 0.1, "tirer à côté ne touche pas")
	for kind in Kinds.LIST.size():
		await _power(kind)
	print("ÉCHECS : %d" % _failures if _failures else "TOUT EST BON")
	_game.clear()
	get_tree().quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  ÉCHEC ") + what)
	_failures += int(not ok)


func _foe() -> Player:
	for p: Player in _game.players.values():
		if p != _game.me:
			return p
	return null


func _place(kind: int, dist: float) -> void:
	_game.me.spawn(Vector3(0, 0.1, 0), 0.0, kind)
	_foe().spawn(Vector3(0, 0.1, -dist), 0.0, Kinds.GUNNER)
	for p: Player in _game.players.values():
		p.safe_until = 0.0
		p.power_left = 0.0


func _wait(seconds: float) -> void:
	var until := _game.now + seconds
	while _game.now < until:
		await get_tree().physics_frame


func _shoot(dist: float, level: int, off := 0.0) -> float:
	Settings.aim_assist = level
	var hits := [0]
	var count := func(_d: float, _k: bool, _h: bool, _v: Player) -> void: hits[0] += 1
	_game.hit_landed.connect(count)
	_place(Kinds.GUNNER, dist)
	await _wait(0.6)
	for i in SHOTS:
		var me := _game.me
		var foe := _foe()
		foe.hp = 1000.0
		me.global_position = Vector3(foe.global_position.x * 0.7, 0.1, 0)
		await get_tree().physics_frame
		var to := foe.global_position + Vector3(0, 1.1, 0) - me.eye_pos()
		me.yaw = atan2(-to.x, -to.z) + randfn(0.0, HAND) + off
		me.pitch = atan2(to.y, Vector2(to.x, to.z).length()) + randfn(0.0, HAND * 0.6)
		_game.throw_ball(me, me.eye_pos(), me.aim(), 0.0)
		await _wait(0.33)
	await _wait(1.0)
	_game.hit_landed.disconnect(count)
	return hits[0] / float(SHOTS)


func _power(kind: int) -> void:
	_place(kind, 5.0)
	await _wait(0.5)
	var me := _game.me
	var foe := _foe()
	var from := me.global_position
	var ok := false
	_check(_game.powers.use(me), "%s : %s part" % [Kinds.LIST[kind].name, Kinds.LIST[kind].power])
	var slowest := foe.hp
	for i in 40:
		await _wait(0.05)
		slowest = minf(slowest, foe.hp)
		match kind:
			Kinds.ELF: ok = ok or me.global_position.distance_to(from) > 5.0
			Kinds.GUNNER: ok = ok or me.throw_delay() < Player.THROW_DELAY * 0.5
			Kinds.FAIRY: ok = ok or (foe.slow_until > _game.now and slowest < foe.max_hp)
			_: ok = ok or slowest < foe.max_hp - 10.0
	_check(ok, "%s : effet constaté" % Kinds.LIST[kind].power)


## Cible qui court de côté et change de sens comme un joueur.
class Dummy extends Bot:
	func think(dt: float) -> void:
		_strafe_left -= dt
		if _strafe_left <= 0.0:
			_strafe_left = randf_range(0.5, 1.4)
			_strafe = -_strafe
		if absf(me.global_position.x) > 25.0:
			_strafe = -signf(me.global_position.x)
		me.wish = Vector2(_strafe, 0)
