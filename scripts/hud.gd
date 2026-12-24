class_name Hud
extends Control
## Affichage en partie : viseur, vie, munitions, pouvoir, score, enjeux, éliminations.

const FEED_TIME := 5.0
const CHAIN_TIME := 4.0  ## éliminations rapprochées
const CHAINS: Array[String] = ["", "", "Doublé !", "Triplé !", "Quadruplé !", "Avalanche !"]

var game: Game

var _font: Font = load("res://assets/font.ttf")
var _splat_tex: Texture2D = load("res://assets/splat.png")
var _faces: Array[Texture2D] = []
var _feed: Array[Dictionary] = []
var _hit := 0.0
var _hit_kill := false
var _hit_head := false
var _hits: Array[Dictionary] = []  ## dégâts affichés au-dessus des ennemis
var _arrows: Array[Dictionary] = []
var _splats: Array[Dictionary] = []
var _banner := ""
var _banner_left := 0.0
var _news := ""  ## annonces de la partie : zone, cadeaux
var _news_left := 0.0
var _chain := 0
var _chain_left := 0.0
var _shown_hp := 100.0
var _aimed: Player
var _aimed_for := 0.0
var _look := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in Kinds.LIST.size():
		_faces.append(load("res://assets/kind%d.png" % i))
	game.feed.connect(_on_feed)
	game.hit_landed.connect(_on_hit)
	game.hurt.connect(_on_hurt)
	game.announce.connect(func(text: String, time: float) -> void:
		_news = text
		_news_left = time)
	game.loaded.connect(func() -> void:
		for list: Array in [_feed, _splats, _arrows, _hits]:
			list.clear()
		_aimed = null
		_banner = game.map.data.name
		_banner_left = 3.0
		_news = {Game.Mode.ZONE: "Tiens la zone lumineuse avec ton équipe !"}.get(game.mode, "")
		_news_left = 5.0)


func _on_feed(killer: Player, victim: Player, head: bool) -> void:
	_feed.append({"killer": killer.nick if killer else "Le froid", "kc": killer.color if killer else Ui.ICE,
		"victim": victim.nick, "vc": victim.color, "head": head, "t": FEED_TIME,
		"mine": game.me != null and (killer == game.me or victim == game.me)})
	if _feed.size() > 5:
		_feed.pop_front()
	if killer and killer == game.me:
		_chain = _chain + 1 if _chain_left > 0.0 else 1
		_chain_left = CHAIN_TIME
		_banner = "%s transformé en bonhomme de neige !" % victim.nick
		if _chain > 1:
			_banner = CHAINS[mini(_chain, CHAINS.size() - 1)]
		elif killer.streak % 5 == 0:
			_banner = "%d à la suite, tu es en feu !" % killer.streak
		_banner_left = 1.8
	if victim == game.me:
		_chain = 0


func _on_hit(damage: float, killed: bool, head: bool, victim: Player) -> void:
	_hit = 1.0
	_hit_kill = killed
	_hit_head = head
	var pos := victim.global_position + Vector3(0, victim.height_now() + 0.35, 0)
	if not _hits.is_empty() and _hits[-1].who == victim.pid and _hits[-1].t > 0.65:  # rafale : un seul nombre qui grossit
		_hits[-1].sum += damage
		_hits[-1].t = 1.0
		_hits[-1].pos = pos
		return
	_hits.append({"who": victim.pid, "sum": damage, "t": 1.0, "pos": pos, "head": head, "side": randf_range(-26, 26)})


func _on_hurt(from: Vector3) -> void:
	if from != Vector3.ZERO:
		_arrows.append({"from": from, "t": 1.0})
	for i in 2:
		_splats.append({"pos": Vector2(randf_range(0.05, 0.95), randf_range(0.05, 0.95)), "size": randf_range(150, 340), "rot": randf() * TAU, "t": 1.0})
	if _splats.size() > 8:
		_splats = _splats.slice(-8)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if game.me and key.pressed and not key.echo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var i := key.physical_keycode - KEY_1
		if i >= 0 and i < Kinds.LIST.size():
			game.choose_kind(i)
			_news = "%s à ta prochaine apparition" % Kinds.LIST[i].name if game.me.alive else ""
			_news_left = 2.0


