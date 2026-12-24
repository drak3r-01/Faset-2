class_name Biome
## Le climat d'une map : sol, végétation, ciel, eau, particules, sons et messages.
## Pour en ajouter un : une entrée dans LIST, puis « "biome": "son_nom" » dans la map.

const SNOW := {
	"snowy": true, "ground": "snow", "low": "", "path": "path", "path_tint": Color(0.93, 0.89, 0.9), "rock_tint": Color.WHITE,
	"fall": "snow", "drift": Color(1, 1, 1), "ambience": "wind", "cold": true, "mist": 1.0, "gravity": 1.0,
	"top": Color(0.13, 0.36, 0.78), "horizon": Color(0.63, 0.79, 0.95), "gold": Color(1.0, 0.74, 0.6), "veil": Color(0.74, 0.8, 0.88),
	"shallow": Color(0.12, 0.6, 0.68), "deep": Color(0.01, 0.17, 0.27),
	"beyond": "Le blizzard te gèle, fais demi-tour !", "wet": "L'eau est glacée, sors vite !",
	# [plante, poids, échelle mini, maxi]
	"trees": [["pine0", 5, 1.0, 2.2], ["pine1", 5, 1.0, 2.2], ["spruce", 5, 1.1, 2.3], ["laden", 4, 1.0, 2.0], ["young", 4, 0.8, 1.6],
		["snag", 0.7, 1.0, 1.7], ["larch", 1.6, 1.0, 1.9], ["birch0", 1, 1.0, 1.6], ["birch1", 1, 1.0, 1.6], ["birch2", 0.7, 1.0, 1.5]],
	"plants": [["grass", 6, 0.55, 1.15], ["bush", 0.5, 0.6, 1.1], ["shrub", 0.9, 0.7, 1.4], ["young", 0.12, 0.22, 0.45]],
	"scatter": [["pebble", 2, 0.06, 0.24], ["mound", 0.7, 0.7, 2.0]],
	"tint": Color(1, 1, 1), "shed": true,
}

