extends Node
## Capture d'une map : godot res://tests/shot.tscn -- map=0 t=30 cam=x,y,z look=x,y,z q=2 out=/tmp/a.png


func _ready() -> void:
	var a := {"map": "0", "t": "30", "cam": "0,14,50", "look": "0,3,0", "q": "2", "out": "/tmp/shot.png"}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		a[kv[0]] = kv[1]
	Settings.quality = int(a.q) as Settings.Quality
	Settings.apply()
	var maps := MapFile.list()
	var m := GameMap.new()
	add_child(m)
	var t0 := Time.get_ticks_msec()
	m.build(maps[int(a.map)], false)
	print("construction : %d ms" % (Time.get_ticks_msec() - t0))
	var cam := Camera3D.new()
	cam.fov = 70
	cam.far = 900
	add_child(cam)
	var c: PackedFloat64Array = a.cam.split_floats(",")
	var l: PackedFloat64Array = a.look.split_floats(",")
	var pos := Vector3(c[0], c[1], c[2])
	pos.y += maxf(m.terrain.height(pos.x, pos.z), m.terrain.water_level) if c.size() > 3 else 0.0
	cam.look_at_from_position(pos, Vector3(l[0], l[1], l[2]))
	cam.make_current()
	if a.has("models"):  # galerie de personnages devant la caméra
		for i in 5:
			var p := PlayerModel.new()
			p.setup(PlayerModel.SOLO_COLORS[i], i)
			add_child(p)
			p.position = Vector3(l[0] + (i - 2) * 1.1, 0, l[2])
			p.position.y = m.terrain.height(p.position.x, p.position.z)
			p.rotation.y = PI + 0.5 * (i - 2)
			for k in 20:
				p.animate(0.05, [0.0, 8.0, 12.0, 8.0, 0.0][i], 0.0, i != 3, i == 2, 1.0 if i == 4 else 0.0)
	for i in int(a.get("frames", 12)):
		m.weather.advance(float(a.t) + i * 0.03)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.out)
	print("appels de dessin : %d, triangles : %d" % [
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()