func _process(dt: float) -> void:
	_hit = move_toward(_hit, 0.0, dt * 4.0)
	_banner_left -= dt
	_news_left -= dt
	_chain_left -= dt
	for list: Array in [_feed, _arrows, _splats, _hits]:
		var rate := 0.7 if list == _splats else (1.25 if list == _hits else 1.0)
		for i in range(list.size() - 1, -1, -1):
			list[i].t -= dt * rate
			if list[i].t <= 0.0:
				list.remove_at(i)
	var me := game.me
	if me:
		_shown_hp = lerpf(_shown_hp, me.hp, 1.0 - exp(-dt * 14.0))
		_look -= dt
		if _look <= 0.0 and me.alive:  # qui est sous le viseur ?
			_look = 0.05
			var found := Aim.target(me, game, maxi(Settings.aim_assist, 1), me.charge)
			if found:
				_aimed = found.player
				_aimed_for = 0.6
		_aimed_for -= dt
	queue_redraw()


func _draw() -> void:
	if not game.active:
		return
	var me := game.me
	if me:
		_draw_splats()
		if not game.over:
			_draw_marks(me)
		if me.alive:
			_draw_cold(me)
			_draw_aimed()
			_draw_cross(me)
			_draw_status(me)
		elif not game.over:
			_text(Vector2(size.x * 0.5, size.y * 0.34), "Congelé !", 64, Ui.ICE, 1, 16)
			_text(Vector2(size.x * 0.5, size.y * 0.34 + 46), "Retour dans %d…" % ceili(maxf(me.respawn_in, 0.0)), 28, Color.WHITE, 1, 10)
			_draw_kinds(me)
			me.respawn_in -= get_process_delta_time() if not game.is_host() else 0.0
		_draw_hits()
		_draw_top(me)
		_draw_feed()
		if not game.over:
			if _banner_left > 0.0:
				_text(Vector2(size.x * 0.5, size.y * 0.27), _banner, 34, Color(Color.WHITE, clampf(_banner_left * 2.0, 0, 1)), 1, 10)
			if _news_left > 0.0:
				_text(Vector2(size.x * 0.5, 146), _news, 28, Color(Ui.ACCENT, clampf(_news_left * 2.0, 0, 1)), 1, 10)
		if game.over or Input.is_action_pressed("scores"):
			_draw_scores(me)
	if Settings.show_fps:
		_text(Vector2(16, 30), "%d FPS" % Engine.get_frames_per_second(), 20, Color.WHITE, 0, 6)


## align : 0 gauche, 1 centre, 2 droite.
func _text(pos: Vector2, text: String, size_: int, color := Color.WHITE, align := 0, outline := 8) -> float:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	pos.x -= w * align * 0.5
	if outline > 0:
		draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, outline, Color(Ui.INK, color.a * 0.9))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)
	return w


func _panel(rect: Rect2, color := Ui.PANEL, radius := 14) -> void:
	draw_style_box(Ui.style(color, radius), rect)


func _draw_cross(me: Player) -> void:
	var c := size * 0.5
	var gap := 6.0 + clampf(Vector2(me.motion.x, me.motion.z).length() * 0.4, 0, 6)
	var tone := Color("ff5a48") if _aimed_for > 0.52 else Color.WHITE  # rouge : le lancer partira sur l'ennemi
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + d * (gap - 1), c + d * (gap + 10), Color(Ui.INK, 0.7), 5)
		draw_line(c + d * gap, c + d * (gap + 9), tone, 2.5)
	draw_circle(c, 2.5, Color(Ui.INK, 0.7))
	draw_circle(c, 1.6, tone)
	if me.charge > 0.0:
		draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * me.charge, 40, Ui.ACCENT if me.charge < 1.0 else Color("ff6a3a"), 5, true)
	if me.reload_left > 0.0:
		draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * (1.0 - me.reload_left / Player.RELOAD_TIME), 40, Ui.ICE, 5, true)
	if _hit > 0.0:
		var hc := Color("ff5040") if _hit_kill else (Ui.ACCENT if _hit_head else Color.WHITE)
		hc.a = _hit
		var far := 7.0 if _hit_kill else 0.0
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * (10 + 5 * _hit), c + d * (20 + far + 7 * _hit), Color(Ui.INK, _hit * 0.6), 7, true)
			draw_line(c + d * (10 + 5 * _hit), c + d * (20 + far + 7 * _hit), hc, 3.5, true)
	for a in _arrows:
		var to: Vector3 = a.from - me.global_position
		var angle := -(atan2(-to.x, -to.z) - me.yaw)
		draw_arc(c, 110, angle - PI / 2 - 0.28, angle - PI / 2 + 0.28, 20, Color(1, 0.35, 0.28, a.t), 9, true)


