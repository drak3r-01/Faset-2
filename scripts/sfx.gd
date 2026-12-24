extends Node
## Sons du jeu. Les lecteurs sont réutilisés : aucun nœud créé pendant la partie.

const VOICES_3D := 24
const VOICES_2D := 8

var _streams := {}
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _next_3d := 0
var _next_2d := 0
var _music := AudioStreamPlayer.new()
var _place := "wind"  ## bruit d'ambiance du climat : vent, vagues, jardin...
var _wind := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for id: String in ["throw", "splat", "boom", "hit", "kill", "hurt", "step0", "step1", "step2",
			"jump", "slide", "reload", "wall", "click", "wind", "waves", "garden", "fair", "hum", "music", "dash", "power", "pickup", "frost", "head"]:
		_streams[id] = load("res://assets/%s.wav" % id)
	for i in VOICES_3D:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 9.0
		p.max_distance = 70.0
		add_child(p)
		_pool_3d.append(p)
	for i in VOICES_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool_2d.append(p)
	for id: String in ["music", "wind", "waves", "garden", "fair", "hum"]:
		var stream: AudioStreamWAV = _streams[id]
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	for pair: Array in [[_music, "music"], [_wind, "wind"]]:
		var stream: AudioStreamWAV = _streams[pair[1]]
		pair[0].stream = stream
		pair[0].volume_linear = 0.0
		add_child(pair[0])
		pair[0].play()


func play(id: String, volume := 1.0, pitch := 1.0) -> void:
	var p := _pool_2d[_next_2d]
	_next_2d = (_next_2d + 1) % VOICES_2D
	p.stream = _streams[id]
	p.volume_linear = volume
	p.pitch_scale = pitch
	p.play()


func play_at(id: String, pos: Vector3, volume := 1.0) -> void:
	var p := _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % VOICES_3D
	p.stream = _streams[id]
	p.global_position = pos
	p.volume_linear = volume
	p.pitch_scale = randf_range(0.92, 1.08)
	p.play()


## Musique de menu et bruit du lieu : `music` et `wind` entre 0 et 1.
func ambience(music: float, wind: float) -> void:
	_music.volume_linear = music * Settings.music * 0.6
	if _place != Biome.current.ambience:
		_place = Biome.current.ambience
		_wind.stream = _streams[_place]
		_wind.play()
	_wind.volume_linear = wind * 0.7
