class_name Powers
extends Node3D
## Pouvoirs des classes. Même règle que la partie : sv_ demande à l'hôte, cl_ s'applique à tous.

const SLAM_REACH := 7.5
const SLAM_DAMAGE := 52.0
const BURST_TIME := 3.6
const FIELD_REACH := 5.0
const FIELD_TIME := 6.5
const FIELD_RANGE := 26.0
const TURRET_TIME := 16.0
const TURRET_HP := 95.0
const TURRET_REACH := 28.0
const TURRET_PAUSE := 0.55
const TURRET_DAMAGE := 15.0

var game: Game
var turrets := {}  ## id -> {node, head, pid, hp, until, wait}
var fields: Array[Dictionary] = []  ## {node, pid, pos, until}

var _next := 1
var _clock := 0.0


func clear() -> void:
	for t: Dictionary in turrets.values():
		t.node.free()
	turrets.clear()
	for f in fields:
		f.node.free()
	fields.clear()


## Appelé par le joueur ou le bot. Vrai si le pouvoir est parti (sinon il n'est pas dépensé).
func use(p: Player) -> bool:
	var at := p.global_position
	match p.kind:
		Kinds.ELF:
			var dir := Basis(Vector3.UP, p.yaw) * Vector3(p.wish.x, 0, -p.wish.y)
			if dir.length() < 0.1:
				dir = Vector3(p.aim().x, 0, p.aim().z)
			p.dash(dir.normalized() * 27.0 + Vector3(0, 1.5, 0), 0.2)
		Kinds.BUILDER:
			var spot := _ground(at - Basis(Vector3.UP, p.yaw).z * 1.7 + Vector3(0, 1.2, 0))
			if spot == Vector3.INF or absf(spot.y - at.y) > 1.6:
				return false
			at = spot
		Kinds.FAIRY:
			var eye := p.eye_pos()
			var found := Aim.target(p, game, 2)  # sous l'ennemi visé, sinon là où l'on regarde
			if found and eye.distance_to(found.player.global_position) < FIELD_RANGE:
				at = _ground(found.player.global_position + Vector3(0, 0.5, 0))
			else:
				var hit := game.ray(eye, eye + p.aim() * FIELD_RANGE)
				at = _ground((hit.position + hit.normal * 0.4 if hit else eye + p.aim() * FIELD_RANGE) + Vector3(0, 0.2, 0))
			if at == Vector3.INF:
				return false
	if game.is_host():
		cl_power.rpc(p.pid, at, p.yaw)
	else:
		sv_power.rpc_id(1, at, p.yaw)
	return true


func _ground(from: Vector3) -> Vector3:
	var hit := game.ray(from, from - Vector3(0, 30, 0))
	return hit.position if hit else Vector3.INF


@rpc("any_peer", "call_remote", "reliable")
func sv_power(at: Vector3, yaw: float) -> void:
	var p := game.sender()
	if p == null or not p.alive or game.over or not at.is_finite() or not is_finite(yaw):
		return
	if game.now - float(p.get_meta("last_power", -99.0)) < float(p.stat("cooldown", 10.0)) * 0.8 or at.distance_to(p.global_position) > FIELD_RANGE + 32.0:
		return
	p.set_meta("last_power", game.now)
	cl_power.rpc(p.pid, at, yaw)


@rpc("authority", "call_local", "reliable")
func cl_power(pid: int, at: Vector3, yaw: float) -> void:
	var p: Player = game.players.get(pid)
	if p == null or not game.active:
		return
	match p.kind:
		Kinds.ELF:
			game.fx.burst(at + Vector3(0, 0.6, 0), Vector3.UP, 2.0)
			game.sound("dash", p)
		Kinds.YETI:
			_slam(p, at)
		Kinds.GUNNER:
			p.burst_until = game.now + BURST_TIME
			game.sound("power", p)
		Kinds.BUILDER:
			_turret(p, at, yaw)
		Kinds.FAIRY:
			_field(p, at)


func _slam(p: Player, at: Vector3) -> void:
	game.fx.ring(at, SLAM_REACH, Color("bfe6ff"))
	for i in 7:
		var a := TAU * i / 7.0
		game.fx.burst(at + Vector3(cos(a), 0.1, sin(a)) * 2.6, Vector3.UP, 2.2)
	Sfx.play_at("boom", at, 1.0)
	if game.me:
		game.shake.emit(clampf(1.4 - game.me.global_position.distance_to(at) / 16.0, 0.0, 1.0))
	for o: Player in game.players.values():
		var gap := o.global_position - at
		if o == p or not o.alive or game.allies(p, o) or gap.length() > SLAM_REACH or absf(gap.y) > 3.5:
			continue
		var k := 1.0 - gap.length() / SLAM_REACH * 0.6
		if o.simulated():  # chacun pousse ses propres joueurs : aucun retard ressenti
			gap.y = 0.0
			o.velocity += gap.normalized() * 11.0 * k + Vector3(0, 7.5, 0)
		o.slow_until = maxf(o.slow_until, game.now + 1.6)
		if game.is_host():
			game.damage(o, p, SLAM_DAMAGE * k, false, at)