## Nom et vie de l'ennemi visé, comme dans la plupart des jeux de tir.
func _draw_aimed() -> void:
	if _aimed_for <= 0.0 or not is_instance_valid(_aimed) or not _aimed.alive:
		return
	var a := clampf(_aimed_for * 3.0, 0.0, 1.0)
	var c := Vector2(size.x * 0.5, size.y * 0.5 + 62)
	_text(c, "%s  ·  %s" % [_aimed.nick, Kinds.LIST[_aimed.kind].name], 19, Color(_aimed.color.lightened(0.5), a), 1, 6)
	_panel(Rect2(c + Vector2(-66, 9), Vector2(132, 10)), Color(Ui.INK, 0.75 * a), 5)
	var k := clampf(_aimed.hp / _aimed.max_hp, 0.0, 1.0)
	if k > 0.05:
		_panel(Rect2(c + Vector2(-64, 11), Vector2(128 * k, 6)), Color(Color("ff5a48"), a), 3)


func _draw_hits() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for h in _hits:
		if cam.is_position_behind(h.pos):
			continue
		var rise := 1.0 - float(h.t)
		var at := cam.unproject_position(h.pos) + Vector2(h.side * rise, -46.0 * sqrt(rise))
		var pop := 1.0 + 0.6 * maxf(h.t - 0.8, 0.0) * 5.0
		_text(at, str(roundi(h.sum)), int((30 if h.head else 25) * pop), Color(Ui.ACCENT if h.head else Color.WHITE, clampf(h.t * 2.5, 0, 1)), 1, 8)


## Repères à l'écran : la zone à tenir, les cadeaux et, si l'on est blessé, le chocolat le plus proche.
func _draw_marks(me: Player) -> void:
	var stakes := game.stakes
	if game.mode == Game.Mode.ZONE and not stakes.zones.is_empty():
		var tone: Color = [Color.WHITE, PlayerModel.TEAM_COLORS[0], PlayerModel.TEAM_COLORS[1], Ui.ACCENT][stakes.holder + 1]
		_mark(me, stakes.zones[stakes.zone] + Vector3(0, 3.2, 0), tone, 17.0, func(p: Vector2, c: Color) -> void:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -13), p + Vector2(13, 0), p + Vector2(0, 13), p + Vector2(-13, 0)]), c))
	var cocoa := {}
	for i in stakes.items:
		if not i.ready:
			continue
		if i.kind == "gift":
			_mark(me, i.pos + Vector3(0, 2.2, 0), Color("ffd35a"), 11.0, func(p: Vector2, c: Color) -> void:
				draw_rect(Rect2(p - Vector2(8, 5), Vector2(16, 13)), c)
				draw_line(p + Vector2(0, -5), p + Vector2(0, 8), Color("d8323c"), 3)
				draw_line(p + Vector2(-9, -6), p + Vector2(9, -6), Color("d8323c"), 3))
		elif cocoa.is_empty() or me.global_position.distance_to(i.pos) < me.global_position.distance_to(cocoa.pos):
			cocoa = i
	if me.alive and me.hp < me.max_hp * 0.5 and cocoa:
		_mark(me, cocoa.pos + Vector3(0, 2.0, 0), Color("ff9a6a"), 10.0, func(p: Vector2, c: Color) -> void:
			draw_rect(Rect2(p + Vector2(-2.5, -9), Vector2(5, 18)), c)
			draw_rect(Rect2(p + Vector2(-9, -2.5), Vector2(18, 5)), c))


