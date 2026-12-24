extends Node
## Photo de modèles sur fond neutre : godot res://tests/models.tscn -- show=cabin cam=9,4,10 look=0,2,0 out=/tmp/a.png
## flora=palm0,cherry0 : plantes au lieu de modèles ; biome=island : climat.
## show : noms séparés par des virgules, posés tous les `gap` mètres.


func _ready() -> void:
	var a := {"show": "", "gap": "9", "cam": "9,4,10", "look": "0,2,0", "out": "/tmp/model.png", "sun": "-35,40", "fov": "50"}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		a[kv[0]] = kv[1]
	Biome.use(a.get("biome", "snow"))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.35, 0.55, 0.85)
	sky.sky_horizon_color = Color(0.8, 0.86, 0.93)
	sky.ground_horizon_color = Color(0.8, 0.86, 0.93)
	sky.ground_bottom_color = Color(0.7, 0.78, 0.88)
	e.sky.sky_material = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	var ang: PackedFloat64Array = a.sun.split_floats(",")
	sun.rotation_degrees = Vector3(ang[0], ang[1], 0)
	sun.light_color = Color(1, 0.93, 0.82)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70
	add_child(sun)
	var world := Node3D.new()
	add_child(world)
	if not a.has("noground"):
		var g := MeshInstance3D.new()
		g.mesh = PlaneMesh.new()
		g.mesh.size = Vector2(300, 300)
		g.material_override = Mats.world(Biome.current.ground)
		world.add_child(g)
	var names: PackedStringArray = a.show.split(",", false)
	for i in names.size():
		var mi := Models.place(names[i], Transform3D(Basis(), Vector3((i - (names.size() - 1) * 0.5) * float(a.gap), 0, 0)), world)
		print(names[i], " ", mi.mesh.get_surface_count(), " surfaces, boîte ", mi.get_aabb())
		for p: String in Models.info(names[i]).points:
			if p.begins_with("light"):
				var l := OmniLight3D.new()
				l.position = mi.position + Models.info(names[i]).points[p]
				l.light_color = PropTools.WARM
				l.omni_range = 7.0
				l.light_energy = 1.6
				world.add_child(l)
	var plants: PackedStringArray = a.get("flora", "").split(",", false)
	var flora := Flora.new()
	for i in plants.size():
		flora.add(plants[i] + ("_far" if a.has("far") else ""), Transform3D(Basis(), Vector3((i - (plants.size() - 1) * 0.5) * float(a.gap), 0, 0)))
		print(plants[i], " ", Flora.mesh(plants[i]).get_faces().size() / 3, " triangles, loin ", Flora.mesh(plants[i] + "_far").get_faces().size() / 3)
	flora.commit(world)
	if a.has("lift"):
		Chairlift.build(Vector3(0, 0, 0), Vector3(0, 0, -64), 2, func(_x: float, z: float) -> float: return -z * 0.06, world, null)
	var cam := Camera3D.new()
	cam.fov = float(a.fov)
	add_child(cam)
	var c: PackedFloat64Array = a.cam.split_floats(",")
	var l: PackedFloat64Array = a.look.split_floats(",")
	cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(l[0], l[1], l[2]))
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.out)
	get_tree().quit()
