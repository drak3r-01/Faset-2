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


func place(o: Dictionary) -> void:
	_type = str(o.get("type", ""))
	if TYPES.has(_type):
		TYPES[_type].call(o)
	else:
		push_warning("Objet inconnu dans la map : « %s »" % _type)
