class_name Props
extends PropsBuildings
## Catalogue des objets posables dans une map. Pour en ajouter un : écrire sa
## fonction dans props_nature, props_decor ou props_buildings, puis l'inscrire ici.
## `o` est l'objet lu dans le fichier de la map.

var TYPES := {
	"box": _box, "cylinder": _cylinder, "bridge": _bridge, "stairs": _stairs, "platform": _platform,
	"wall": _wall, "tower": _tower, "cabin": _cabin, "igloo": _igloo, "fence": _fence,
	"house": _house, "church": _church, "tunnel": _tunnel, "arch": _arch, "container": _container,
	"radar": _radar, "antenna": _antenna, "ship": _ship, "crane": _crane, "ruin": _ruin,
	"pine": _pine, "tree": _tree, "plant": _plant, "birch": _birch, "bush": _bush, "rock": _rock, "cliff": _cliff, "floe": _floe,
	"crystal": _crystal, "logs": _logs, "stump": _stump,
	"snowman": _snowman, "lamp": _lamp, "lights": _lights, "gift": _gift, "candy": _candy,
	"bigtree": _bigtree, "campfire": _campfire, "cable": _cable, "banner": _banner, "crate": _crate,
	"barrel": _barrel, "bench": _bench, "table": _table, "stall": _stall, "fountain": _fountain,
	"well": _well, "sled": _sled, "signpost": _signpost, "nutcracker": _nutcracker, "train": _train,
	"snowmobile": _snowmobile, "tent": _tent, "bunting": _bunting, "skis": _skis, "hay": _hay,
}


## Modèles à partie mobile : [pièce tournante, axe, tours par minute].
const MOVING := {"ferris_wheel": ["ferris_rotor", Vector3.BACK, 1.1], "carousel": ["carousel_top", Vector3.DOWN, 4.0], "windmill": ["windmill_wheel", Vector3.BACK, 14.0]}


## Pièce qui tourne sans fin : décor seul, sans collision. Les nacelles restent droites.
class Spinner extends Node3D:
	var axis: Vector3
	var speed: float
	var cabins: Array[Node3D] = []

	func _process(dt: float) -> void:
		rotate_object_local(axis, speed * dt)
		for c in cabins:
			c.global_basis = (get_parent() as Node3D).global_basis


func place(o: Dictionary) -> void:
	_type = str(o.get("type", ""))
	if TYPES.has(_type):
		TYPES[_type].call(o)
	elif Models.exists(_type):
		_model(o)
	else:
		push_warning("Objet inconnu dans la map : « %s »" % _type)


## Modèle 3D de models/ : ses volumes, ses lampes (light_*), sa fumée et sa partie tournante.
func _model(o: Dictionary) -> void:
	var m := Models.info(_type)
	var low := AABB(Vector3.INF, Vector3.ZERO)
	var tall := 0.0
	var floor_ := INF
	for shape: Shape3D in m.shapes:
		for p: Vector3 in shape.get_faces() if shape is ConcavePolygonShape3D else PackedVector3Array():
			floor_ = minf(floor_, p.y)
			tall = maxf(tall, p.y)
			if p.y < 0.3:  # emprise au sol
				low = low.expand(p) if low.position.is_finite() else AABB(p, Vector3.ZERO)
	var ground := low.position.is_finite()
	# les petits objets épousent la pente, les constructions restent d'aplomb
	var small: bool = ground and tall < 3.6 and maxf(low.size.x, low.size.z) < 5.6 and o.get("pos", []).size() == 2
	var xf := _laid(o, low.size.x * 0.9, low.size.z * 0.9) if small else _frame(o)
	var mi := Models.place(_type, xf, root, solid)
	if ground:
		var c := xf * Transform3D(Basis.IDENTITY, Vector3(low.get_center().x, 0, low.get_center().z))
		_mark(c, low.size.x, low.size.z)
		if low.size.x > 4.0 and low.size.z > 4.0:
			_drift(c, low.size.x, low.size.z)
		var afloat := absf(xf.origin.y - terrain.water_level) < 0.4  # canoë sur l'eau
		if low.size.x < 26.0 and not afloat and not small:
			for x: float in [-0.48, 0.48]:
				for z: float in [-0.48, 0.48]:
					_foot(c, x * low.size.x, floor_, z * low.size.z)
	if DisplayServer.get_name() == "headless":
		return
	for id: String in m.points:
		if id.begins_with("light"):
			var color := Color(0.8, 0.92, 1.0) if Biome.current.has("space") else WARM
			_light(xf * (m.points[id] as Vector3), color, 2.0, 8.0)
		elif id == "smoke":
			Fx.smoke(root, xf * (m.points[id] as Vector3))
	if MOVING.has(_type):
		var d: Array = MOVING[_type]
		var s := Spinner.new()
		s.axis = d[1]
		s.speed = d[2] * TAU / 60.0
		s.position = m.points.spin
		mi.add_child(s)
		Models.place(d[0], Transform3D.IDENTITY, s)
		var arms: Dictionary = Models.info(d[0]).points
		for id: String in arms:
			if id.begins_with("cabin"):
				s.cabins.append(Models.place("ferris_cabin", Transform3D(Basis.IDENTITY, arms[id]), s))
