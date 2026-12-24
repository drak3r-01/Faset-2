class_name Game
extends Node3D
## La partie. L'hôte fait autorité : dégâts, score, bots, temps, murs.
## Chaque joueur calcule ses propres déplacements, donc aucun retard ressenti.
## En solo, le même code tourne avec un hôte sans invités.
##
## Préfixes : sv_ = demandé à l'hôte par un client, cl_ = décidé par l'hôte pour tous.
## shortcut: la position envoyée par un client est crue sur parole ; à durcir si le
## jeu s'ouvre à des serveurs publics.

signal loaded
signal feed(killer: Player, victim: Player, head: bool)
signal hit_landed(damage: float, killed: bool, head: bool, victim: Player)
signal hurt(from: Vector3)
signal shake(strength: float)
signal announce(text: String, time: float)
signal notice(text: String)
signal finished

const VERSION := 2
const BALL_SPEED := 74.0
const HEAVY_SPEED := 54.0
const BALL_GRAVITY := 9.0
const BALL_DAMAGE := 34.0
const HEAD_DAMAGE := 55.0
const HEAVY_DAMAGE := 78.0
const SPLASH := 3.2
const RESPAWN := 2.6
const REGEN_AFTER := 4.5
const REGEN := 14.0
const DURATION := 300.0
const RESULTS := 12.0
const MAX_PLAYERS := 16
const WALL_HP := 130.0
const WALL_LIFE := 25.0
const WALL_SIZE := Vector3(2.7, 1.75, 0.6)
const COLD_DELAY := 3.0

enum Mode { SOLO, TEAMS, ZONE }
const MODES: Array[String] = ["Mêlée générale", "Équipes", "Zone à tenir"]

class Ball:
	var pid: int
	var pos: Vector3
	var prev: Vector3
	var vel: Vector3
	var power: float
	var radius: float
	var age := 0.0
	var target := 0  ## joueur que la boule suit légèrement
	var damage := 0.0  ## 0 = dégâts normaux
	var wide := 0.0  ## marge de contact en plus, voir Aim.FORGIVE
	var boom := false
	var offset: Vector3
	var node: Node3D

var map: GameMap
var mode := Mode.SOLO
var players := {}  ## pid -> Player
var me: Player
var now := 0.0  ## horloge de partie, la même pour tous
var over := false
var over_left := 0.0
var active := false
var scripted_input := false  ## tests : accepter les touches sans souris capturée

var opts := {}
var fx := Fx.new()
var powers := Powers.new()
var stakes := Stakes.new()

var _balls: Array[Ball] = []
var _idle_balls: Array[Node3D] = []
var _walls := {}  ## id -> {node, hp, until}
var _next_wall := 1
var _next_pid := 1
var _peer_pid := {}
var _query := PhysicsRayQueryParameters3D.new()
var _maps: Array[Dictionary] = []
var _wall_mesh: ArrayMesh
var _corpses: Node3D


func _ready() -> void:
	add_child(fx)
	powers.game = self
	powers.name = "Powers"  # noms fixes, requis par les RPC
	add_child(powers)
	stakes.game = self
	stakes.name = "Stakes"
	add_child(stakes)
	_query.collision_mask = GameMap.WORLD_LAYER
	multiplayer.peer_disconnected.connect(_on_peer_left)


func is_host() -> bool:
	return multiplayer.is_server()


func playing() -> bool:
	return active and not over


func allies(a: Player, b: Player) -> bool:
	return mode != Mode.SOLO and a.team == b.team


# --------------------------------------------------------- mise en place

## Hôte ou solo. opts : map (indice), mode, fill (joueurs bots compris), level,
## demo (aucun joueur humain, pour le fond du menu).
func start(options: Dictionary) -> void:
	opts = options.duplicate()
	_maps = MapFile.list()
	clear()
	_begin(int(opts.map))