## Place un repère sur l'écran, ramené au bord quand l'objectif est hors champ.
func _mark(me: Player, spot: Vector3, color: Color, room: float, icon: Callable) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.unproject_position(spot)
	var box := Rect2(Vector2(70, 100), size - Vector2(140, 290))
	if cam.is_position_behind(spot):
		p = size - p
		p.y = box.end.y
	p = p.clamp(box.position, box.end)
	var dim := clampf(p.distance_to(size * 0.5) / 130.0, 0.25, 1.0)  # discret au centre, pour viser
	draw_circle(p, room + 7.0, Color(Ui.INK, 0.6 * dim))
	icon.call(p, Color(color, dim))
	_text(p + Vector2(0, room + 25), "%d m" % roundi(me.global_position.distance_to(spot)), 17, Color(1, 1, 1, dim), 1, 5)


func _draw_status(me: Player) -> void:
	var y := size.y - 92
	# classe et vie
	_panel(Rect2(36, y, 58, 58), Color(me.color, 0.95))
	draw_texture_rect(_faces[me.kind], Rect2(38, y + 2, 54, 54), false)
	_panel(Rect2(102, y, 320, 58))
	var k := clampf(_shown_hp / me.max_hp, 0, 1)
	var col := Color("58d68d").lerp(Color("ff4d4d"), 1.0 - smoothstep(0.25, 0.7, k))
	if k > 0.03:
		_panel(Rect2(112, y + 10, 300 * k, 38), col, 9)
	var extra := clampf((_shown_hp - me.max_hp) / Stakes.SHIELD, 0.0, 1.0)
	if extra > 0.03:  # armure de glace, en plus de la vie
		_panel(Rect2(112, y + 10, 300 * extra, 14), Color("8fe0ff"), 7)
	_text(Vector2(126, y + 40), str(ceili(me.hp)), 30)
	# boules de neige
	var right := size.x - 36
	var w := me.max_ammo() * 30.0 + 26
	_panel(Rect2(right - w, y, w, 58), Color(Color("d8662a"), 0.85) if game.now < me.burst_until else Ui.PANEL)
	for i in me.max_ammo():
		var p := Vector2(right - w + 28 + i * 30, y + 29)
		if i < me.ammo or game.now < me.burst_until:
			draw_circle(p, 11, Color(0.72, 0.84, 1.0))
			draw_circle(p - Vector2(1.5, 2), 9, Color.WHITE)
		else:
			draw_circle(p, 9, Color(1, 1, 1, 0.13))
	# mur, puis pouvoir
	var wx := right - w - 86
	var ready_ := _slot(Rect2(wx, y, 72, 58), me.wall_left / float(me.stat("wall", Player.WALL_PAUSE)), me.wall_left, "wall", Color(0.2, 0.5, 0.85, 0.85))
	for q: Vector2 in [Vector2(0, 0), Vector2(18, 0), Vector2(-9, 12), Vector2(9, 12), Vector2(27, 12)]:
		draw_rect(Rect2(wx + 18 + q.x, y + 9 + q.y, 16, 10), Color(1, 1, 1, 1.0 if ready_ else 0.35))
	var info := Kinds.LIST[me.kind]
	var box := Rect2(wx - 98, y - 26, 84, 84)
	ready_ = _slot(box, me.power_left / float(info.cooldown), me.power_left, "power", Color(info.color.darkened(0.25), 0.95))
	Ui.power_icon(self, me.kind, box.get_center() - Vector2(0, 9), 24.0, Color(1, 1, 1, 1.0 if ready_ else 0.4))
	_text(Vector2(box.get_center().x, y - 36), info.power, 18, Color.WHITE if ready_ else Color(1, 1, 1, 0.6), 1, 6)
	# cadeau en cours
	if me.bonus != "" and game.now < me.bonus_until:
		var left := (me.bonus_until - game.now) / float(Stakes.GIFTS[me.bonus][1])
		_panel(Rect2(size.x * 0.5 - 130, y + 8, 260, 42), Ui.PANEL)
		_panel(Rect2(size.x * 0.5 - 122, y + 40, 244 * left, 5), Ui.ACCENT, 2)
		_text(Vector2(size.x * 0.5, y + 33), Stakes.GIFTS[me.bonus][0], 22, Ui.ACCENT, 1, 0)


