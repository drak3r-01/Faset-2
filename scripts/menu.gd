class_name Menu
extends Control
## Menus : accueil, partie, rejoindre, réglages, commandes, pause.

signal play(opts: Dictionary)
signal host(opts: Dictionary, internet: bool)
signal join(address: String)
signal resume
signal leave
signal lan_wanted(on: bool)

var in_match := false

var _title := VBoxContainer.new()
var _panel := PanelContainer.new()
var _box := VBoxContainer.new()
var _toast := Ui.label("", 24, Color.WHITE, 8)
var _lan_box: VBoxContainer
var _maps: Array[Dictionary] = []
var _internet := false
var _toast_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_title.position = Vector2(70, 48)
	_title.add_theme_constant_override("separation", -14)
	_title.add_child(Ui.label("FASET 2", 120, Color.WHITE, 26))
	_title.add_child(Ui.label("Bataille de boules de neige", 34, Ui.ACCENT, 12))
	add_child(_title)
	_panel.add_theme_stylebox_override("panel", Ui.style(Ui.PANEL, 20, 24))
	_panel.position = Vector2(70, 262)
	_panel.custom_minimum_size.x = 440
	add_child(_panel)
	_box.add_theme_constant_override("separation", 12)
	_panel.add_child(_box)
	_toast.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_toast.grow_horizontal = GROW_DIRECTION_BOTH
	_toast.position.y = 130
	add_child(_toast)


func open(pause := false) -> void:
	in_match = pause
	visible = true
	_title.visible = true
	_home()


func close() -> void:
	visible = false
	lan_wanted.emit(false)


func toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(3.5)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)


func _page(title: String, back := true) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_lan_box = null
	lan_wanted.emit(false)
	if title != "":
		_box.add_child(Ui.label(title, 32, Ui.ICE))
	_panel.reset_size.call_deferred()
	if back:
		_add_back.call_deferred()


func _add_back() -> void:
	_box.add_child(Ui.button("Retour", func() -> void:
		Settings.save()
		_home(), false, 22))


func _home() -> void:
	_title.visible = true
	_panel.position = Vector2(70, 262)
	_page("Pause" if in_match else "", false)
	var first: Button
	if in_match:
		first = Ui.button("Reprendre", resume.emit, true)
		_box.add_child(first)
	else:
		first = Ui.button("Jouer contre les bots", _setup.bind(false), true, 30)
		_box.add_child(first)
		_box.add_child(Ui.button("Créer une partie à plusieurs", _setup.bind(true)))
		_box.add_child(Ui.button("Rejoindre une partie", _join_page))
	_box.add_child(Ui.button("Réglages", _settings_page))
	_box.add_child(Ui.button("Commandes", _help_page))
	if in_match:
		_box.add_child(Ui.button("Quitter la partie", leave.emit))
	else:
		_box.add_child(Ui.button("Quitter", get_tree().quit))
	first.grab_focus()


func _setup(multi: bool) -> void:
	_page("Partie à plusieurs" if multi else "Contre les bots", false)
	_title.visible = false
	_panel.position = Vector2(50, 40)
	var o: Dictionary = Settings.match_opts
	_maps = MapFile.list()
	o.map = clampi(o.map, 0, _maps.size() - 1)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	_box.add_child(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)

	var about := Ui.label("", 20, Ui.ICE)
	var pick_map := func(i: int) -> void:
		o.map = i
		about.text = str(_maps[i].get("about", ""))
	left.add_child(_grid(_maps.map(func(m: Dictionary) -> Dictionary:
		return {"text": m.name, "image": MapFile.picture(m)}), o.map, Vector2(190, 112), pick_map))
	left.add_child(about)
	pick_map.call(o.map)

	var power := Ui.label("", 20, Ui.ICE)
	var pick_kind := func(i: int) -> void:
		Settings.kind = i
		var k := Kinds.LIST[i]
		power.text = "%s : %s\nEn permanence : %s. Vie : %d." % [k.power, k.about, k.trait.to_lower(), k.hp]
	left.add_child(_grid(range(Kinds.LIST.size()).map(func(i: int) -> Dictionary:
		return {"text": Kinds.LIST[i].name, "image": load("res://assets/kind%d.png" % i), "color": Kinds.LIST[i].color.darkened(0.45)}), Settings.kind, Vector2(190, 112), pick_kind))
	left.add_child(power)
	pick_kind.call(Settings.kind)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 12)
	columns.add_child(right)
	var mode_tip := Ui.label("", 18, Ui.ICE)
	var pick_mode := func(i: int) -> void:
		o.mode = i
		mode_tip.text = ["Chacun pour soi, le plus de gels gagne.", "Rouges contre bleus, le plus de gels gagne.", "Deux équipes se disputent un cercle lumineux\nqui se déplace : un point par seconde tenue."][i]
	right.add_child(Ui.choice("Mode", Game.MODES, o.mode, pick_mode))
	right.add_child(mode_tip)
	pick_mode.call(clampi(o.mode, 0, Game.MODES.size() - 1))
	var counts: Array = range(1 if multi else 2, Game.MAX_PLAYERS + 1)
	right.add_child(Ui.choice("Joueurs", counts, counts.find(int(o.fill)), func(i: int) -> void: o.fill = counts[i]))
	right.add_child(Ui.choice("Bots", ["Facile", "Normal", "Difficile"], o.level, func(i: int) -> void: o.level = i))
	if multi:
		right.add_child(Ui.choice("Internet", ["Non", "Oui"], int(_internet), func(i: int) -> void: _internet = i == 1))
		right.add_child(Ui.label("« Oui » demande à ta box d'ouvrir\nle port UDP %d. Sur le même\nréseau, laisse « Non »." % Net.PORT, 17, Ui.ICE))
	var go := Ui.button("Lancer", func() -> void:
		Settings.save()
		if multi:
			host.emit(o, _internet)
		else:
			play.emit(o), true, 34)
	right.add_child(go)
	right.add_child(Ui.button("Retour", func() -> void:
		Settings.save()
		_home(), false, 22))
	go.grab_focus()


