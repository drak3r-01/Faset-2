class_name Weather
extends Node3D
## Ciel, soleil, brouillard, vent et neige. Tout dépend du temps de partie :
## chaque joueur voit donc la même météo sans qu'elle passe par le réseau.

const DAY_LENGTH := 300.0

var time := 0.0
var storm := 0.0  ## 0 = calme, 1 = tempête
var wind := Vector3.ZERO

var _hours := Vector2(14, 16)
var _storm_range := Vector2(0, 0.6)
var _fog := 1.0
var _aurora := 0.0
var _tint := Color.WHITE
var _path := 28.0  ## hauteur maximale du soleil, en degrés
var _azimuth := 0.0
var _sun := DirectionalLight3D.new()
var _env := Environment.new()
var _sky := ShaderMaterial.new()
var _snow: GPUParticles3D
var _noise := FastNoiseLite.new()
var _headless := DisplayServer.get_name() == "headless"
var _tick := 0
var _flare := Flare.new()
var _drift: GPUParticles3D


func setup(sky: Dictionary, seed_: int) -> void:
	var hours: Variant = sky.get("hours")
	if hours is Array and hours.size() == 2:
		_hours = MapFile.vec2(hours)
	var storm_: Variant = sky.get("storm")
	if storm_ is Array and storm_.size() == 2:
		_storm_range = MapFile.vec2(storm_).clamp(Vector2.ZERO, Vector2.ONE)
	_fog = clampf(float(sky.get("fog", 1.0)), 0.0, 5.0)
	_aurora = clampf(float(sky.get("aurora", 0.0)), 0.0, 1.0)
	_azimuth = deg_to_rad(float(sky.get("azimuth", 0.0)))
	_path = clampf(float(sky.get("sun_height", 28.0)), 5.0, 85.0)
	_tint = Color.from_string(str(sky.get("tint", "")), Color.WHITE)
	_noise.seed = seed_
	_noise.frequency = 0.011
	_noise.fractal_octaves = 2


func _ready() -> void:
	if _headless:
		return
	_sky.shader = load("res://shaders/sky.gdshader")
	_sky.set_shader_parameter("noise_tex", load("res://assets/noise.png"))
	_sky.set_shader_parameter("space", float(Biome.current.get("space", 0.0)))
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	_env.sky = sky
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.fog_enabled = true
	_env.glow_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_bloom = 0.05
	_env.glow_map = load("res://assets/lens.png")
	_env.glow_map_strength = 0.45
	_env.glow_hdr_threshold = 1.15
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.18
	_env.adjustment_contrast = 1.12
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_blend_splits = true
	_sun.light_angular_distance = 0.4
	_sun.shadow_bias = 0.04
	add_child(_sun)
	add_child(_flare)
	Settings.changed.connect(_apply_quality)
	_apply_quality()
	advance(0.0)


func _apply_quality() -> void:
	var q := Settings.quality
	_env.ssao_enabled = q >= Settings.Quality.MEDIUM
	_env.ssao_intensity = 2.4
	_env.ssao_radius = 1.4
	_env.ssil_enabled = q >= Settings.Quality.HIGH
	_env.ssr_enabled = q >= Settings.Quality.HIGH
	_env.ssr_max_steps = 48
	_env.sdfgi_enabled = q >= Settings.Quality.ULTRA
	_env.sdfgi_energy = 0.8
	_env.volumetric_fog_enabled = q >= Settings.Quality.MEDIUM
	_env.volumetric_fog_length = 170.0
	_env.volumetric_fog_detail_spread = 1.6
	_env.volumetric_fog_sky_affect = 0.55
	_env.volumetric_fog_anisotropy = 0.55
	_sun.directional_shadow_max_distance = [45.0, 80.0, 130.0, 180.0][q]
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == Settings.Quality.LOW else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	for old: Node in [_snow, _drift]:
		if old:
			old.queue_free()
	_snow = null
	_drift = null
	if float(Biome.current.get("drift_amount", 1.0)) > 0.0:
		_drift = Fx.spindrift([30, 70, 130, 220][q])
		add_child(_drift)
	if Biome.current.fall != "":
		_snow = Fx.falling(Biome.current.fall, [700, 1800, 4000, 8000][q])
		add_child(_snow)