## Case d'une capacité : se remplit pendant la recharge, affiche la touche quand elle est prête.
func _slot(box: Rect2, wait: float, seconds: float, action: String, color: Color) -> bool:
	var ready_ := seconds <= 0.0
	_panel(box, color if ready_ else Ui.PANEL)
	if not ready_:
		var h := box.size.y * clampf(1.0 - wait, 0.0, 1.0)
		if h > 6.0:
			_panel(Rect2(box.position.x, box.end.y - h, box.size.x, h), Color(color, 0.4))
	_text(Vector2(box.get_center().x, box.end.y - 7), Settings.key_label(action) if ready_ else str(ceili(seconds)), 18, Ui.ACCENT if ready_ else Color.WHITE, 1, 5)
	return ready_


## Changer de classe pendant l'attente.
func _draw_kinds(me: Player) -> void:
	var n := Kinds.LIST.size()
	var w := 176.0
	var x := (size.x - n * (w + 10)) * 0.5
	var y := size.y * 0.5 + 10
	for i in n:
		var info := Kinds.LIST[i]
		var on := me.next_kind == i
		_panel(Rect2(x, y, w, 210), Color(info.color.darkened(0.35), 0.95) if on else Ui.PANEL)
		draw_texture_rect(_faces[i], Rect2(x + 28, y + 8, 120, 120), false, Color(1, 1, 1, 1.0 if on else 0.75))
		_text(Vector2(x + 18, y + 30), str(i + 1), 24, Ui.ACCENT, 1, 6)
		_text(Vector2(x + w * 0.5, y + 152), info.name, 22, Color.WHITE, 1, 0)
		Ui.power_icon(self, i, Vector2(x + 34, y + 182), 11.0, Ui.ACCENT)
		_text(Vector2(x + 54, y + 188), info.power, 18, Ui.ICE, 0, 0)
		x += w + 10
	_text(Vector2(size.x * 0.5, y + 246), Kinds.LIST[me.next_kind].about, 22, Color.WHITE, 1, 8)


func _draw_top(me: Player) -> void:
	var left := maxf(float(game.opts.get("duration", Game.DURATION)) - game.now, 0.0)
	var c := size.x * 0.5
	_panel(Rect2(c - 62, 18, 124, 50))
	_text(Vector2(c, 54), "%d:%02d" % [int(left) / 60, int(left) % 60], 32, Color("ff6a5a") if left < 20 else Color.WHITE, 1, 0)
	if game.mode != Game.Mode.SOLO:
		for t in 2:
			var x := c + (-162 if t == 0 else 68)
			_panel(Rect2(x, 18, 94, 50), Color(PlayerModel.TEAM_COLORS[t], 0.9))
			_text(Vector2(x + 47, 54), str(game.team_score(t)), 32, Color.WHITE, 1, 0)
			if t == me.team:
				_text(Vector2(x + 47, 86), "Ton équipe", 16, Color.WHITE, 1, 5)
		if game.mode == Game.Mode.ZONE:
			var by := game.stakes.holder
			_text(Vector2(c, 90), ["Zone libre", "Zone aux rouges", "Zone aux bleus", "Zone disputée !"][by + 1], 18, Color.WHITE if by < 0 or by > 1 else PlayerModel.TEAM_COLORS[by].lightened(0.4), 1, 6)
	else:
		var list := game.ranking()
		var rank := list.find(me) + 1
		_panel(Rect2(c + 70, 18, 170, 50))
		_text(Vector2(c + 155, 52), "%d%s   %d pts" % [rank, "er" if rank == 1 else "e", me.kills], 24, Ui.ACCENT if rank == 1 else Color.WHITE, 1, 0)


func _draw_feed() -> void:
	var y := 36.0
	for f in _feed:
		var a := clampf(f.t, 0.0, 1.0)
		var middle := "  en pleine tête  " if f.head else "  a gelé  "
		var w := 0.0
		for s: String in [f.killer, middle, f.victim]:
			w += _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var x := size.x - 36 - w - 24
		_panel(Rect2(x, y - 6, w + 24, 34), Color(0.2, 0.45, 0.8, 0.8 * a) if f.mine else Color(Ui.PANEL, 0.7 * a), 9)
		x += 12
		x += _text(Vector2(x, y + 18), f.killer, 20, Color(f.kc.lightened(0.45), a), 0, 0)
		x += _text(Vector2(x, y + 18), middle, 20, Color(1, 1, 1, a * 0.85), 0, 0)
		_text(Vector2(x, y + 18), f.victim, 20, Color(f.vc.lightened(0.45), a), 0, 0)
		y += 40


