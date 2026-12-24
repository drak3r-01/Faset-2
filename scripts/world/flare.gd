class_name Flare
extends CanvasLayer
## Reflets du soleil dans l'objectif, masqués dès qu'un obstacle passe devant.

var toward := Vector3.UP  ## direction du soleil
var tint := Color.WHITE
var strength := 0.0

var _rect := ColorRect.new()
var _mat := ShaderMaterial.new()
var _seen := 0.0


func _ready() -> void:
	layer = -1
	_mat.shader = load("res://shaders/flare.gdshader")
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var clear := false
	if cam and strength > 0.01 and -cam.global_basis.z.dot(toward) > 0.15:
		var at := cam.unproject_position(cam.global_position + toward * 100.0) / get_viewport().get_visible_rect().size
		_mat.set_shader_parameter("sun", at)
		if at.clamp(Vector2(-0.12, -0.12), Vector2(1.12, 1.12)) == at:
			var ray := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + toward * 300.0, GameMap.WORLD_LAYER)
			clear = cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	_seen = move_toward(_seen, float(clear), dt * 6.0)
	_rect.visible = _seen > 0.01
	if _rect.visible:
		var size := get_viewport().get_visible_rect().size
		_mat.set_shader_parameter("aspect", size.x / size.y)
		_mat.set_shader_parameter("tint", tint)
		_mat.set_shader_parameter("power", _seen * strength)
