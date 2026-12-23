class_name Hud
extends Control
## Affichage en partie : viseur, vie, munitions, score, fil des éliminations.

const FEED_TIME := 5.0

var game: Game

var _font: Font = load("res://assets/font.ttf")
var _splat_tex: Texture2D = load("res://assets/splat.png")
var _feed: Array[Dictionary] = []
var _hit := 0.0
var _hit_kill := false
var _arrows: Array[Dictionary] = []
var _splats: Array[Dictionary] = []
var _banner := ""
var _banner_left := 0.0
var _shown_hp := 100.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	game.feed.connect(_on_feed)
	game.hit_landed.connect(_on_hit)
	game.hurt.connect(_on_hurt)
	game.loaded.connect(func() -> void:
		_feed.clear()
		_splats.clear()
		_arrows.clear()
		_banner = game.map.data.name
		_banner_left = 3.0)


func _on_feed(killer: Player, victim: Player, head: bool) -> void:
	_feed.append({"killer": killer.nick if killer else "Le froid", "kc": killer.color if killer else Ui.ICE,
		"victim": victim.nick, "vc": victim.color, "head": head, "t": FEED_TIME,
		"mine": game.me != null and (killer == game.me or victim == game.me)})
	if _feed.size() > 5:
		_feed.pop_front()
	if killer and killer == game.me:
		_banner = "%s transformé en bonhomme de neige !" % victim.nick
		_banner_left = 1.8


func _on_hit(_damage: float, killed: bool) -> void:
	_hit = 1.0
	_hit_kill = killed


func _on_hurt(from: Vector3) -> void:
	if from != Vector3.ZERO:
		_arrows.append({"from": from, "t": 1.0})
	for i in 2:
		_splats.append({"pos": Vector2(randf_range(0.05, 0.95), randf_range(0.05, 0.95)), "size": randf_range(150, 340), "rot": randf() * TAU, "t": 1.0})
	if _splats.size() > 8:
		_splats = _splats.slice(-8)


func _process(dt: float) -> void:
	_hit = move_toward(_hit, 0.0, dt * 4.0)
	_banner_left -= dt
	for list: Array in [_feed, _arrows, _splats]:
		var rate := 1.0 if list != _splats else 0.7
		for i in range(list.size() - 1, -1, -1):
			list[i].t -= dt * rate
			if list[i].t <= 0.0:
				list.remove_at(i)
	if game.me:
		_shown_hp = lerpf(_shown_hp, game.me.hp, 1.0 - exp(-dt * 14.0))
	queue_redraw()


func _draw() -> void:
	if not game.active:
		return
	var me := game.me
	if me:
		_draw_splats()
		if me.alive:
			_draw_cold(me)
			_draw_cross(me)
			_draw_status(me)
		elif not game.over:
			_text(Vector2(size.x * 0.5, size.y * 0.42), "Congelé !", 64, Ui.ICE, 1, 16)
			_text(Vector2(size.x * 0.5, size.y * 0.42 + 46), "Retour dans %d…" % ceili(maxf(me.respawn_in, 0.0)), 28, Color.WHITE, 1, 10)
			me.respawn_in -= get_process_delta_time() if not game.is_host() else 0.0
		_draw_top(me)
		_draw_feed()
		if _banner_left > 0.0 and not game.over:
			_text(Vector2(size.x * 0.5, size.y * 0.27), _banner, 32, Color(Color.WHITE, clampf(_banner_left * 2.0, 0, 1)), 1, 10)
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
	var gap := 6.0 + clampf(Vector2(me.motion.x, me.motion.z).length() * 0.5, 0, 8)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + d * (gap - 1), c + d * (gap + 10), Color(Ui.INK, 0.7), 5)
		draw_line(c + d * gap, c + d * (gap + 9), Color.WHITE, 2.5)
	draw_circle(c, 2.5, Color(Ui.INK, 0.7))
	draw_circle(c, 1.6, Color.WHITE)
	if me.charge > 0.0:
		draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * me.charge, 40, Ui.ACCENT if me.charge < 1.0 else Color("ff6a3a"), 5, true)
	if me.reload_left > 0.0:
		draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * (1.0 - me.reload_left / Player.RELOAD_TIME), 40, Ui.ICE, 5, true)
	if _hit > 0.0:
		var hc := Color("ff5040") if _hit_kill else Color.WHITE
		hc.a = _hit
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * (10 + 5 * _hit), c + d * (20 + 7 * _hit), hc, 3.5, true)
	for a in _arrows:
		var to: Vector3 = a.from - me.global_position
		var angle := -(atan2(-to.x, -to.z) - me.yaw)
		draw_arc(c, 110, angle - PI / 2 - 0.28, angle - PI / 2 + 0.28, 20, Color(1, 0.35, 0.28, a.t), 9, true)