func _draw_scores(me: Player) -> void:
	var list := game.ranking()
	var teams := game.mode != Game.Mode.SOLO
	var w := 640.0
	var h := 130.0 + list.size() * 36.0
	var x := (size.x - w) * 0.5
	var y := maxf((size.y - h) * 0.45, 84)
	_panel(Rect2(x, y, w, h), Color(Ui.PANEL, 0.92), 20)
	var title := str(game.map.data.name)
	if game.over:
		if teams:
			var gap := game.team_score(0) - game.team_score(1)
			title = "Égalité !" if gap == 0 else ("Les rouges gagnent !" if gap > 0 else "Les bleus gagnent !")
		else:
			title = "%s gagne la partie !" % list[0].nick if list[0] != me else "Tu gagnes la partie !"
	_text(Vector2(size.x * 0.5, y + 48), title, 34, Ui.ACCENT, 1, 0)
	_text(Vector2(x + w - 190, y + 86), "Gelés", 18, Ui.ICE, 1, 0)
	_text(Vector2(x + w - 80, y + 86), "Morts", 18, Ui.ICE, 1, 0)
	if teams:
		list.sort_custom(func(a: Player, b: Player) -> bool: return a.team < b.team if a.team != b.team else a.kills > b.kills)
	for i in list.size():
		var p := list[i]
		var ly := y + 98 + i * 36
		if p == me:
			_panel(Rect2(x + 14, ly, w - 28, 34), Color(1, 1, 1, 0.14), 9)
		draw_circle(Vector2(x + 38, ly + 17), 9, p.color)
		draw_texture_rect(_faces[p.kind], Rect2(x + 54, ly + 1, 32, 32), false)
		_text(Vector2(x + 94, ly + 25), p.nick, 22, Color.WHITE, 0, 0)
		if p.peer == 0:
			_text(Vector2(x + 320, ly + 25), "bot", 17, Color(1, 1, 1, 0.45), 0, 0)
		_text(Vector2(x + w - 190, ly + 25), str(p.kills), 22, Color.WHITE, 1, 0)
		_text(Vector2(x + w - 80, ly + 25), str(p.deaths), 22, Color.WHITE, 1, 0)
	if game.over:
		_text(Vector2(size.x * 0.5, y + h + 40), "Prochaine map dans %d s" % ceili(maxf(game.over_left, 0)), 24, Color.WHITE, 1, 8)
		if not game.is_host():
			game.over_left -= get_process_delta_time()


func _draw_splats() -> void:
	for s in _splats:
		var a: float = clampf(s.t * 1.6, 0.0, 0.85)
		draw_set_transform(s.pos * size + Vector2(0, (1.0 - s.t) * 60.0), s.rot)
		draw_texture_rect(_splat_tex, Rect2(-Vector2.ONE * s.size * 0.5, Vector2.ONE * s.size), false, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


## Givre sur les bords quand le joueur a froid ou presque plus de vie.
func _draw_cold(me: Player) -> void:
	var outside := game.map.outside(me.global_position) > 3.0
	var wet := game.map.in_water(me.global_position)
	var a := 0.55 if outside or wet else clampf((45.0 - me.hp) / 60.0, 0.0, 0.5)
	if game.now < me.slow_until:
		a = maxf(a, 0.4)
	if a <= 0.0:
		return
	var c := Color(0.75, 0.9, 1.0, a)
	var none := Color(c, 0.0)
	var d := size.y * 0.2
	for q: Array in [[Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, d), Vector2(0, d)],
			[Vector2(0, size.y), size, size - Vector2(0, d), Vector2(0, size.y - d)],
			[Vector2.ZERO, Vector2(0, size.y), Vector2(d, size.y), Vector2(d, 0)],
			[Vector2(size.x, 0), size, size - Vector2(d, 0), Vector2(size.x - d, 0)]]:
		draw_polygon(PackedVector2Array(q), PackedColorArray([c, c, none, none]))
	if outside or wet:
		_text(Vector2(size.x * 0.5, size.y * 0.7), "L'eau est glacée, sors vite !" if wet else "Le blizzard te gèle, fais demi-tour !", 30, Color.WHITE, 1, 10)
