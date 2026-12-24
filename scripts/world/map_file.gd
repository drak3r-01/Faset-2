class_name MapFile
## Lecture et contrôle des maps (fichiers .json). Format décrit dans docs/MAPS.md.
## Une map peut venir d'un autre joueur par le réseau : tout y est vérifié.

const MAX_OBJECTS := 3000
const MAX_SHAPES := 200
const MAX_BYTES := 1_000_000


## Maps fournies, puis celles du dossier « maps » à côté du jeu, puis user://maps.
static func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for dir: String in ["res://maps", OS.get_executable_path().get_base_dir().path_join("maps"), "user://maps"]:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		var files := DirAccess.get_files_at(dir)
		files.sort()
		for file in files:
			if file.get_extension() != "json":
				continue
			var data := read(dir.path_join(file))
			if not data.is_empty():
				data["image"] = dir.path_join(file.get_basename() + ".png")
				out.append(data)
	return out


static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		push_warning("Map illisible ou trop grosse : " + path)
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		push_warning("%s, ligne %d : %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	var problem := check(json.data)
	if problem != "":
		push_warning("%s : %s" % [path, problem])
		return {}
	return json.data


## Image de la map (même nom que son fichier, en .png), ou null.
static func picture(data: Dictionary) -> Texture2D:
	var path := str(data.get("image", ""))
	if path.begins_with("res://"):
		return load(path) if ResourceLoader.exists(path) else null
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	return ImageTexture.create_from_image(img) if img else null


## Renvoie "" si la map est valable, sinon le problème en clair.
static func check(data: Variant) -> String:
	if not data is Dictionary:
		return "le fichier doit contenir un objet { ... }"
	if not data.get("name") is String or data.name.is_empty() or data.name.length() > 40:
		return "« name » manque ou dépasse 40 caractères"
	if not data.get("biome", "snow") is String or not Biome.LIST.has(data.get("biome", "snow")):
		return "« biome » inconnu, au choix : " + ", ".join(Biome.LIST.keys())
	for key: String in ["terrain", "water", "sky"]:
		if not data.get(key, {}) is Dictionary:
			return "« %s » doit être un objet { ... }" % key
	for pair: Array in [["objects", MAX_OBJECTS], ["spawns", 64], ["bonus", 32], ["zones", 8]]:
		var problem := _check_list(data.get(pair[0], []), pair[0], pair[1])
		if problem != "":
			return problem
	return _check_list(data.get("terrain", {}).get("shapes", []), "terrain.shapes", MAX_SHAPES)


static func _check_list(items: Variant, key: String, limit: int) -> String:
	if not items is Array:
		return "« %s » doit être une liste [ ... ]" % key
	if items.size() > limit:
		return "« %s » dépasse %d éléments" % [key, limit]
	for i: int in items.size():
		var item: Variant = items[i]
		if not item is Dictionary:
			return "« %s » n°%d doit être un objet { ... }" % [key, i + 1]
		for field: String in item:
			if field in ["pos", "from", "to", "size", "points"]:
				if not item[field] is Array or not _numbers(item[field]):
					return "« %s » n°%d : « %s » doit être une liste de nombres" % [key, i + 1, field]
			elif not (item[field] is String or item[field] is float or item[field] is int or item[field] is bool):
				return "« %s » n°%d : valeur de « %s » inattendue" % [key, i + 1, field]
	return ""


static func _numbers(list: Array) -> bool:
	if list.size() > 64:
		return false
	for v: Variant in list:
		if v is Array:
			if v.size() > 3 or not _numbers(v):
				return false
		elif not (v is float or v is int) or not is_finite(v) or absf(v) > 1000.0:
			return false
	return true


static func vec2(v: Variant, fallback := Vector2.ZERO) -> Vector2:
	if v is Array and v.size() >= 2 and not v[0] is Array:
		return Vector2(v[0], v[-1])
	return fallback


static func vec3(v: Variant, fallback := Vector3.ZERO) -> Vector3:
	if v is Array and v.size() == 3:
		return Vector3(v[0], v[1], v[2])
	if v is Array and v.size() == 2:
		return Vector3(v[0], 0, v[1])
	return fallback
