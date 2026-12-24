class_name Models
## Modèles 3D de models/*.glb (fabriqués par tools/models). Leurs matières portent
## les noms de Mats et reçoivent les mêmes textures peintes, mais dépliées en UV.

## matière : [neige déposée, relief, métal]. Absente = réglages de Mats.
const TUNED := {
	"roof": [0.25, 0.9, 0.0],  # la neige du toit est modelée
	"snow": [0.0, 0.5, 0.0],
	"metal": [1.0, 0.4, 0.55],
	"ice": [0.0, 0.2, 0.0],
	"plaster": [1.0, 0.3, 0.0],
}

const DETAIL_RANGE := 45.0  ## au-delà, les pièces fines (*_detail) ne sont plus dessinées

static var _cache := {}
static var _mats := {}


## Pose un modèle : son maillage sous `parent`, ses volumes solides dans `body`.
static func place(name: String, xf: Transform3D, parent: Node3D, body: PhysicsBody3D = null) -> MeshInstance3D:
	var m := info(name)
	var mi := MeshInstance3D.new()
	mi.mesh = m.mesh
	mi.transform = xf
	parent.add_child(mi)
	if m.detail:
		var d := MeshInstance3D.new()
		d.mesh = m.detail
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.visibility_range_end = DETAIL_RANGE
		mi.add_child(d)
	if body:
		for shape: Shape3D in m.shapes:
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.transform = xf
			body.add_child(cs)
	return mi



## Vrai si `id` est un modèle fourni. Les maps reçues du réseau passent par ici : nom simple seulement.
static func exists(id: String) -> bool:
	return id.is_valid_ascii_identifier() and ResourceLoader.exists("res://models/%s.glb" % id)


## {mesh, detail, shapes, points} : `points` donne les repères du modèle (fumée, lampes...).
static func info(name: String) -> Dictionary:
	var key := name if Biome.snowy() else name + "|"  # hors neige, le modèle perd sa neige et ses glaçons
	if _cache.has(key):
		return _cache[key]
	var out := {"mesh": null, "detail": null, "shapes": [] as Array[Shape3D], "points": {}}
	var scene: Node = (load("res://models/%s.glb" % name) as PackedScene).instantiate()
	for n: Node in scene.find_children("*", "Node3D", true, false):
		if n is MeshInstance3D:
			out["detail" if str(n.name).ends_with("_detail") else "mesh"] = n.mesh
		elif n is CollisionShape3D:
			out.shapes.append(n.shape)
		elif n.get_class() == "Node3D":
			out.points[str(n.name)] = n.position
	scene.free()
	if not Biome.snowy():
		for part: String in ["mesh", "detail"]:
			out[part] = _bare(out[part])
	for mesh: Mesh in [out.mesh, out.detail]:
		for i in mesh.get_surface_count() if mesh else 0:
			mesh.surface_set_material(i, material(mesh.surface_get_material(i).resource_name))
	_cache[key] = out
	return out


static func _bare(mesh: Mesh) -> Mesh:
	if mesh == null:
		return null
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_name not in ["snow", "ice"]:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
			out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(i))
	return out


static func material(id: String) -> Material:
	if id == "glow":
		return Mats.world(id)
	if not _mats.has(id):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/model.gdshader")
		var own: bool = not Mats.WORLD.has(id)  # texture propre à un modèle (rochers)
		var d: Array = Mats.WORLD["rock" if own else id]
		var dir := "res://models/" if own else "res://assets/"
		var tex: String = id if own else d[0]
		if tex != "":
			sm.set_shader_parameter("albedo_tex", load("%s%s.png" % [dir, tex]))
			sm.set_shader_parameter("normal_tex", load("%s%s_n.png" % [dir, tex]))
		sm.set_shader_parameter("noise_tex", load("res://assets/noise.png"))
		var t: Array = TUNED.get(id, [d[3], 1.0 if own else d[4], 0.0])
		sm.set_shader_parameter("rough", d[2])
		sm.set_shader_parameter("snow", t[0])
		sm.set_shader_parameter("bump", t[1])
		sm.set_shader_parameter("metal", t[2])
		sm.set_shader_parameter("ice", d[5])
		sm.set_shader_parameter("lighten", 0.55 if id == "ice" else 0.0)
		sm.set_shader_parameter("tint", Mats.tone("rock" if own else id))
		_mats[id] = sm
	return _mats[id]