func _begin(index: int) -> void:
	opts.map = wrapi(index, 0, _maps.size())
	mode = int(opts.mode) as Mode
	var humans: Array[Array] = []
	if players.is_empty():
		if not opts.get("demo", false):
			humans.append([1, Settings.player_name, Settings.kind])
	for p: Player in players.values():
		if p.peer != 0:
			humans.append([p.peer, p.nick, p.next_kind])
	var data := _maps[opts.map].duplicate()
	data.erase("image")  # chemin local : ne doit pas partir chez les autres joueurs
	_load(data)
	_next_pid = 1
	for h in humans:
		_add(_new_info(h[0], h[1], h[2]))
	_balance()
	_broadcast_load()
	for p: Player in players.values():
		_respawn(p)


func _broadcast_load() -> void:
	for id in multiplayer.get_peers():
		if _peer_pid.has(id):
			cl_load.rpc_id(id, _state(), _peer_pid[id])


func _state() -> Dictionary:
	var roster: Array[Dictionary] = []
	for p: Player in players.values():
		roster.append({"pid": p.pid, "peer": p.peer, "nick": p.nick, "team": p.team, "kind": p.kind, "kills": p.kills,
			"deaths": p.deaths, "alive": p.alive, "pos": p.global_position, "yaw": p.yaw, "hp": p.hp})
	var walls: Array[Array] = []
	for id: int in _walls:
		var w: Dictionary = _walls[id]
		walls.append([id, w.node.position, w.node.rotation.y])
	return {"map": map.data, "mode": mode, "now": now, "over": over, "roster": roster, "walls": walls, "stakes": stakes.state()}


@rpc("authority", "call_remote", "reliable")
func cl_load(state: Dictionary, my_pid: int) -> void:
	var problem := MapFile.check(state.get("map"))
	if problem != "":
		notice.emit("Map refusée : " + problem)
		return
	mode = int(state.mode) as Mode
	_load(state.map)
	now = state.now
	for info: Dictionary in state.roster:
		var p := _add(info, info.pid == my_pid)
		p.kills = info.kills
		p.deaths = info.deaths
		if info.alive:
			p.spawn(info.pos, info.yaw, info.kind)
			p.hp = info.hp
	for w: Array in state.walls:
		cl_wall(w[0], w[1], w[2])
	stakes.restore(state.stakes)
	over = state.over
	loaded.emit()


func _load(data: Dictionary) -> void:
	clear()
	map = GameMap.new()
	add_child(map)
	map.build(data, is_host())
	stakes.setup()
	_corpses = Node3D.new()
	add_child(_corpses)
	now = 0.0
	over = false
	active = true
	if is_host():
		loaded.emit()


func clear() -> void:
	active = false
	me = null
	for p: Player in players.values():
		p.free()
	players.clear()
	_peer_pid.clear()
	for b in _balls:
		_recycle(b)
	_balls.clear()
	for w: Dictionary in _walls.values():
		w.node.free()
	_walls.clear()
	powers.clear()
	stakes.clear()
	if map:
		map.free()
		_corpses.free()
		map = null
	fx.clear()


# ---------------------------------------------------------------- joueurs

func _new_info(peer: int, nick: String, kind: int) -> Dictionary:
	var info := {"pid": _next_pid, "peer": peer, "nick": nick, "team": -1, "kind": clampi(kind, 0, Kinds.LIST.size() - 1)}
	_next_pid += 1
	if mode != Mode.SOLO:
		var count := [0, 0]
		for p: Player in players.values():
			if peer == 0 or p.peer != 0:  # un humain compense les humains, un bot compense tout le monde
				count[p.team] += 1
		info.team = 0 if count[0] <= count[1] else 1
	return info