## Cartes illustrées, cinq par ligne ; `items` : {text, image, color}.
func _grid(items: Array, index: int, card: Vector2, changed: Callable) -> Control:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var group := ButtonGroup.new()
	for i in items.size():
		var b := Ui.card(items[i].text, items[i].image, card, items[i].get("color", Color(0.13, 0.27, 0.48)))
		b.button_group = group
		b.button_pressed = i == index
		b.toggled.connect(func(on: bool) -> void:
			if on:
				Sfx.play("click", 0.7)
				changed.call(i))
		grid.add_child(b)
	if items.size() <= 10:
		return grid
	var scroll := ScrollContainer.new()  # au-delà de deux lignes (maps ajoutées), on fait défiler
	scroll.custom_minimum_size = Vector2(card.x * 5 + 60, (card.y + 36) * 2 + 14)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(grid)
	return scroll


func _join_page() -> void:
	_page("Rejoindre une partie")
	_box.add_child(Ui.field("Ton nom", Settings.player_name, 16, _rename))
	_box.add_child(Ui.label("Parties sur ton réseau", 24, Ui.ACCENT))
	_lan_box = VBoxContainer.new()
	_lan_box.add_theme_constant_override("separation", 8)
	_lan_box.add_child(Ui.label("Recherche en cours…", 20))
	_box.add_child(_lan_box)
	lan_wanted.emit(true)
	_box.add_child(Ui.label("Ou par adresse IP", 24, Ui.ACCENT))
	_box.add_child(Ui.field("Adresse", Settings.last_ip, 40, func(t: String) -> void: Settings.last_ip = t))
	_box.add_child(Ui.button("Se connecter", func() -> void: _connect(Settings.last_ip), true))


func _connect(address: String) -> void:
	Settings.save()
	join.emit(address)


func show_lan(games: Dictionary) -> void:
	if _lan_box == null:
		return
	for c in _lan_box.get_children():
		_lan_box.remove_child(c)
		c.queue_free()
	if games.is_empty():
		_lan_box.add_child(Ui.label("Recherche en cours…", 20))
	for g: Dictionary in games.values():
		_lan_box.add_child(Ui.button("%s   %s   %s" % [g.name, g.map, g.players], _connect.bind(g.ip), false, 20))
	_panel.reset_size.call_deferred()


func _rename(text: String) -> void:
	Settings.player_name = text.strip_edges() if text.strip_edges() != "" else "Joueur"


func _settings_page() -> void:
	_page("Réglages")
	_box.add_child(Ui.field("Ton nom", Settings.player_name, 16, _rename))
	_box.add_child(Ui.choice("Qualité graphique", Settings.QUALITY_NAMES, Settings.quality, func(i: int) -> void:
		Settings.quality = i as Settings.Quality
		Settings.apply()))
	_box.add_child(Ui.choice("Aide à la visée", Aim.LEVELS.map(func(l: Dictionary) -> String: return l.name), Settings.aim_assist, func(i: int) -> void: Settings.aim_assist = i))
	_box.add_child(Ui.slider("Sensibilité", 0.1, 3.0, Settings.sensitivity, "%.2f", func(v: float) -> void: Settings.sensitivity = v))
	_box.add_child(Ui.slider("Champ de vision", 70, 120, Settings.fov, "%d°", func(v: float) -> void: Settings.fov = v))
	_box.add_child(Ui.slider("Volume", 0, 1, Settings.volume, "%.2f", func(v: float) -> void:
		Settings.volume = v
		AudioServer.set_bus_volume_linear(0, v)))
	_box.add_child(Ui.slider("Musique", 0, 1, Settings.music, "%.2f", func(v: float) -> void: Settings.music = v))
	for item: Array in [["Plein écran", "fullscreen"], ["Synchro verticale", "vsync"], ["Afficher les FPS", "show_fps"]]:
		_box.add_child(Ui.choice(item[0], ["Non", "Oui"], int(Settings.get(item[1])), func(i: int) -> void:
			Settings.set(item[1], i == 1)
			Settings.apply()))


func _help_page() -> void:
	_page("Commandes")
	var move := "%s %s %s %s" % [Settings.key_label("forward"), Settings.key_label("left"), Settings.key_label("back"), Settings.key_label("right")]
	for row: Array in [[move, "Se déplacer"], [Settings.key_label("jump"), "Sauter"],
			[Settings.key_label("slide"), "Glisser (en courant) ou se baisser"], ["Clic gauche", "Lancer une boule"],
			["Clic droit maintenu", "Grosse boule : dégâts de zone"], [Settings.key_label("reload"), "Refaire des boules"],
			[Settings.key_label("wall"), "Dresser un mur de neige"],
			["%s ou F" % Settings.key_label("power"), "Pouvoir de ta classe"], ["1 à 5", "Changer de classe"], [Settings.key_label("scores"), "Scores"], ["Échap", "Pause"]]:
		var line := HBoxContainer.new()
		var key := Ui.label(row[0], 22, Ui.ACCENT)
		key.custom_minimum_size.x = 230
		line.add_child(key)
		line.add_child(Ui.label(row[1], 22))
		_box.add_child(line)
	_box.add_child(Ui.label("Vise l'ennemi, pas devant lui : le lancer anticipe sa course.\nGlisse puis saute pour garder ton élan !", 20, Ui.ICE))