## Avance la météo à l'instant `t` (secondes depuis le début de la partie).
func advance(t: float) -> void:
	time = t
	var n := clampf(_noise.get_noise_1d(t) * 1.1 + 0.5, 0.0, 1.0)
	storm = lerpf(_storm_range.x, _storm_range.y, smoothstep(0.15, 0.85, n) * smoothstep(5.0, 60.0, t))  # la partie commence par temps clair
	var gust := 0.75 + 0.25 * sin(t * 0.7) + 0.2 * sin(t * 1.9)
	var dir := _azimuth + 0.8 + _noise.get_noise_1d(t * 0.6 + 500.0)
	wind = Vector3(cos(dir), 0, sin(dir)) * lerpf(1.2, 11.0, storm) * gust
	if _headless:
		return
	RenderingServer.global_shader_parameter_set("wind", wind)
	RenderingServer.global_shader_parameter_set("game_time", t)
	var cam := get_viewport().get_camera_3d()
	if cam and _snow:
		# placée au vent et légèrement en avant, pour remplir le champ de vision
		_snow.global_position = cam.global_position + Vector3(0, 5, 0) - wind * 1.4 - cam.global_basis.z * 8.0
	if cam and _drift:
		_drift.global_position = cam.global_position - cam.global_basis.z * Vector3(12, 0, 12) - wind * 1.2
	for fire: OmniLight3D in get_tree().get_nodes_in_group("fires"):
		fire.light_energy = 2.6 + sin(t * 11.0 + fire.position.x) * 0.35 + sin(t * 23.0 + fire.position.z) * 0.25
	_tick += 1
	if _tick % 4 == 1:  # la lumière change lentement : inutile de la recalculer à chaque image
		_light()