func _add(info: Dictionary, mine := false) -> Player:
	var p := Player.new()
	p.game = self
	p.pid = info.pid
	p.peer = info.peer
	p.nick = str(info.nick).left(16)
	p.team = info.team
	p.next_kind = info.kind
	p.color = PlayerModel.TEAM_COLORS[p.team] if p.team >= 0 else PlayerModel.SOLO_COLORS[(p.pid - 1) % PlayerModel.SOLO_COLORS.size()]
	p.local = mine or (is_host() and p.peer == 1)
	if is_host() and p.peer == 0:
		p.brain = Bot.new(p, self, int(opts.level))
	if p.peer != 0:
		_peer_pid[p.peer] = p.pid
	if p.local:
		me = p
	players[p.pid] = p
	add_child(p)
	return p


## Garde le nombre de joueurs voulu : un humain qui arrive prend la place d'un bot.
func _balance() -> void:
	var bots: Array[Player] = []
	for p: Player in players.values():
		if p.peer == 0:
			bots.append(p)
	while players.size() > int(opts.fill) and not bots.is_empty():
		var victim := bots[-1]
		if mode != Mode.SOLO:
			var heavy := 0 if _team_size(0) > _team_size(1) else 1
			for b in bots:
				if b.team == heavy:
					victim = b
		bots.erase(victim)
		cl_leave.rpc(victim.pid)
	while players.size() < int(opts.fill):
		var used := {}
		for p: Player in players.values():
			used[p.nick] = true
		var free_ := Bot.NAMES.filter(func(n: String) -> bool: return not used.has(n))
		var info := _new_info(0, free_.pick_random(), randi() % Kinds.LIST.size())
		cl_join.rpc(info)
		if active:
			_respawn(players[info.pid])


func _team_size(team: int) -> int:
	return players.values().filter(func(p: Player) -> bool: return p.team == team).size()


@rpc("any_peer", "call_remote", "reliable")
func sv_hello(nick: String, version: int, kind := 0) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or _peer_pid.has(id):
		return
	var humans := _peer_pid.size()
	if version != VERSION or humans >= MAX_PLAYERS:
		cl_refused.rpc_id(id, "Version du jeu différente de celle de l'hôte." if version != VERSION else "La partie est pleine.")
		return
	nick = nick.strip_edges().strip_escapes().left(16)
	var info := _new_info(id, nick if nick != "" else "Joueur", kind)
	cl_join.rpc(info)
	_balance()
	cl_load.rpc_id(id, _state(), info.pid)
	_respawn(players[info.pid])
	notice.emit("%s rejoint la partie" % players[info.pid].nick)


@rpc("authority", "call_remote", "reliable")
func cl_refused(reason: String) -> void:
	notice.emit(reason)
	finished.emit()


@rpc("authority", "call_local", "reliable")
func cl_join(info: Dictionary) -> void:
	if active and not players.has(info.pid):
		_add(info)


@rpc("authority", "call_local", "reliable")
func cl_leave(pid: int) -> void:
	var p: Player = players.get(pid)
	if p:
		players.erase(pid)
		p.queue_free()


func _on_peer_left(id: int) -> void:
	if is_host() and _peer_pid.has(id) and active:
		notice.emit("%s est parti" % players[_peer_pid[id]].nick)
		cl_leave.rpc(_peer_pid[id])
		_peer_pid.erase(id)
		_balance()


## Le joueur de cette machine change de classe : effectif à sa prochaine apparition.
func choose_kind(kind: int) -> void:
	Settings.kind = kind
	if me:
		me.next_kind = kind
		if not is_host():
			sv_kind.rpc_id(1, kind)


@rpc("any_peer", "call_remote", "reliable")
func sv_kind(kind: int) -> void:
	var p := sender()
	if p:
		p.next_kind = clampi(kind, 0, Kinds.LIST.size() - 1)


func _respawn(p: Player) -> void:
	var best: Dictionary = map.spawns.pick_random()  # si la map n'a rien prévu pour cette équipe
	var best_score := -INF
	for s in map.spawns:
		if mode != Mode.SOLO and s.team >= 0 and s.team != p.team:
			continue
		var gap := 40.0
		for o: Player in players.values():
			if o != p and o.alive:
				var d: float = o.global_position.distance_to(s.pos)
				if d < 1.5:
					gap -= 60.0
				elif not allies(o, p):
					gap = minf(gap, d)
		var score := gap + randf() * 9.0
		if score > best_score:
			best_score = score
			best = s
	cl_spawn.rpc(p.pid, best.pos, best.yaw, p.next_kind)


