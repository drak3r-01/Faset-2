extends Node
## Tests sans affichage : godot --headless res://tests/run.tscn [-- map=2]
## Pour chaque map : validité, chemins entre points d'apparition, vraie partie de bots.

const SECONDS := 60.0
const SPEED := 6.0

var _failures := 0
var _game: Game
var _travel := 0.0
var _worst := 0.0
var _ticks := 0


func _physics_process(dt: float) -> void:
	if _game == null or not _game.playing():
		return
	_ticks += 1
	for p: Player in _game.players.values():
		_travel += p.motion.length() * dt if p.alive else 0.0
		_worst = maxf(_worst, _game.map.outside(p.global_position))


func _ready() -> void:
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = int(60 * SPEED)  # garde un pas de 1/60 s
	Engine.max_physics_steps_per_frame = 60
	var only := -1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("map="):
			only = arg.get_slice("=", 1).to_int()
	_test_file_checks()
	var maps := MapFile.list()
	_check(maps.size() >= 10, "au moins 10 maps valides (%d)" % maps.size())
	for i in maps.size():
		if only < 0 or i == only:
			await _test_map(i, maps[i].name)
	print("ÉCHECS : %d" % _failures if _failures else "TOUT EST BON")
	get_tree().quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  ÉCHEC ") + what)
	if not ok:
		_failures += 1


func _test_file_checks() -> void:
	print("Contrôle des fichiers de map")
	_check(MapFile.check({"name": "A"}) == "", "une map minimale est acceptée")
	for bad: Variant in [[], {}, {"name": 3}, {"name": "A", "objects": 1}, {"name": "A", "objects": [3]}, {"name": "A", "sky": []},
			{"name": "A", "objects": [{"type": "box", "pos": ["x", 1]}]}, {"name": "A", "objects": [{"pos": [1e9, 0]}]},
			{"name": "A", "objects": [{"type": "box", "size": 4}]}, {"name": "A", "terrain": {"shapes": [{"points": 1}]}}]:
		_check(MapFile.check(bad) != "", "refusée : %s" % JSON.stringify(bad))


func _ray(map: GameMap, from: Vector3, to: Vector3) -> Dictionary:
	return map.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, GameMap.WORLD_LAYER))


## Rien ne flotte, et chaque escalier ou pont débouche sur un sol dégagé.
func _test_anchors(map: GameMap) -> void:
	var bad := 0
	for foot in map.feet:
		var p: Vector3 = foot[1]
		var ground := map.terrain.height(p.x, p.z)
		if map.terrain.frozen:
			ground = maxf(ground, map.terrain.water_level)
		if p.y > ground + 0.02 and _ray(map, p + Vector3(0, 0.3, 0), p - Vector3(0, 0.3, 0)).is_empty():
			print("    flotte : %s en %s (%.1f m)" % [foot[0], p, p.y - ground])
			bad += 1
	for l in map.landings:
		var p: Vector3 = l[1] + l[2] * 0.9
		var ground := _ray(map, p + Vector3(0, 0.9, 0), p - Vector3(0, 0.8, 0))
		var wall := _ray(map, l[1] + Vector3(0, 1.0, 0), l[1] + l[2] * 1.4 + Vector3(0, 1.0, 0))
		if ground.is_empty() or not wall.is_empty():
			print("    %s en %s : %s" % [l[0], l[1], "bute sur un mur" if ground else "ne mène nulle part"])
			bad += 1
	_check(bad == 0, "%d appuis et %d débouchés contrôlés" % [map.feet.size(), map.landings.size()])


func _test_map(index: int, title: String) -> void:
	print(title)
	var game := Game.new()
	add_child(game)
	var t0 := Time.get_ticks_msec()
	game.start({"map": index, "mode": index % 3, "fill": 10, "level": 1, "demo": true})
	print("  chargement : %d ms" % (Time.get_ticks_msec() - t0))
	var map := game.map
	_check(map.walk_points.size() >= 40, "zones accessibles aux bots (%d points)" % map.walk_points.size())
	var low := INF
	var high := -INF
	for p in map.walk_points:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	await get_tree().physics_frame  # les volumes solides sont prêts pour les rayons
	_test_anchors(map)
	_check(high - low > 5.0, "plusieurs niveaux (%.1f m de dénivelé)" % (high - low))
	var from: Vector3 = map.spawns[0].pos
	for s in map.spawns:
		var path := NavigationServer3D.map_get_path(map.nav, from, s.pos, true)
		if path.is_empty() or path[-1].distance_to(s.pos) > 1.6 or map.outside(s.pos) > -1.0:
			_check(false, "point d'apparition isolé en %s" % s.pos)
	for spot: Array in map.bonuses.map(func(b: Dictionary) -> Array: return [b.kind, b.pos]) + Array(map.zones).map(func(z: Vector3) -> Array: return ["zone", z]):
		var path := NavigationServer3D.map_get_path(map.nav, from, spot[1], true)
		if path.is_empty() or path[-1].distance_to(spot[1]) > (3.0 if spot[0] == "zone" else 1.8):
			_check(false, "%s hors d'atteinte en %s (arrêt en %s)" % [spot[0], spot[1], path[-1] if path else "aucun chemin"])
	_check(MapFile.picture(MapFile.list()[index]) != null, "image pour le menu")
	var kills := [0]
	var frozen := [0]
	game.feed.connect(func(k: Player, _v: Player, _h: bool) -> void:
		if k: kills[0] += 1
		else: frozen[0] += 1)
	for p: Player in game.players.values():
		if not p.model.is_visible_in_tree():
			_check(false, "%s est visible" % p.nick)
	_game = game
	_travel = 0.0
	_worst = 0.0
	_ticks = 0
	while game.now < SECONDS:
		await get_tree().process_frame
	_game = null
	var speed := _travel / 10.0 / SECONDS
	_check(kills[0] >= 5, "%d éliminations en %d s" % [kills[0], int(SECONDS)])
	_check(frozen[0] <= kills[0] / 3 + 1, "morts de froid : %d" % frozen[0])
	_check(speed > 3.0, "les bots bougent (%.1f m/s en moyenne)" % speed)
	_check(_worst < 25.0, "personne ne sort du décor")
	print("  %d pas de physique en %.1f s de calcul" % [_ticks, (Time.get_ticks_msec() - t0) / 1000.0])
	game.clear()
	game.free()