func _draw_status(me: Player) -> void:
	var y := size.y - 92
	# vie
	_panel(Rect2(36, y, 330, 58))
	var k := clampf(_shown_hp / 100.0, 0, 1)
	var col := Color("58d68d").lerp(Color("ff4d4d"), 1.0 - smoothstep(0.25, 0.7, k))
	if k > 0.03:
		_panel(Rect2(46, y + 10, 310 * k, 38), col, 9)
	_text(Vector2(60, y + 39), str(ceili(me.hp)), 30)
	# boules de neige
	var right := size.x - 36
	var w := Player.AMMO * 30.0 + 26
	_panel(Rect2(right - w, y, w, 58))
	for i in Player.AMMO:
		var p := Vector2(right - w + 28 + i * 30, y + 29)
		if i < me.ammo:
			draw_circle(p, 11, Color(0.72, 0.84, 1.0))
			draw_circle(p - Vector2(1.5, 2), 9, Color.WHITE)
		else:
			draw_circle(p, 9, Color(1, 1, 1, 0.13))
	# mur
	var ready_ := 1.0 - me.wall_left / Player.WALL_PAUSE
	var wx := right - w - 86
	_panel(Rect2(wx, y, 72, 58), Color(0.2, 0.5, 0.85, 0.85) if ready_ >= 1.0 else Ui.PANEL)
	for q: Vector2 in [Vector2(0, 0), Vector2(18, 0), Vector2(-9, 12), Vector2(9, 12), Vector2(27, 12)]:
		draw_rect(Rect2(wx + 18 + q.x, y + 10 + q.y, 16, 10), Color(1, 1, 1, 1.0 if ready_ >= 1.0 else 0.35))
	if ready_ < 1.0:
		_text(Vector2(wx + 36, y + 51), str(ceili(me.wall_left)), 18, Color.WHITE, 1, 5)
	else:
		_text(Vector2(wx + 36, y + 51), Settings.key_label("wall"), 18, Ui.ACCENT, 1, 5)


func _draw_top(me: Player) -> void:
	var left := maxf(float(game.opts.get("duration", Game.DURATION)) - game.now, 0.0)
	var c := size.x * 0.5
	_panel(Rect2(c - 62, 18, 124, 50))
	_text(Vector2(c, 54), "%d:%02d" % [int(left) / 60, int(left) % 60], 32, Color("ff6a5a") if left < 20 else Color.WHITE, 1, 0)
	if game.mode == Game.Mode.TEAMS:
		for t in 2:
			var x := c + (-132 if t == 0 else 68)
			_panel(Rect2(x, 18, 64, 50), Color(PlayerModel.TEAM_COLORS[t], 0.9))
			_text(Vector2(x + 32, 54), str(game.team_score(t)), 32, Color.WHITE, 1, 0)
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
	var w := 640.0
	var h := 130.0 + list.size() * 36.0
	var x := (size.x - w) * 0.5
	var y := maxf((size.y - h) * 0.45, 84)
	_panel(Rect2(x, y, w, h), Color(Ui.PANEL, 0.92), 20)
	var title := str(game.map.data.name)
	if game.over:
		if game.mode == Game.Mode.TEAMS:
			var gap := game.team_score(0) - game.team_score(1)
			title = "Égalité !" if gap == 0 else ("Les rouges gagnent !" if gap > 0 else "Les bleus gagnent !")
		else:
			title = "%s gagne la partie !" % list[0].nick if list[0] != me else "Tu gagnes la partie !"
	_text(Vector2(size.x * 0.5, y + 48), title, 34, Ui.ACCENT, 1, 0)
	_text(Vector2(x + w - 190, y + 86), "Gelés", 18, Ui.ICE, 1, 0)
	_text(Vector2(x + w - 80, y + 86), "Morts", 18, Ui.ICE, 1, 0)
	if game.mode == Game.Mode.TEAMS:
		list.sort_custom(func(a: Player, b: Player) -> bool: return a.team < b.team if a.team != b.team else a.kills > b.kills)
	for i in list.size():
		var p := list[i]
		var ly := y + 98 + i * 36
		if p == me:
			_panel(Rect2(x + 14, ly, w - 28, 34), Color(1, 1, 1, 0.14), 9)
		draw_circle(Vector2(x + 38, ly + 17), 9, p.color)
		_text(Vector2(x + 62, ly + 25), p.nick, 22, Color.WHITE, 0, 0)
		if p.peer == 0:
			_text(Vector2(x + 300, ly + 25), "bot", 17, Color(1, 1, 1, 0.45), 0, 0)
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