@rpc("authority", "call_local", "reliable")
func cl_spawn(pid: int, pos: Vector3, yaw: float, kind: int) -> void:
	var p: Player = players.get(pid)
	if p:
		p.spawn(pos, yaw, kind)


# ------------------------------------------------------------------ boucle

func _physics_process(dt: float) -> void:
	if not active:
		return
	now += dt
	_step_balls(dt)
	if is_host():
		_rules(dt)
	var tick := Engine.get_physics_frames()
	if tick % 2 == 0 and not multiplayer.get_peers().is_empty():
		if is_host():
			cl_snapshot.rpc(_snapshot())
		elif me and me.alive:
			sv_state.rpc_id(1, me.global_position, me.yaw, me.pitch, me.flags())


func _process(_dt: float) -> void:
	if not active:
		return
	map.weather.advance(now)
	var f := Engine.get_physics_interpolation_fraction()
	for b in _balls:
		var p := b.prev.lerp(b.pos, f) + b.offset * maxf(1.0 - b.age * 6.0, 0.0)
		b.node.position = p
		b.node.look_at(p + b.vel, Vector3.UP if absf(b.vel.normalized().y) < 0.99 else Vector3.RIGHT)


func _rules(dt: float) -> void:
	if over:
		over_left -= dt
		if over_left <= 0.0:
			_begin(int(opts.map) + 1)
		return
	if now >= float(opts.get("duration", DURATION)):
		over_left = RESULTS
		cl_over.rpc()
		return
	for p: Player in players.values():
		if not p.alive:
			p.respawn_in -= dt
			if p.respawn_in <= 0.0:
				_respawn(p)
			continue
		if p.hp < p.max_hp and now - p.last_hurt > REGEN_AFTER:
			p.hp = minf(p.hp + REGEN * dt, p.max_hp)
		# eau glacée, et danger au-delà de la limite de jeu
		var beyond := map.outside(p.global_position) > 3.0
		p.cold = p.cold + dt if beyond or (Biome.current.cold and map.in_water(p.global_position)) else maxf(p.cold - dt * 2.0, 0.0)
		if p.cold > COLD_DELAY:
			p.cold -= 0.5
			damage(p, null, 9.0, false, Vector3.ZERO)
	for id: int in _walls.keys():
		if now > _walls[id].until:
			cl_wall_gone.rpc(id)


@rpc("authority", "call_local", "reliable")
func cl_over() -> void:
	over = true
	over_left = RESULTS
	Sfx.play("kill", 0.8, 0.7)


## Classement : du meilleur au moins bon.
func ranking() -> Array[Player]:
	var list: Array[Player] = []
	list.assign(players.values())
	list.sort_custom(func(a: Player, b: Player) -> bool:
		return a.kills > b.kills if a.kills != b.kills else a.deaths < b.deaths)
	return list


func team_score(team: int) -> int:
	if mode == Mode.ZONE:
		return int(stakes.score[team])
	var sum := 0
	for p: Player in players.values():
		if p.team == team:
			sum += p.kills
	return sum


# ------------------------------------------------------- état des joueurs

func _snapshot() -> PackedFloat32Array:
	var data := PackedFloat32Array([now])
	for p: Player in players.values():
		if p.alive:
			var pos := p.global_position
			data.append_array(PackedFloat32Array([p.pid, pos.x, pos.y, pos.z, p.yaw, p.pitch, p.flags() if p.simulated() else p.get_meta("flags", 2), p.hp]))
	return data


