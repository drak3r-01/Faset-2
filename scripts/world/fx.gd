class_name Fx
extends Node3D
## Effets : éclats de neige et traces, pris dans des réserves fixes et réutilisés.

const BURSTS := 20
const DECALS := 40
const RINGS := 6

## Enveloppe lumineuse posée sur le décor : zone de givre, zone à tenir.
class Glow extends Node3D:
	var mat: ShaderMaterial

	func tint(color: Color) -> void:
		if mat:
			mat.set_shader_parameter("color", color)

var _bursts: Array[GPUParticles3D] = []
var _decals: Array[Decal] = []
var _rings: Array[MeshInstance3D] = []
var _next_ring := 0
var _next_burst := 0
var _next_decal := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 75.0
	process.initial_velocity_min = 1.5
	process.initial_velocity_max = 6.0
	process.gravity = Vector3(0, -11, 0)
	process.scale_min = 0.35
	process.scale_max = 1.3
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.15
	process.scale_curve = _curve([Vector2(0, 1), Vector2(0.6, 0.8), Vector2(1, 0)])
	for i in BURSTS:
		var p := GPUParticles3D.new()
		p.process_material = process
		p.draw_pass_1 = _quad(0.17, Color(0.97, 0.99, 1.0))
		p.amount = 26
		p.lifetime = 0.75
		p.one_shot = true
		p.explosiveness = 0.95
		p.emitting = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
		add_child(p)
		_bursts.append(p)
	for i in RINGS:
		var r := _shell(SphereMesh.new(), 0.5)
		r.visible = false
		add_child(r)
		_rings.append(r)
	for i in DECALS:
		var d := Decal.new()
		d.texture_albedo = load("res://assets/splat.png")
		d.visible = false
		d.distance_fade_enabled = true
		d.distance_fade_begin = 35.0
		add_child(d)
		_decals.append(d)


func burst(pos: Vector3, normal: Vector3, scale_ := 1.0) -> void:
	if _bursts.is_empty():
		return
	var p := _bursts[_next_burst]
	_next_burst = (_next_burst + 1) % BURSTS
	p.global_transform = Transform3D(_facing(normal).scaled(Vector3.ONE * scale_), pos)
	p.restart()


func splat(pos: Vector3, normal: Vector3, size: float) -> void:
	if _decals.is_empty():
		return
	var d := _decals[_next_decal]
	_next_decal = (_next_decal + 1) % DECALS
	d.size = Vector3(size, 0.5, size)
	d.global_transform = Transform3D(_facing(normal) * Basis(Vector3.UP, randf() * TAU), pos)
	d.visible = true


## Onde de choc qui s'étend jusqu'à `reach` mètres.
func ring(pos: Vector3, reach: float, color: Color) -> void:
	if _rings.is_empty():
		return
	var r := _rings[_next_ring]
	_next_ring = (_next_ring + 1) % RINGS
	var mat: ShaderMaterial = r.material_override
	mat.set_shader_parameter("color", color)
	r.position = pos
	r.visible = true
	var grow := func(k: float) -> void:
		r.scale = Vector3.ONE * lerpf(0.4, reach * 2.0, 1.0 - pow(1.0 - k, 3.0))
		mat.set_shader_parameter("power", 1.0 - k * k)
	grow.call(0.0)
	var tw := r.create_tween()
	tw.tween_method(grow, 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void: r.visible = false)


static func _shell(mesh: Mesh, width: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pulse.gdshader")
	m.set_shader_parameter("noise_tex", load("res://assets/noise.png"))
	m.set_shader_parameter("width", width)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Zone de givre : cristaux au sol, paroi bleutée et flocons.
func frost(reach: float, color: Color) -> Node3D:
	var root := beacon(reach, 2.4)
	root.tint(color)
	if DisplayServer.get_name() == "headless":
		return root
	var d := Decal.new()
	d.texture_albedo = load("res://assets/frost.png")
	d.size = Vector3(reach * 2.0, 4.0, reach * 2.0)
	d.rotation.y = randf() * TAU
	root.add_child(d)
	var pm := _plume(root, Vector3(0, 0.1, 0), 46, 1.6, _quad(0.16, Color(0.8, 0.95, 1.0), true), 1.6)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(reach * 0.7, 0.05, reach * 0.7)
	pm.alpha_curve = _curve([Vector2(0, 0), Vector2(0.2, 1), Vector2(1, 0)])
	root.scale = Vector3.ONE * 0.1
	root.create_tween().tween_property(root, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return root


## Colonne de lumière basse qui dessine un cercle au sol.
func beacon(radius: float, height := 5.0) -> Glow:
	var root := Glow.new()
	if DisplayServer.get_name() == "headless":
		return root
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height + 1.5
	tube.radial_segments = 48
	tube.cap_top = false
	tube.cap_bottom = false
	var mi := _shell(tube, 0.6)
	mi.position.y = height * 0.5 - 0.75
	root.mat = mi.material_override
	root.mat.set_shader_parameter("wall", 1.0)
	root.add_child(mi)
	return root


## Halo flottant autour d'un objet à ramasser.
func halo(color: Color, size: float) -> Node3D:
	var root := Node3D.new()
	if DisplayServer.get_name() == "headless":
		return root
	var pm := _plume(root, Vector3(0, 0.5, 0), 12, 1.4, _quad(0.14, color, true), 1.1)
	pm.emission_sphere_radius = size * 0.5
	pm.alpha_curve = _curve([Vector2(0, 0), Vector2(0.2, 1), Vector2(1, 0)])
	var q := _quad(size * 2.4, Color(color, 0.28), true)
	(q.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position.y = 1.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root


func clear() -> void:
	for d in _decals:
		d.visible = false


## Base dont l'axe Y suit la normale.
static func _facing(normal: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, normal)) if normal.y > -0.99 else Basis(Vector3.RIGHT, PI)


static func _curve(points: Array[Vector2]) -> CurveTexture:
	var c := Curve.new()
	for p in points:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t


static func _quad(size: float, color: Color, additive := false) -> QuadMesh:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if additive else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://assets/flake.png")
	m.albedo_color = color
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = m
	return q


static func _plume(root: Node3D, pos: Vector3, amount: int, life: float, mesh: QuadMesh, up: float) -> ParticleProcessMaterial:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = up * 0.7
	pm.initial_velocity_max = up
	pm.gravity = Vector3(0.25, 0.3, 0.1)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.18
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = mesh
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 90.0
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8))
	root.add_child(p)
	return pm


