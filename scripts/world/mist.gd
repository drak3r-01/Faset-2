class_name Mist
extends Node3D
## Mer de brume au bord de la map : des voiles qui défilent l'un devant l'autre, et du
## vrai brouillard volumétrique derrière eux quand la qualité le permet.

const VEILS := [[5.0, 10.0, 0.38], [17.0, 19.0, 0.6], [38.0, 30.0, 0.75], [78.0, 46.0, 0.85]]  # distance, hauteur, opacité

var _mat := ShaderMaterial.new()


func _init(terrain: Terrain) -> void:
	_mat.shader = load("res://shaders/mist.gdshader")
	_mat.set_shader_parameter("noise_tex", load("res://assets/noise.png"))
	add_to_group("mist")
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	const SIDES := 72
	for veil: Array in VEILS:
		var low := PackedVector3Array()
		var length := 0.0
		var along := PackedFloat32Array()
		for i in SIDES + 1:
			var a := TAU * i / SIDES
			var p := Vector3(cos(a) * (terrain.half.x + veil[0]), 0, sin(a) * (terrain.half.y + veil[0]))
			p.y = maxf(terrain.height(p.x, p.z), terrain.water_level) - 1.5
			if i > 0:
				length += Vector2(p.x - low[-1].x, p.z - low[-1].z).length()
			low.append(p)
			along.append(length)
		var turns := roundf(length / 60.0) / length  # la texture se referme sur elle-même
		for i in SIDES:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				v.append(low[i + q.x] + Vector3(0, q.y * veil[1], 0))
				uv.append(Vector2(along[i + q.x] * turns, q.y))
				c.append(Color(veil[2], veil[1] / 60.0, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	var fog := FogVolume.new()
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/edge_fog.gdshader")
	fm.set_shader_parameter("noise_tex", load("res://assets/noise.png"))
	fm.set_shader_parameter("half_size", terrain.half)
	fm.set_shader_parameter("ground", maxf(terrain.water_level, -2.0) if terrain.water_level > -999.0 else 0.0)
	fog.material = fm
	add_child(fog)


## Appelé par la météo : la brume prend la couleur du ciel et épaissit dans la tempête.
func tint(color: Color, strength: float) -> void:
	_mat.set_shader_parameter("color", color)
	_mat.set_shader_parameter("strength", strength)