@rpc("authority", "call_remote", "unreliable_ordered")
func cl_snapshot(data: PackedFloat32Array) -> void:
	if not active or data.is_empty():
		return
	if absf(now - data[0]) > 0.25:
		now = data[0]
	for i in range(1, data.size() - 7, 8):
		var p: Player = players.get(int(data[i]))
		if p == null or not p.alive:
			continue
		p.hp = data[i + 7]
		if not p.local:
			p.push_state(Vector3(data[i + 1], data[i + 2], data[i + 3]), data[i + 4], data[i + 5], int(data[i + 6]))


@rpc("any_peer", "call_remote", "unreliable_ordered")
func sv_state(pos: Vector3, yaw: float, pitch: float, flags: int) -> void:
	var p := sender()
	if p and p.alive and pos.is_finite() and is_finite(yaw) and is_finite(pitch):
		p.set_meta("flags", flags & 7)
		p.push_state(pos.clampf(-400.0, 400.0), yaw, clampf(pitch, -1.6, 1.6), flags & 7)


func sender() -> Player:
	if not is_host() or not active:
		return null
	return players.get(_peer_pid.get(multiplayer.get_remote_sender_id(), 0))


# -------------------------------------------------------- boules de neige

func throw_ball(p: Player, origin: Vector3, dir: Vector3, power: float) -> void:
	var target := 0
	if p.local:
		var shot := Aim.solve(p, self, Settings.aim_assist, power)
		dir = shot.dir
		target = shot.target
	if is_host():
		cl_throw.rpc(p.pid, origin, dir, power, target)
	else:
		cl_throw(p.pid, origin, dir, power, target)  # affichée tout de suite, sans attendre l'hôte
		sv_throw.rpc_id(1, origin, dir, power, target)


@rpc("any_peer", "call_remote", "reliable")
func sv_throw(origin: Vector3, dir: Vector3, power: float, target: int) -> void:
	var p := sender()
	if p == null or not p.alive or over or not origin.is_finite() or not dir.is_finite() or not is_finite(power):
		return
	if now - float(p.get_meta("last_throw", -1.0)) < p.throw_delay() * 0.6 or origin.distance_to(p.eye_pos()) > 6.0:
		return
	p.set_meta("last_throw", now)
	cl_throw.rpc(p.pid, origin, dir.normalized(), clampf(power, 0.0, 1.0), target)


@rpc("authority", "call_local", "reliable")
func cl_throw(pid: int, origin: Vector3, dir: Vector3, power: float, target: int) -> void:
	var p: Player = players.get(pid)
	if p == null or (multiplayer.get_remote_sender_id() == 1 and p.local and not is_host()):
		return
	for turn: float in [0.0, -0.055, 0.055] if p.has_bonus("triple") else [0.0]:
		var b := spawn_ball(pid, origin, dir.rotated(Vector3.UP, turn), power, target if turn == 0.0 else 0)
		b.wide = Aim.FORGIVE if p.peer != 0 else 0.0
		b.boom = p.has_bonus("boom")
		# part visuellement de la main, tout en suivant exactement le viseur
		b.offset = Basis(Vector3.UP, p.yaw) * Vector3(0.28, -0.2, -0.3)
	p.model.throw()
	sound("throw", p, 0.8)


func spawn_ball(pid: int, origin: Vector3, dir: Vector3, power: float, target := 0, damage_ := 0.0) -> Ball:
	var b := Ball.new()
	b.pid = pid
	b.pos = origin
	b.prev = origin
	b.power = power
	b.target = target
	b.damage = damage_
	b.vel = dir * Aim.speed(power)
	b.radius = lerpf(0.13, 0.3, power)
	b.node = _take_ball()
	b.node.scale = Vector3.ONE * (b.radius / 0.13)
	b.node.position = origin
	_balls.append(b)
	return b


func _take_ball() -> Node3D:
	if not _idle_balls.is_empty():
		var old: Node3D = _idle_balls.pop_back()
		old.visible = true
		return old
	var n := Node3D.new()
	var ball := MeshInstance3D.new()
	ball.mesh = PlayerModel.ball_mesh()
	n.add_child(ball)
	var trail := MeshInstance3D.new()
	trail.mesh = _trail_mesh()
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(trail)
	add_child(n)
	return n