func _light() -> void:
	var hour := lerpf(_hours.x, _hours.y, clampf(time / DAY_LENGTH, 0.0, 1.0))
	var elevation := sin((hour - 7.0) / 10.0 * PI) * _path  # lever 7 h, coucher 17 h
	var day := smoothstep(-5.0, 9.0, elevation)
	var gold := smoothstep(-7.0, 1.0, elevation) * (1.0 - smoothstep(3.0, 17.0, elevation))
	var night := 1.0 - day
	var veil := storm * storm  # le ciel ne se bouche vraiment que dans la tempête

	var angle := deg_to_rad(maxf(elevation, 4.0) if elevation > -4.0 else 34.0)
	var az := _azimuth + (hour - 12.0) * 0.12
	var toward := Vector3(sin(az) * cos(angle), sin(angle), cos(az) * cos(angle))
	_sun.basis = Basis.looking_at(-toward)
	var warm := Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.6, 0.32), gold)
	_sun.light_color = Color(0.55, 0.7, 1.0) if elevation <= -4.0 else warm
	var fade := absf(elevation + 4.0) / 3.0  # le soleil s'éteint avant que la lune le remplace
	_sun.light_energy = lerpf(0.75, 2.5, day) * clampf(fade, 0.0, 1.0) * lerpf(1.0, 0.22, veil)
	_sun.light_volumetric_fog_energy = lerpf(1.6, 3.2, gold) * (1.0 - veil * 0.6)
	_flare.toward = toward
	_flare.tint = _sun.light_color
	_flare.strength = lerpf(0.22, 1.0, day) * (1.0 - smoothstep(0.15, 0.6, storm)) * clampf(fade, 0.0, 1.0)

	var b := Biome.current
	var space: float = b.get("space", 0.0)
	var top := Color(0.025, 0.05, 0.14).lerp(b.top as Color, day).lerp((b.top as Color).lerp(Color(0.32, 0.2, 0.42), 0.45) if space < 0.5 else b.top as Color, gold * 0.75)
	var horizon := Color(0.08, 0.13, 0.27).lerp(b.horizon as Color, day).lerp(b.gold, gold * 0.7)
	var grey := Color(0.15, 0.2, 0.32).lerp(b.veil as Color, day)
	top = (top * _tint).lerp(grey * 0.8, veil * 0.9)
	horizon = (horizon * _tint).lerp(grey, veil * 0.9)
	_sky.set_shader_parameter("top_color", top)
	_sky.set_shader_parameter("horizon_color", horizon)
	_sky.set_shader_parameter("glow_color", _sun.light_color * lerpf(0.25, 0.65, day) * (1.0 - veil))
	var dusk := lerpf(0.2, 0.8, day)  # sans soleil, les nuages ne brunissent pas
	_sky.set_shader_parameter("cloud_lit", Color(0.12, 0.16, 0.28).lerp(Color(1, 1, 1), day).lerp(Color(1.0, 0.72, 0.6), gold * dusk))
	_sky.set_shader_parameter("cloud_dark", Color(0.05, 0.07, 0.14).lerp(Color(0.62, 0.7, 0.82), day).lerp(Color(0.5, 0.4, 0.55), gold * dusk))
	_sky.set_shader_parameter("cover", lerpf(0.34, 0.95, storm))
	_sky.set_shader_parameter("night", maxf(night, space))
	_sky.set_shader_parameter("aurora", 1.6 * _aurora * night * (1.0 - veil))
	_sky.set_shader_parameter("t", time)

	_env.ambient_light_color = top.lerp(horizon, 0.5).lerp(Color(0.6, 0.75, 1.0), 0.35)
	_env.ambient_light_color = _env.ambient_light_color.lerp(Color(0.25, 0.95, 0.65), _aurora * night * 0.12 * (1.0 - veil))
	_env.ambient_light_energy = lerpf(0.75, 0.95, day)
	if space > 0.0:  # ombres dures et bleutées, sans air pour diffuser la lumière
		_env.ambient_light_color = Color(0.45, 0.55, 0.85)
		_env.ambient_light_energy = 0.42
	_env.fog_light_color = horizon.lerp(grey, 0.35)
	_env.fog_light_energy = 1.0
	_env.fog_sun_scatter = 0.25 * (1.0 - veil)
	_env.fog_aerial_perspective = 0.55
	_env.fog_sky_affect = lerpf(0.0, 0.7, veil)
	_env.fog_density = (1.0 - space) * _fog * lerpf(0.0009, 0.012, veil)
	_env.volumetric_fog_density = (1.0 - 0.9 * space) * _fog * lerpf(0.002, 0.016, storm)
	_env.volumetric_fog_albedo = Color(0.9, 0.95, 1.0)
	_env.volumetric_fog_ambient_inject = 0.15
	if _snow:
		# la neige suit la tempête ; pétales, poussière et étincelles volent toujours un peu
		_snow.amount_ratio = clampf(storm * 1.25, 0.0, 1.0) if b.snowy else 0.25 + 0.6 * storm
		var pm: ParticleProcessMaterial = _snow.process_material
		pm.gravity = wind * 0.32
	if _drift:
		var amount: float = b.get("drift_amount", 1.0)
		_drift.amount_ratio = clampf((0.25 + storm * 0.9) * amount, 0.0, 1.0)
		var pm: ParticleProcessMaterial = _drift.process_material
		pm.gravity = wind * 1.1
		var dust: StandardMaterial3D = (_drift.draw_pass_1 as QuadMesh).material
		dust.albedo_color = Color(horizon.lerp(b.drift, 0.5), lerpf(0.05, 0.16, storm) * amount)
	for mist: Mist in get_tree().get_nodes_in_group("mist"):
		mist.tint(horizon.lerp(grey, 0.3).lerp(_sun.light_color, 0.12 * day), (0.8 + 0.5 * storm) * float(b.mist) * clampf(0.4 + _fog * 0.6, 0.0, 1.5))
