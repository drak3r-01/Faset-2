extends Node
## Réglages du joueur, enregistrés dans user://settings.cfg, et touches du jeu.

signal changed

enum Quality { LOW, MEDIUM, HIGH, ULTRA }

const PATH := "user://settings.cfg"
const QUALITY_NAMES: Array[String] = ["Basse", "Moyenne", "Élevée", "Ultra"]
## Touches physiques : ZQSD sur un clavier AZERTY, WASD sur un QWERTY, sans réglage.
const KEYS := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN],
	"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "slide": [KEY_SHIFT, KEY_CTRL],
	"reload": [KEY_R], "wall": [KEY_E], "power": [KEY_Q, KEY_F], "scores": [KEY_TAB],
}

var player_name := "Joueur"
var sensitivity := 1.0
var fov := 95.0
var volume := 0.8
var music := 0.5
var quality := Quality.HIGH
var fullscreen := false
var vsync := true
var show_fps := false
var last_ip := ""
var aim_assist := 2  ## voir Aim.LEVELS
var kind := 0  ## classe préférée, voir Kinds
var match_opts := {"map": 0, "mode": 0, "fill": 8, "level": 1}

const SAVED: Array[String] = ["player_name", "sensitivity", "fov", "volume", "music", "quality",
	"fullscreen", "vsync", "show_fps", "last_ip", "match_opts", "aim_assist", "kind"]


func _enter_tree() -> void:
	quality = _guess_quality()
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in SAVED:
			var value: Variant = file.get_value("settings", key, get(key))
			if typeof(value) == typeof(get(key)):
				set(key, value)
	quality = clampi(quality, 0, Quality.ULTRA) as Quality
	aim_assist = clampi(aim_assist, 0, Aim.LEVELS.size() - 1)
	kind = clampi(kind, 0, Kinds.LIST.size() - 1)
	for action: String in KEYS:
		InputMap.add_action(action)
		for code: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)
	for pair: Array in [["throw", MOUSE_BUTTON_LEFT], ["heavy", MOUSE_BUTTON_RIGHT]]:
		InputMap.add_action(pair[0])
		var event := InputEventMouseButton.new()
		event.button_index = pair[1]
		InputMap.action_add_event(pair[0], event)


func save() -> void:
	var file := ConfigFile.new()
	for key in SAVED:
		file.set_value("settings", key, get(key))
	file.save(PATH)
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var current := DisplayServer.window_get_mode()
		if fullscreen != (current == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(mode)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var view := get_viewport()
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if quality <= Quality.MEDIUM else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = [0.6, 0.8, 1.0, 1.0][quality]
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality <= Quality.MEDIUM else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][quality], quality < Quality.HIGH)
	changed.emit()


## Nom de la touche tel qu'il est imprimé sur le clavier du joueur.
func key_label(action: String) -> String:
	var code: Key = KEYS[action][0]
	match code:
		KEY_SPACE: return "Espace"
		KEY_SHIFT: return "Maj"
		KEY_TAB: return "Tab"
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(code)
	return OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(code))


func _guess_quality() -> Quality:
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		return Quality.LOW
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: return Quality.HIGH
		RenderingDevice.DEVICE_TYPE_CPU: return Quality.LOW
	return Quality.MEDIUM