## Traînée : un cône translucide derrière la boule (+Z = arrière).
func _trail_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		for a: float in [TAU * i / 8.0, TAU * (i + 1) / 8.0]:
			st.set_color(Color(1, 1, 1, 0.4))
			st.add_vertex(Vector3(cos(a) * 0.1, sin(a) * 0.1, 0))
		st.set_color(Color(1, 1, 1, 0))
		st.add_vertex(Vector3(0, 0, 1.7))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	st.set_material(mat)
	return st.commit()


func _recycle(b: Ball) -> void:
	b.node.visible = false
	_idle_balls.append(b.node)


## Droite libre entre deux points du décor ; dictionnaire vide si rien ne bloque.
func ray(from: Vector3, to: Vector3) -> Dictionary:
	_query.from = from
	_query.to = to
	return get_world_3d().direct_space_state.intersect_ray(_query)


func _step_balls(dt: float) -> void:
	for i in range(_balls.size() - 1, -1, -1):
		var b := _balls[i]
		b.age += dt
		b.prev = b.pos
		b.vel.y -= BALL_GRAVITY * dt
		var prey: Player = players.get(b.target)
		if prey and prey.alive:
			b.vel = Aim.steer(b.vel, b.pos, prey, float(Aim.LEVELS[2].steer), dt)
		var next := b.pos + b.vel * dt
		if _collide(b, next) or b.age > 5.0:
			_recycle(b)
			_balls.remove_at(i)
		else:
			b.pos = next


## Vrai si la boule s'écrase entre sa position et `next`.
func _collide(b: Ball, next: Vector3) -> bool:
	var owner_: Player = players.get(b.pid)
	var hit := ray(b.pos, next)
	var reach: float = b.pos.distance_to(hit.position) if hit else INF
	var victim: Player = null
	var point := Vector3.ZERO
	var segment := b.pos.distance_to(next)
	for p: Player in players.values():
		if not p.alive or p.pid == b.pid or (owner_ and allies(owner_, p)):
			continue
		var foot := p.global_position
		if foot.distance_squared_to(b.pos) > 30.0:
			continue
		var close := Geometry3D.get_closest_points_between_segments(b.pos, next,
			foot + Vector3(0, 0.35, 0), foot + Vector3(0, p.height_now() - 0.25, 0))
		if close[0].distance_to(close[1]) < Player.RADIUS * p.bulk() + b.radius + b.wide and b.pos.distance_to(close[0]) < minf(reach, segment + 0.01):
			reach = b.pos.distance_to(close[0])
			victim = p
			point = close[0]
	if victim:
		_impact(b, point, -b.vel.normalized(), false)
		if is_host() and owner_:
			var head := point.y > victim.global_position.y + victim.height_now() - 0.48
			damage(victim, owner_, _force(b, head), head and b.damage == 0.0, b.pos)
			if owner_.stat("chill", 0.0) > 0.0 and b.damage == 0.0:
				cl_chill.rpc(victim.pid, float(owner_.stat("chill", 0.0)))
			_splash(b, point, victim)
		return true
	if hit:
		var solid: Object = hit.collider
		_impact(b, hit.position, hit.normal, not solid.has_meta("wall") and not solid.has_meta("turret"))
		if is_host() and owner_:
			if solid.has_meta("wall"):
				_hurt_wall(solid.get_meta("wall"), _force(b, false))
			elif solid.has_meta("turret"):
				powers.hurt_turret(solid.get_meta("turret"), _force(b, false), owner_)
			_splash(b, hit.position, null)
		return true
	var level := map.terrain.water_level
	if not map.terrain.frozen and next.y < level:
		_impact(b, Vector3(next.x, level, next.z), Vector3.UP, false)
		return true
	return false