const LIST := {
	"snow": {},
	"island": {
		"tones": {"rock": Color(1.95, 1.3, 0.8), "stone": Color(1.5, 1.25, 0.95), "cobble": Color(1.5, 1.25, 0.95), "bark": Color(1.9, 1.5, 1.1)},
		"snowy": false, "ground": "lawn", "low": "sand", "low_top": 1.5, "path": "sand", "path_tint": Color(1, 1, 1), "rock_tint": Color(1.7, 1.2, 0.8),
		"fall": "", "drift": Color(1, 0.95, 0.8), "drift_amount": 0.0, "ambience": "waves", "cold": false, "mist": 0.35,
		"top": Color(0.03, 0.34, 0.86), "horizon": Color(0.56, 0.86, 0.98), "gold": Color(1.0, 0.68, 0.5), "veil": Color(0.8, 0.88, 0.94),
		"shallow": Color(0.1, 0.82, 0.8), "deep": Color(0.0, 0.3, 0.5),
		"beyond": "Un requin rôde par ici, fais demi-tour !", "wet": "",
		"trees": [["palm0", 5, 0.9, 1.5], ["palm1", 5, 0.9, 1.4], ["palm2", 3, 0.8, 1.2], ["broadleaf", 1.5, 0.8, 1.3], ["banana", 3, 0.9, 1.6]],
		"plants": [["grass_green", 5, 0.5, 1.0], ["fern", 2.4, 0.7, 1.4], ["flowers", 1.6, 0.5, 0.95], ["tropic", 1.6, 0.6, 1.2], ["hibiscus", 0.6, 0.7, 1.2]],
		"scatter": [["pebble", 1, 0.06, 0.2]], "tint": Color(1.0, 0.98, 0.9),
	},
	"west": {
		"tones": {"rock": Color(1.85, 0.8, 0.45), "stone": Color(1.6, 1.05, 0.7), "cobble": Color(1.6, 1.05, 0.7), "bark": Color(2.6, 2.1, 1.7)},
		"snowy": false, "ground": "dirt", "low": "", "path": "earth", "path_tint": Color(1.25, 1.02, 0.86), "rock_tint": Color(1.5, 0.82, 0.55), "strata": 1.0,
		"fall": "dust", "drift": Color(0.95, 0.68, 0.45), "drift_amount": 1.3, "ambience": "wind", "cold": false, "mist": 0.7,
		"top": Color(0.1, 0.4, 0.74), "horizon": Color(0.98, 0.8, 0.6), "gold": Color(1.0, 0.56, 0.32), "veil": Color(0.86, 0.6, 0.4),
		"shallow": Color(0.2, 0.55, 0.5), "deep": Color(0.05, 0.2, 0.2),
		"beyond": "La tempête de sable t'étouffe, fais demi-tour !", "wet": "",
		"trees": [["cactus0", 4, 0.8, 1.5], ["cactus1", 3, 0.8, 1.4], ["deadwood", 1.4, 0.7, 1.3], ["agave", 2, 0.8, 1.4]],
		"plants": [["grass_dry", 5, 0.5, 1.0], ["agave", 0.7, 0.4, 0.8], ["scrub", 1.6, 0.5, 1.0]],
		"scatter": [["pebble", 4, 0.06, 0.32]], "tint": Color(1.35, 0.85, 0.62), "sparse": 0.22,
	},
	"japan": {
		"tones": {"rock": Color(1.3, 1.05, 0.72), "stone": Color(1.2, 1.05, 0.85), "cobble": Color(1.2, 1.05, 0.85), "bark": Color(1.3, 1.1, 0.9)},
		"snowy": false, "ground": "lawn", "low": "gravel", "low_top": -100.0, "path": "gravel", "path_tint": Color(1, 0.98, 0.94), "rock_tint": Color(1.3, 1.05, 0.72),
		"fall": "petals", "drift": Color(1, 0.85, 0.92), "drift_amount": 0.0, "ambience": "garden", "cold": false, "mist": 0.8,
		"top": Color(0.2, 0.44, 0.84), "horizon": Color(0.96, 0.84, 0.88), "gold": Color(1.0, 0.66, 0.6), "veil": Color(0.86, 0.8, 0.86),
		"shallow": Color(0.16, 0.5, 0.42), "deep": Color(0.02, 0.16, 0.16),
		"beyond": "La brume des esprits t'égare, fais demi-tour !", "wet": "",
		"trees": [["cherry0", 4, 0.9, 1.5], ["cherry1", 3, 0.9, 1.5], ["maple", 1.8, 0.8, 1.3], ["fir0", 4, 1.0, 2.0], ["fir1", 3, 1.0, 1.9], ["bamboo", 3, 0.9, 1.5], ["broadleaf", 1.5, 0.9, 1.5]],
		"plants": [["grass_green", 5, 0.45, 0.85], ["fern", 1.6, 0.6, 1.1], ["azalea", 1.3, 0.6, 1.2], ["flowers", 0.8, 0.5, 0.8]],
		"scatter": [["pebble", 1.2, 0.06, 0.22]], "tint": Color(0.95, 1, 0.92),
	},
	"fair": {
		"tones": {"rock": Color(1.25, 1.0, 0.8), "stone": Color(1.2, 1.0, 0.85), "cobble": Color(1.2, 1.0, 0.85), "bark": Color(1.4, 1.15, 0.9)},
		"snowy": false, "ground": "lawn", "low": "", "path": "earth", "path_tint": Color(0.92, 0.86, 0.92), "rock_tint": Color(1.25, 1.0, 0.8),
		"fall": "sparks", "drift": Color(1, 0.9, 0.8), "drift_amount": 0.0, "ambience": "fair", "cold": false, "mist": 0.8,
		"top": Color(0.16, 0.24, 0.62), "horizon": Color(0.85, 0.6, 0.75), "gold": Color(1.0, 0.6, 0.45), "veil": Color(0.46, 0.42, 0.62),
		"shallow": Color(0.1, 0.4, 0.5), "deep": Color(0.02, 0.1, 0.2),
		"beyond": "La fête s'arrête ici, fais demi-tour !", "wet": "",
		"trees": [["broadleaf", 5, 1.0, 1.8], ["autumn", 3, 1.0, 1.7], ["fir0", 3, 1.0, 1.9], ["fir1", 2, 1.0, 1.9], ["poplar", 2.5, 1.0, 1.6]],
		"plants": [["grass_green", 5, 0.45, 0.9], ["flowers", 1.0, 0.45, 0.8], ["shrub_green", 0.8, 0.7, 1.2]],
		"scatter": [["pebble", 1, 0.05, 0.16]], "tint": Color(0.9, 0.95, 0.9),
	},
	"moon": {
		"tones": {"rock": Color(1.45, 1.08, 0.92), "stone": Color(1.2, 1.0, 0.95), "cobble": Color(1.2, 1.0, 0.95), "bark": Color(1, 1, 1)},
		"snowy": false, "ground": "moon", "low": "", "path": "moon", "path_tint": Color(0.72, 0.74, 0.82), "rock_tint": Color(1.3, 1.02, 0.9), "gravity": 0.55,
		"fall": "", "drift": Color(0.8, 0.8, 0.9), "drift_amount": 0.0, "ambience": "hum", "cold": false, "mist": 0.0, "space": 1.0,
		"top": Color(0.004, 0.005, 0.012), "horizon": Color(0.012, 0.014, 0.03), "gold": Color(0.02, 0.02, 0.04), "veil": Color(0.02, 0.02, 0.04),
		"shallow": Color(0.12, 0.6, 0.68), "deep": Color(0.01, 0.17, 0.27),
		"beyond": "Ton oxygène s'épuise, fais demi-tour !", "wet": "",
		"trees": [], "plants": [], "scatter": [["pebble", 5, 0.06, 0.4]], "tint": Color(0.95, 0.96, 1.0), "sparse": 0.12,
	},
}

static var current: Dictionary = SNOW


## Le climat devient celui de la map : à appeler avant de construire le décor.
static func use(id: String) -> void:
	current = SNOW.merged(LIST.get(id, {}), true)
	if DisplayServer.get_name() != "headless":
		Mats.retint()
		RenderingServer.global_shader_parameter_set("snow_cover", 1.0 if current.snowy else 0.0)


static func snowy() -> bool:
	return current.snowy


## Tire une plante au hasard, selon les poids : [plante, échelle].
static func pick(list: Array, rng: RandomNumberGenerator) -> Array:
	var sum := 0.0
	for e: Array in list:
		sum += e[1]
	var roll := rng.randf() * sum
	for e: Array in list:
		roll -= e[1]
		if roll <= 0.0:
			return [e[0], rng.randf_range(e[2], e[3])]
	return [list[-1][0], rng.randf_range(list[-1][2], list[-1][3])]
