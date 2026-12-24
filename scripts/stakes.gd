class_name Stakes
extends Node3D
## Ce qu'on se dispute : chocolats chauds, cadeaux qui tombent du ciel et zone à tenir.

const COCOA_HEAL := 60.0
const COCOA_PAUSE := 18.0
const GIFT_PAUSE := 32.0
const GIFT_FIRST := 14.0
const REACH := 1.7
const ZONE_RADIUS := 5.5
const ZONE_TIME := 45.0
## id : [nom annoncé, durée]
const GIFTS := {
	"triple": ["Tir triple", 11.0], "boom": ["Boules explosives", 11.0],
	"turbo": ["Bottes turbo", 12.0], "shield": ["Armure de glace", 0.0],
}
const SHIELD := 80.0

var game: Game
var items: Array[Dictionary] = []  ## {kind, pos, node, ready, back}
var zones := PackedVector3Array()
var zone := 0
var holder := -1  ## équipe qui tient la zone, -1 = personne, 2 = disputée
var score := [0.0, 0.0]

var _ring: Node3D
var _tick := 0.0


func clear() -> void:
	for i in items:
		i.node.free()
	items.clear()
	if _ring:
		_ring.free()
		_ring = null
	zones.clear()
	zone = 0
	holder = -1
	score = [0.0, 0.0]


func setup() -> void:
	var map := game.map
	for b in map.bonuses:
		_add(b.kind, b.pos)
	zones = map.zones
	if game.mode == Game.Mode.ZONE and not zones.is_empty():
		_ring = game.fx.beacon(ZONE_RADIUS)
		add_child(_ring)
		_move_ring()


func _add(kind: String, pos: Vector3) -> void:
	var node := Node3D.new()
	add_child(node)
	node.global_position = pos
	if DisplayServer.get_name() != "headless":
		var mi := MeshInstance3D.new()
		mi.name = "mesh"
		var k := Kit.new()
		if kind == "gift":
			Props.parcel(k, Transform3D(Basis(), Vector3(0, -0.4, 0)), 0.8, Color("d8323c"), Color("ffd35a"))
		else:
			Props.mug(k, Transform3D(Basis(), Vector3(0, -0.3, 0)))
		mi.mesh = k.to_mesh()
		mi.material_override = Mats.toon()
		node.add_child(mi)
		node.add_child(game.fx.halo(Color("ffd35a") if kind == "gift" else Color("ff9a6a"), 1.1))
	items.append({"kind": kind, "pos": pos, "node": node, "ready": kind != "gift", "back": GIFT_FIRST if kind == "gift" else 0.0})
	node.visible = kind != "gift"


## État envoyé à un joueur qui arrive en cours de partie.
func state() -> Array:
	return [items.map(func(i: Dictionary) -> bool: return i.ready), zone, holder, score]


func restore(s: Array) -> void:
	for i in mini(items.size(), s[0].size()):
		items[i].ready = s[0][i]
		items[i].node.visible = s[0][i]
	cl_zone(s[1], s[2], s[3])


func _process(_dt: float) -> void:
	if not game.active:
		return
	for i in items:
		if i.ready:
			var mi: Node3D = i.node.get_node_or_null("mesh")
			if mi:
				mi.rotation.y = game.now * 1.6
				mi.position.y = 0.95 + sin(game.now * 2.4 + i.pos.x) * 0.12


func _physics_process(dt: float) -> void:
	if not game.active or not game.is_host() or game.over:
		return
	for n in items.size():
		var i := items[n]
		if not i.ready:
			if game.now >= i.back:
				cl_item.rpc(n, 0, "")
			continue
		for p: Player in game.players.values():
			if not p.alive or p.global_position.distance_to(i.pos) > REACH:
				continue
			if i.kind == "cocoa" and p.hp >= p.max_hp:
				continue
			cl_item.rpc(n, p.pid, GIFTS.keys().pick_random() if i.kind == "gift" else "")
			break
	if game.mode == Game.Mode.ZONE and not zones.is_empty():
		_hold(dt)


func _hold(dt: float) -> void:
	var due := int(game.now / ZONE_TIME) % zones.size()
	var count := [0, 0]
	for p: Player in game.players.values():
		var gap := p.global_position - zones[zone]
		if p.alive and Vector2(gap.x, gap.z).length() < ZONE_RADIUS and absf(gap.y) < 3.2:
			count[p.team] += 1
	var by := -1
	if count[0] > 0 and count[1] > 0:
		by = 2
	elif count[0] + count[1] > 0:
		by = 0 if count[0] > 0 else 1
	if by == 0 or by == 1:
		score[by] += dt
	_tick += dt
	if by != holder or due != zone or _tick >= 1.0:
		_tick = 0.0
		cl_zone.rpc(due, by, score)


@rpc("authority", "call_local", "reliable")
func cl_zone(at: int, by: int, score_: Array) -> void:
	if zones.is_empty():
		return
	score = score_
	if at != zone:
		zone = clampi(at, 0, zones.size() - 1)
		game.announce.emit("La zone se déplace !", 2.2)
		Sfx.play("power", 0.6, 0.8)
		_move_ring()
	if by != holder and game.me and by == game.me.team:
		Sfx.play("hit", 0.6, 0.7)
	holder = by
	if _ring:
		_ring.tint([Color(0.95, 0.97, 1.0), PlayerModel.TEAM_COLORS[0], PlayerModel.TEAM_COLORS[1], Color("ffd23a")][holder + 1])


func _move_ring() -> void:
	if _ring:
		_ring.global_position = zones[zone]


## `pid` = 0 : l'objet revient ; sinon ce joueur le ramasse.
@rpc("authority", "call_local", "reliable")
func cl_item(n: int, pid: int, gift: String) -> void:
	if n < 0 or n >= items.size():
		return
	var i := items[n]
	i.ready = pid == 0
	i.node.visible = i.ready
	i.back = game.now + (GIFT_PAUSE if i.kind == "gift" else COCOA_PAUSE)
	game.fx.burst(i.pos + Vector3(0, 0.8, 0), Vector3.UP, 1.4)
	if pid == 0:
		if i.kind == "gift":
			game.announce.emit("Un cadeau vient de tomber du ciel !", 2.4)
			Sfx.play_at("power", i.pos, 1.0)
			_fall(i.node)
		return
	var p: Player = game.players.get(pid)
	if p == null:
		return
	game.sound("pickup", p)
	if i.kind == "cocoa":
		p.hp = minf(p.hp + COCOA_HEAL, maxf(p.max_hp, p.hp))
		return
	if gift == "shield":
		p.hp = p.max_hp + SHIELD
	elif GIFTS.has(gift):
		p.bonus = gift
		p.bonus_until = game.now + float(GIFTS[gift][1])
	if p == game.me and GIFTS.has(gift):
		game.announce.emit(GIFTS[gift][0] + " !", 2.2)


## Le cadeau descend du ciel sous une traînée de lumière.
func _fall(node: Node3D) -> void:
	var to := node.position
	node.position = to + Vector3(0, 24, 0)
	node.create_tween().tween_property(node, "position", to, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