func _force(b: Ball, head: bool) -> float:
	return b.damage if b.damage > 0.0 else maxf(HEAD_DAMAGE if head else BALL_DAMAGE, HEAVY_DAMAGE * b.power)


@rpc("authority", "call_local", "unreliable")
func cl_chill(pid: int, time: float) -> void:
	var p: Player = players.get(pid)
	if p:
		p.slow_until = maxf(p.slow_until, now + time)


func _impact(b: Ball, pos: Vector3, normal: Vector3, mark: bool) -> void:
	var strong := b.power > 0.5 or b.boom
	fx.burst(pos, normal, 2.6 if b.boom else 1.0 + b.power * 1.6)
	if strong:
		fx.ring(pos, SPLASH, Color("ffd9a0") if b.boom else Color("dff1ff"))
	if mark:
		fx.splat(pos, normal, lerpf(0.6, 2.2, b.power))
	Sfx.play_at("boom" if strong else "splat", pos, 0.9)


func _splash(b: Ball, pos: Vector3, direct: Player) -> void:
	if b.power < 0.5 and not b.boom:
		return
	var owner_: Player = players.get(b.pid)
	for p: Player in players.values():
		if p == direct or not p.alive or p.pid == b.pid or allies(owner_, p):
			continue
		var d := (p.global_position + Vector3(0, 0.9, 0)).distance_to(pos)
		if d < SPLASH:
			damage(p, owner_, 45.0 * maxf(b.power, 0.9 if b.boom else 0.0) * (1.0 - d / SPLASH), false, pos)


# ---------------------------------------------------------------- dégâts

func damage(victim: Player, attacker: Player, amount: float, head: bool, from: Vector3) -> void:
	if not victim.alive or over or victim.safe_until > now:
		return
	cl_damage.rpc(victim.pid, attacker.pid if attacker else 0, amount, maxf(victim.hp - amount, 0.0), head, from)


@rpc("authority", "call_local", "reliable")
func cl_damage(victim_pid: int, attacker_pid: int, amount: float, hp: float, head: bool, from: Vector3) -> void:
	var victim: Player = players.get(victim_pid)
	var attacker: Player = players.get(attacker_pid)
	if victim == null:
		return
	victim.hp = hp
	victim.last_hurt = now
	var killed := hp <= 0.0
	if victim == me:
		hurt.emit(from)
		Sfx.play("hurt")
	if attacker and attacker == me:
		hit_landed.emit(amount, killed, head, victim)
		Sfx.play("kill" if killed else "hit", 0.8, 1.25 if head and not killed else 1.0)
	if killed:
		victim.deaths += 1
		if attacker:
			attacker.kills += 1
			attacker.streak += 1
		_freeze(victim)
		victim.die()
		feed.emit(attacker, victim, head)


## Le joueur éliminé devient un bonhomme de neige, qui éclate peu après.
func _freeze(p: Player) -> void:
	var pos := p.global_position
	fx.burst(pos + Vector3(0, 1, 0), Vector3.UP, 2.4)
	Sfx.play_at("boom", pos, 0.8)
	if DisplayServer.get_name() == "headless":
		return
	var k := Kit.new()
	Props.snowman(k, "toon", Transform3D.IDENTITY, 0.92, p.color)
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	mi.material_override = Mats.toon()
	_corpses.add_child(mi)
	var ground := ray(pos + Vector3(0, 0.5, 0), pos - Vector3(0, 40, 0))
	mi.global_position = ground.position if ground else pos  # éliminé en plein saut : posé au sol
	mi.rotation.y = p.yaw + PI
	mi.scale = Vector3(1.25, 0.3, 1.25)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_callback(func() -> void: fx.burst(mi.global_position + Vector3(0, 0.8, 0), Vector3.UP, 1.8))
	tw.tween_callback(mi.queue_free)


# --------------------------------------------------------- murs de neige

func build_wall(p: Player) -> void:
	if is_host():
		_place_wall(p, p.yaw)
	else:
		sv_wall.rpc_id(1, p.yaw)


