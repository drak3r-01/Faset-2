extends Node
## Portraits des classes pour les menus : godot res://tests/portraits.tscn [-- full=/tmp/a.png]
## full : planche des cinq personnages en pied, pour contrôle.


func _ready() -> void:
	var full := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("full="):
			full = arg.get_slice("=", 1)
	var view := SubViewport.new()
	view.transparent_bg = full == ""
	view.size = Vector2i(1500, 640) if full else Vector2i(512, 512)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	add_child(view)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.6, 0.8)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.82, 1.0)
	e.ambient_light_energy = 0.75
	env.environment = e
	view.add_child(env)
	for l: Array in [[Vector3(-35, 150, 0), Color(1, 0.94, 0.85), 1.5], [Vector3(-15, -40, 0), Color(0.6, 0.8, 1.0), 0.8]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		sun.shadow_enabled = l[2] > 1.0
		view.add_child(sun)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.fov = 24.0
	for i in Kinds.LIST.size():
		var p := PlayerModel.new()
		p.setup(Kinds.LIST[i].color, i, i)
		view.add_child(p)
		for k in 20:
			p.animate(0.05, 6.0 if full else 0.0, 0.0, true, false, 0.0)
		if full:
			p.position.x = (2 - i) * 1.55
			p.rotation.y = 0.35 if i % 2 else -0.35
			continue
		p.rotation.y = -0.35
		var top := 1.52 * p.scale.y
		cam.look_at_from_position(Vector3(0, top + 0.02, -3.1 * p.scale.y), Vector3(0, top, 0))
		await _save(view, ProjectSettings.globalize_path("res://assets/kind%d.png" % i), 256)
		p.free()
	if full:
		cam.look_at_from_position(Vector3(0, 1.3, -8.6), Vector3(0, 0.95, 0))
		await _save(view, full, 0)
	get_tree().quit()


func _save(view: SubViewport, path: String, side: int) -> void:
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	if side:
		img.resize(side, side, Image.INTERPOLATE_LANCZOS)
	img.save_png(path)
