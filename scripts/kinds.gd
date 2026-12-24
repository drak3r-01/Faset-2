class_name Kinds
## Les classes : caractéristiques, atout permanent et pouvoir. Pour en ajouter une,
## l'inscrire ici, dessiner sa tenue dans PlayerModel et écrire son pouvoir dans Powers.

enum { ELF, YETI, GUNNER, BUILDER, FAIRY }

const LIST: Array[Dictionary] = [
	{"name": "Lutin", "power": "Ruée", "cooldown": 5.0, "hp": 90.0, "speed": 1.08, "jumps": 2, "color": Color("4fd06a"),
		"trait": "Rapide, double saut", "about": "File comme une flèche dans la direction où tu cours."},
	{"name": "Yéti", "power": "Séisme", "cooldown": 11.0, "hp": 145.0, "speed": 0.95, "size": 1.14, "color": Color("7fc4ff"),
		"trait": "Très résistant", "about": "Frappe le sol : blesse et projette tous les ennemis proches."},
	{"name": "Artilleur", "power": "Rafale", "cooldown": 13.0, "hp": 100.0, "heavy": 0.42, "color": Color("ff8a3a"),
		"trait": "Grosses boules deux fois plus vite", "about": "Quelques secondes de tir ultra rapide, sans recharger."},
	{"name": "Bâtisseur", "power": "Sentinelle", "cooldown": 20.0, "hp": 105.0, "wall": 3.5, "ammo": 10, "color": Color("ffd23a"),
		"trait": "Murs deux fois plus souvent, 10 boules", "about": "Pose un bonhomme de neige qui tire tout seul sur les ennemis."},
	{"name": "Fée des glaces", "power": "Givre", "cooldown": 14.0, "hp": 95.0, "chill": 0.9, "color": Color("d58cff"),
		"trait": "Ses boules ralentissent", "about": "Gèle une zone : les ennemis y ralentissent, toi et tes alliés y guérissez."},
]


static func stat(kind: int, key: String, fallback: Variant) -> Variant:
	return LIST[kind].get(key, fallback)
