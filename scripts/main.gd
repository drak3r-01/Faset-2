extends Node
## Point d'entrée : relie le menu, la partie, le réseau et la caméra.

var game := Game.new()
var net := Net.new()
var view := View.new()
var menu := Menu.new()
var hud := Hud.new()

var _orbit := 0.0
var _joining := false


func _ready() -> void:
	Settings.apply()
	game.name = "Game"  # même chemin sur toutes les machines, requis par les RPC
	view.game = game
	hud.game = game
	var layer := CanvasLayer.new()
	for node: Node in [game, net, view, layer]:
		add_child(node)
	layer.add_child(hud)
	layer.add_child(menu)
	view.make_current()

	menu.play.connect(_play)
	menu.host.connect(_host)
	menu.join.connect(_join)
	menu.resume.connect(_resume)
	menu.leave.connect(_leave.bind(""))
	menu.lan_wanted.connect(net.listen)
	net.games_changed.connect(func() -> void: menu.show_lan(net.lan_games))
	game.notice.connect(menu.toast)
	game.finished.connect(func() -> void: _leave(""))
	game.loaded.connect(_on_loaded)
	multiplayer.connected_to_server.connect(func() -> void: game.sv_hello.rpc_id(1, Settings.player_name, Game.VERSION, Settings.kind))
	multiplayer.connection_failed.connect(func() -> void: _leave("Connexion impossible. Vérifie l'adresse et le pare-feu."))
	multiplayer.server_disconnected.connect(func() -> void: _leave("L'hôte a fermé la partie."))
	_demo()


## Fond du menu : une vraie partie entre bots, filmée de haut.
func _demo() -> void:
	game.start({"map": randi() % maxi(MapFile.list().size(), 1), "mode": 0, "fill": 8, "level": 1, "demo": true})
	menu.open()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _play(opts: Dictionary) -> void:
	net.leave()
	game.start(opts)
	_resume()


func _host(opts: Dictionary, internet: bool) -> void:
	net.leave()
	var id := randi()
	var describe := func() -> Dictionary:
		var humans := 0
		for p: Player in game.players.values():
			humans += int(p.peer != 0)
		return {"id": id, "name": Settings.player_name, "map": game.map.data.name if game.map else "", "players": "%d/%d" % [humans, Game.MAX_PLAYERS]}
	if net.host(describe, internet) != OK:
		menu.toast("Impossible d'ouvrir la partie : le port %d est déjà utilisé." % Net.PORT)
		return
	game.start(opts)
	_resume()
	var ips := Net.local_ips()
	menu.toast("Partie ouverte. Adresse : %s" % (ips[0] if not ips.is_empty() else "inconnue"))


func _join(address: String) -> void:
	net.leave()
	if net.join(address) != OK:
		menu.toast("Adresse invalide.")
		return
	game.clear()
	_joining = true
	menu.toast("Connexion à %s…" % address)


func _on_loaded() -> void:
	if _joining:
		_joining = false
		_resume()


func _resume() -> void:
	menu.close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _leave(reason: String) -> void:
	_joining = false
	net.leave()
	_demo.call_deferred()
	if reason != "":
		menu.toast(reason)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo() and game.me:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			menu.open(true)
			if net.public_ip != "":
				menu.toast("Adresse Internet de ta partie : %s" % net.public_ip)
		elif menu.visible:
			Settings.save()
			_resume()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and game.me and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		menu.open(true)


func _process(dt: float) -> void:
	hud.visible = game.me != null
	if game.me:
		view.follow(dt)
	elif game.active:
		_orbit += dt * 0.045
		var r := game.map.terrain.half * 0.62
		var at := Vector3(sin(_orbit) * r.x, 0, cos(_orbit) * r.y)
		at.y = maxf(game.map.terrain.height(at.x, at.z), game.map.terrain.water_level) + 13.0
		view.position = at
		view.look_at(Vector3(0, 2, 0))
		view.fov = 62.0
	Sfx.ambience(0.0 if game.me and not menu.visible else 1.0, (0.25 + game.map.weather.storm * 0.75 if Biome.current.ambience == "wind" else 0.8) if game.active else 0.0)