static func smoke(root: Node3D, pos: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pm := _plume(root, pos, 14, 5.0, _quad(0.8, Color(0.75, 0.78, 0.85, 0.3)), 1.3)
	pm.scale_curve = _curve([Vector2(0, 0.4), Vector2(1, 2.0)])
	pm.alpha_curve = _curve([Vector2(0, 0), Vector2(0.15, 1), Vector2(1, 0)])


static func fire(root: Node3D, pos: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pm := _plume(root, pos, 26, 0.8, _quad(0.6, Color(1.8, 0.65, 0.16, 0.6), true), 1.8)
	pm.scale_curve = _curve([Vector2(0, 1), Vector2(1, 0.1)])


## Ce qui vole dans l'air autour de la caméra : neige, pétales, poussière dorée, lucioles.
## `amount_ratio` règle l'intensité.
static func falling(kind: String, amount: int) -> GPUParticles3D:
	var p := snowfall(amount if kind == "snow" else amount / 5)
	if kind == "snow":
		return p
	var pm: ParticleProcessMaterial = p.process_material
	pm.turbulence_influence_min = 0.08
	pm.turbulence_influence_max = 0.25
	match kind:
		"petals":
			p.draw_pass_1 = _quad(0.1, Color(1.0, 0.66, 0.78, 0.95))
			((p.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_texture = null
			(p.draw_pass_1 as QuadMesh).size = Vector2(0.09, 0.06)
			pm.angle_max = 360.0
			pm.angular_velocity_max = 220.0
			pm.initial_velocity_min = 0.5
			pm.initial_velocity_max = 1.2
		"dust":
			p.draw_pass_1 = _quad(0.04, Color(1.0, 0.8, 0.55, 0.7))
			pm.initial_velocity_min = 0.1
			pm.initial_velocity_max = 0.6
		"sparks":
			p.draw_pass_1 = _quad(0.05, Color(2.4, 1.6, 0.6, 0.9), true)
			pm.direction = Vector3.UP
			pm.initial_velocity_min = 0.1
			pm.initial_velocity_max = 0.5
	return p


static func snowfall(amount: int) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 9, 24)
	pm.direction = Vector3.DOWN
	pm.spread = 10.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.7
	pm.turbulence_noise_scale = 6.0
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.09
	pm.alpha_curve = _curve([Vector2(0, 0), Vector2(0.1, 1), Vector2(0.9, 1), Vector2(1, 0)])
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = _quad(0.055, Color(1, 1, 1, 0.9))
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 70, 120))
	return p


## Neige soulevée par le vent, au ras du sol.
static func spindrift(amount: int) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, 2.5, 28)
	pm.spread = 180.0
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3.ZERO
	pm.angle_max = 360.0
	pm.scale_min = 0.6
	pm.scale_max = 2.0
	pm.alpha_curve = _curve([Vector2(0, 0), Vector2(0.35, 1), Vector2(1, 0)])
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = _quad(3.4, Color(1, 1, 1, 0.1))
	var m: StandardMaterial3D = (p.draw_pass_1 as QuadMesh).material
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.2
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 1.5
	m.distance_fade_max_distance = 6.0
	p.amount = amount
	p.lifetime = 3.0
	p.preprocess = 3.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 40, 120))
	return p


## Gerbe de neige des glissades, attachée au joueur.
static func spray() -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0.8)
	pm.spread = 35.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0, -9, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.6
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.35, 0.05, 0.3)
	pm.alpha_curve = _curve([Vector2(0, 0.8), Vector2(1, 0)])
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = _quad(0.22, Color(0.97, 0.99, 1.0, 0.9))
	p.amount = 40
	p.lifetime = 0.7
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 8, 12))
	return p
