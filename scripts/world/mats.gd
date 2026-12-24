class_name Mats
## Matériaux du décor. Une map les désigne par leur nom.

## nom : [texture, répétition par mètre, rugosité, neige déposée, relief, glace]
const WORLD := {
	"snow": ["snow", 0.2, 0.85, 1.0, 0.4, 0.0],
	"powder": ["snow", 0.2, 0.85, 1.0, 0.4, 0.0],  # neige des bonshommes et des murs, même au soleil
	"ice": ["ice", 0.22, 0.07, 0.35, 0.18, 1.0],
	"lake": ["ice", 0.09, 0.04, 0.25, 0.12, 1.0],
	"wood": ["wood", 0.55, 0.8, 1.0, 0.7, 0.0],
	"floor": ["floor", 0.55, 0.75, 0.0, 0.7, 0.0],  # planches à l'abri : jamais de neige
	"board": ["board", 0.55, 0.8, 0.8, 0.7, 0.0],  # bois clair : prend bien la couleur qu'on lui donne
	"brick": ["brick", 0.4, 0.85, 1.0, 0.7, 0.0],
	"stone": ["stone", 0.36, 0.8, 1.0, 0.8, 0.0],
	"rock": ["rock", 0.17, 0.85, 1.0, 0.8, 0.0],
	"roof": ["roof", 0.32, 0.75, 1.0, 0.8, 0.0],
	"plaster": ["plaster", 0.35, 0.9, 1.0, 0.7, 0.0],
	"metal": ["metal", 0.45, 0.45, 1.0, 0.7, 0.0],
	"cobble": ["cobble", 0.3, 0.85, 1.0, 0.9, 0.0],
	"bark": ["bark", 0.8, 0.9, 0.8, 1.0, 0.0],
	"birch": ["plaster", 1.2, 0.8, 0.7, 0.6, 0.0],
	"thatch": ["thatch", 0.4, 0.95, 1.0, 0.9, 0.0],
	"tile": ["tile", 0.42, 0.55, 1.0, 1.0, 0.0],
	"sand": ["sand", 0.25, 0.95, 1.0, 0.6, 0.0],
	"dirt": ["dirt", 0.2, 0.95, 1.0, 0.6, 0.0],
	"moon": ["moon", 0.14, 0.95, 1.0, 0.9, 0.0],
	"gravel": ["gravel", 0.3, 0.9, 1.0, 0.7, 0.0],
	"lawn": ["lawn", 0.2, 0.95, 1.0, 0.6, 0.0],
	"plain": ["", 0.3, 0.75, 1.0, 0.0, 0.0],
	"clean": ["", 0.3, 0.45, 0.0, 0.0, 0.0],
	"leaf": ["plaster", 0.8, 0.9, 0.7, 0.6, 0.0],
}

const BROWN := Color(0.62, 0.36, 0.2)  ## caisses et ponts hors neige : bois brun sur la planche claire

static var _cache := {}


## Teinte d'une matière dans le climat en cours.
static func tone(id: String) -> Color:
	return Biome.current.get("tones", {}).get(id, Color.WHITE)


## Le climat a changé : les matériaux gardés en mémoire prennent ses teintes.
static func retint() -> void:
	for id: String in _cache:
		if _cache[id] is ShaderMaterial:
			_cache[id].set_shader_parameter("tint", BROWN if id == "board" else tone(id))
	for id: String in Models._mats:
		Models._mats[id].set_shader_parameter("tint", tone(id if WORLD.has(id) else "rock"))


static func world(id: String) -> Material:
	if _cache.has(id):
		return _cache[id]
	var mat: Material
	if id == "glow":
		mat = glow()
	else:
		var d: Array = WORLD[id]
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/world.gdshader")
		if d[0] != "":
			sm.set_shader_parameter("albedo_tex", load("res://assets/%s.png" % d[0]))
			sm.set_shader_parameter("normal_tex", load("res://assets/%s_n.png" % d[0]))
		sm.set_shader_parameter("noise_tex", load("res://assets/noise.png"))
		sm.set_shader_parameter("tiling", d[1])
		sm.set_shader_parameter("rough", d[2])
		sm.set_shader_parameter("snow", d[3])
		sm.set_shader_parameter("bump", d[4])
		sm.set_shader_parameter("ice", d[5])
		sm.set_shader_parameter("lighten", 0.55 if id == "ice" else 0.0)
		mat = sm
	_cache[id] = mat
	if mat is ShaderMaterial:
		mat.set_shader_parameter("tint", BROWN if id == "board" else tone(id))
	return mat


## Lumières visibles (ampoules, fenêtres) : la couleur vient des sommets.
static func glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color(2.6, 2.6, 2.6)
	return m


## Personnages et objets mobiles : couleurs unies avec un léger contour lumineux.
static func toon() -> StandardMaterial3D:
	if not _cache.has("toon"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.8
		m.rim_enabled = true
		m.rim = 0.45
		m.rim_tint = 0.4
		_cache["toon"] = m
	return _cache["toon"]