@rpc("any_peer", "call_remote", "reliable")
func sv_wall(yaw: float) -> void:
	var p := sender()
	if p and p.alive and not over and is_finite(yaw) and now - float(p.get_meta("last_wall", -99.0)) > Player.WALL_PAUSE * 0.8:
		p.set_meta("last_wall", now)
		_place_wall(p, yaw)


func _place_wall(p: Player, yaw: float) -> void:
	var at := p.global_position - Basis(Vector3.UP, yaw).z * 2.1
	var hit := ray(at + Vector3(0, 1.6, 0), at - Vector3(0, 3, 0))
	if hit.is_empty():
		return
	for o: Player in players.values():  # ne jamais enfermer quelqu'un dans le mur
		var gap: Vector3 = (Basis(Vector3.UP, -yaw) * (o.global_position - hit.position)).abs()
		if o.alive and gap.x < 1.8 and gap.y < 1.9 and gap.z < 0.75:
			return
	cl_wall.rpc(_next_wall, hit.position, yaw)
	_next_wall += 1


@rpc("authority", "call_local", "reliable")
func cl_wall(id: int, pos: Vector3, yaw: float) -> void:
	if not active:
		return
	var body := StaticBody3D.new()
	body.collision_layer = GameMap.WORLD_LAYER
	body.collision_mask = 0
	body.set_meta("wall", id)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = WALL_SIZE + Vector3(0, 0.5, 0)
	cs.shape = shape
	cs.position.y = WALL_SIZE.y * 0.5 - 0.25
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = _get_wall_mesh()
	mi.material_override = Mats.world("powder")
	body.add_child(mi)
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	mi.scale = Vector3(1, 0.05, 1)
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_walls[id] = {"node": body, "hp": WALL_HP, "until": now + WALL_LIFE}
	Sfx.play_at("wall", pos)
	fx.burst(pos + Vector3(0, 0.3, 0), Vector3.UP, 1.8)


func _get_wall_mesh() -> ArrayMesh:
	if _wall_mesh == null:
		var k := Kit.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for row in 4:
			var h := WALL_SIZE.y / 4.0
			var x := -WALL_SIZE.x * 0.5 - (0.3 if row % 2 else 0.0)
			while x < WALL_SIZE.x * 0.5 - 0.05:
				var from := maxf(x, -WALL_SIZE.x * 0.5)
				var to := minf(x + 0.62, WALL_SIZE.x * 0.5)
				if to - from > 0.1:
					var tone := rng.randf_range(0.88, 1.0)
					k.box("powder", Transform3D(Basis.IDENTITY, Vector3((from + to) * 0.5, (row + 0.5) * h - (0.25 if row == 0 else 0.0), rng.randf_range(-0.03, 0.03))),
						Vector3(to - from - 0.02, h - 0.02 + (0.5 if row == 0 else 0.0), WALL_SIZE.z), Color(tone, tone, 1.0), 0.09)
				x += 0.62
		_wall_mesh = k.to_mesh()
	return _wall_mesh


func _hurt_wall(id: int, amount: float) -> void:
	if _walls.has(id):
		_walls[id].hp -= amount
		if _walls[id].hp <= 0.0:
			cl_wall_gone.rpc(id)


@rpc("authority", "call_local", "reliable")
func cl_wall_gone(id: int) -> void:
	if not _walls.has(id):
		return
	var node: Node3D = _walls[id].node
	for x: float in [-0.8, 0.0, 0.8]:
		fx.burst(node.to_global(Vector3(x, 0.8, 0)), Vector3.UP, 1.8)
	Sfx.play_at("wall", node.global_position)
	node.queue_free()
	_walls.erase(id)


func sound(id: String, p: Player, volume := 1.0) -> void:
	if p == me:
		Sfx.play(id, volume, randf_range(0.94, 1.06))
	elif active:
		Sfx.play_at(id, p.global_position + Vector3(0, 1, 0), volume)
