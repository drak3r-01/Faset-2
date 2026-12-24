extends Node
## Joue vraiment le jeu puis capture l'écran. Exemple :
## godot res://tests/play.tscn -- map=0 mode=1 wait=6 q=2 out=/tmp/a.png keys=forward,throw [menu=_setup] [join=127.0.0.1] [host=1]


func _ready() -> void:
	var a := {"map": "0", "mode": "0", "wait": "5", "q": "2", "out": "", "keys": "", "yaw": "", "page": "", "fill": "8", "pause": ""}
	for arg in OS.get_cmdline_user_args():
		a[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	Settings.quality = Settings.Quality.LOW  # le jeu tourne vite, la qualité demandée ne sert qu'à la photo
	Settings.show_fps = true
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var opts := {"map": int(a.map), "mode": int(a.mode), "fill": int(a.fill), "level": 1}
	if a.has("duration"):
		opts.duration = float(a.duration)
	main.game.scripted_input = true
	if a.has("host"):
		main._host(opts, false)
	elif a.has("join"):
		Settings.player_name = "Invité"
		main._join(a.join)
	elif a.page == "":
		main._play(opts)
	if a.page != "":
		main.menu.call(a.page) if a.page != "_setup" else main.menu._setup(true)
	for key: String in a.keys.split(",", false):
		Input.action_press(key)
	var game: Game = main.game
	var left := float(a.wait)
	get_viewport().disable_3d = true  # rien à dessiner avant la photo : le rendu logiciel est lent
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
		if game.me and a.yaw != "":
			game.me.yaw = deg_to_rad(float(a.yaw))
		if a.has("aim") and game.me and game.me.alive:  # vise l'ennemi le plus proche
			var best := INF
			for p: Player in game.players.values():
				var d := p.global_position.distance_to(game.me.global_position)
				if p != game.me and p.alive and d < best:
					best = d
					var to := p.eye_pos() - game.me.eye_pos() + Vector3(0, d * d * 0.0036, 0)
					game.me.yaw = atan2(-to.x, -to.z)
					game.me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	if a.has("watch"):  # filme un bot de près
		for p: Player in game.players.values():
			if p != game.me and p.alive:
				var cam := Camera3D.new()
				add_child(cam)
				cam.fov = 45
				cam.look_at_from_position(p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(1.6, 1.7, -3.4), p.global_position + Vector3(0, 1.0, 0))
				main.set_process(false)
				cam.make_current()
				await get_tree().process_frame
				break
	if a.pause != "":
		main.menu.open(true)
	get_viewport().disable_3d = false
	if a.out != "":
		Settings.quality = int(a.q) as Settings.Quality
		Settings.apply()
		get_tree().paused = true
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a.out)
	if game.me:
		var others := 0
		for p: Player in game.players.values():
			others += int(p.peer != 0)
		print("moi=%s vie=%d gelés=%d joueurs=%d humains=%d temps=%.1f map=%s position=%s" % [game.me.nick, game.me.hp, game.me.kills, game.players.size(), others, game.now, game.map.data.name, game.me.global_position])
		for p in game.ranking():
			print("  %s %d/%d vivant=%s %s" % [p.nick, p.kills, p.deaths, p.alive, p.global_position.snapped(Vector3.ONE * 0.1)])
	else:
		print("pas en partie")
	get_tree().quit()