func _field(p: Player, at: Vector3) -> void:
	var node := game.fx.frost(FIELD_REACH, Color("ff9a8a") if game.me and p != game.me and not game.allies(p, game.me) else Color("8ad8ff"))
	add_child(node)
	node.global_position = at
	fields.append({"node": node, "pid": p.pid, "pos": at, "until": game.now + FIELD_TIME})
	Sfx.play_at("frost", at, 1.0)


func _turret(p: Player, at: Vector3, yaw: float) -> void:
	for id: int in turrets.keys():  # une sentinelle par joueur
		if turrets[id].pid == p.pid:
			_remove(id)
	var body := StaticBody3D.new()
	body.collision_layer = GameMap.WORLD_LAYER
	body.collision_mask = 0
	var id := _next
	_next += 1
	body.set_meta("turret", id)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.5
	shape.height = 1.9
	cs.shape = shape
	cs.position.y = 0.95
	body.add_child(cs)
	var k := Kit.new()
	Props.snowman(k, "toon", Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 0.85, p.color)
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	mi.material_override = Mats.toon()
	body.add_child(mi)
	add_child(body)
	body.global_position = at
	body.rotation.y = yaw
	mi.scale = Vector3(1.3, 0.1, 1.3)
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	turrets[id] = {"node": body, "pid": p.pid, "hp": TURRET_HP, "until": game.now + TURRET_TIME, "wait": 0.7}
	game.fx.burst(at + Vector3(0, 0.5, 0), Vector3.UP, 1.8)
	Sfx.play_at("wall", at)


func hurt_turret(id: int, amount: float, by: Player) -> void:
	var t: Dictionary = turrets.get(id, {})
	if t.is_empty() or not game.players.has(t.pid):
		return
	if by.pid == t.pid or game.allies(by, game.players[t.pid]):
		return
	t.hp -= amount
	if t.hp <= 0.0:
		cl_turret_gone.rpc(id)


@rpc("authority", "call_local", "reliable")
func cl_turret_gone(id: int) -> void:
	_remove(id)


func _remove(id: int) -> void:
	if turrets.has(id):
		var node: Node3D = turrets[id].node
		game.fx.burst(node.global_position + Vector3(0, 0.9, 0), Vector3.UP, 2.2)
		Sfx.play_at("splat", node.global_position)
		node.queue_free()
		turrets.erase(id)


@rpc("authority", "call_local", "reliable")
func cl_turret_shot(id: int, dir: Vector3, target: int) -> void:
	if not turrets.has(id):
		return
	var t: Dictionary = turrets[id]
	var node: Node3D = t.node
	node.rotation.y = atan2(-dir.x, -dir.z)
	game.spawn_ball(t.pid, node.global_position + Vector3(0, 1.55, 0) + dir * 0.6, dir, 0.0, target, TURRET_DAMAGE)
	Sfx.play_at("throw", node.global_position, 0.7)


func _physics_process(dt: float) -> void:
	if not game.active:
		return
	for i in range(fields.size() - 1, -1, -1):
		if game.now > fields[i].until:
			fields[i].node.queue_free()
			fields.remove_at(i)
	_clock += dt
	var beat := _clock >= 0.25
	if beat:
		_clock = 0.0
	for f in fields:
		var owner_: Player = game.players.get(f.pid)
		if owner_ == null:
			continue
		for p: Player in game.players.values():
			var gap: Vector3 = p.global_position - f.pos
			if not p.alive or Vector2(gap.x, gap.z).length() > FIELD_REACH or absf(gap.y) > 2.6:
				continue
			if p == owner_ or game.allies(p, owner_):
				if beat and game.is_host():
					p.hp = maxf(p.hp, minf(p.hp + 4.0, p.max_hp))
			else:
				p.slow_until = maxf(p.slow_until, game.now + 0.3)
				if beat and game.is_host():
					game.damage(p, owner_, 3.0, false, Vector3.ZERO)
	if not game.is_host() or game.over:
		return
	for id: int in turrets.keys():
		var t: Dictionary = turrets[id]
		var owner_: Player = game.players.get(t.pid)
		if game.now > t.until or owner_ == null:
			cl_turret_gone.rpc(id)
			continue
		t.wait -= dt
		if t.wait <= 0.0:
			t.wait = TURRET_PAUSE
			_turret_fire(id, t, owner_)


func _turret_fire(id: int, t: Dictionary, owner_: Player) -> void:
	var from: Vector3 = t.node.global_position + Vector3(0, 1.55, 0)
	var best: Player = null
	var best_d := TURRET_REACH
	for p: Player in game.players.values():
		if p == owner_ or not p.alive or game.allies(p, owner_) or p.safe_until > game.now:
			continue
		var chest := p.global_position + Vector3(0, p.height_now() * 0.6, 0)
		var d := from.distance_to(chest)
		if d < best_d and game.ray(from + (chest - from).normalized() * 0.7, chest).is_empty():
			best = p
			best_d = d
	if best:
		var spot := best.global_position + Vector3(0, best.height_now() * 0.6, 0) + best.motion * (best_d / Game.BALL_SPEED)
		cl_turret_shot.rpc(id, Aim.lob(from, spot, 0.0).rotated(Vector3.UP, randfn(0.0, 0.02)), best.pid)
