class_name Net
extends Node
## Connexion : hébergement, invitation par adresse IP, découverte sur le réseau local.

signal games_changed

const PORT := 27015
const BEACON_PORT := 27016
const TAG := "faset2"

var lan_games := {}  ## ip -> {name, players, max, map, mode, seen}
var public_ip := ""  ## rempli si la box a accepté d'ouvrir le port

var _beacon: PacketPeerUDP
var _targets: PackedStringArray = []
var _listener: PacketPeerUDP
var _clock := 0.0
var _upnp_thread: Thread
var _describe: Callable


## `describe` renvoie les informations annoncées sur le réseau local.
func host(describe: Callable, internet: bool) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, Game.MAX_PLAYERS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	_describe = describe
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_targets = ["255.255.255.255", "127.0.0.1"]
	for ip in local_ips():
		_targets.append(ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + ".255")
	if internet and (_upnp_thread == null or not _upnp_thread.is_alive()):
		if _upnp_thread:
			_upnp_thread.wait_to_finish()
		_upnp_thread = Thread.new()
		_upnp_thread.start(_open_port)
	return OK


func join(address: String) -> Error:
	var ip := address.strip_edges()
	var port := PORT
	if ip.count(":") == 1:
		port = ip.get_slice(":", 1).to_int()
		ip = ip.get_slice(":", 0)
	if ip == "" or port < 1 or port > 65535:
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err == OK:
		multiplayer.multiplayer_peer = peer
	return err


func leave() -> void:
	_beacon = null
	public_ip = ""
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func listen(on: bool) -> void:
	lan_games.clear()
	if _listener:
		_listener.close()
		_listener = null
	if on:
		_listener = PacketPeerUDP.new()
		if _listener.bind(BEACON_PORT) != OK:
			_listener = null


static func local_ips() -> PackedStringArray:
	var out := PackedStringArray()
	for ip in IP.get_local_addresses():
		if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			out.append(ip)
	return out


func _process(dt: float) -> void:
	_clock += dt
	if _beacon and _clock >= 1.0:
		var data := JSON.stringify(_describe.call().merged({"tag": TAG, "v": Game.VERSION})).to_utf8_buffer()
		for ip in _targets:
			_beacon.set_dest_address(ip, BEACON_PORT)
			_beacon.put_packet(data)
	if _listener:
		while _listener.get_available_packet_count() > 0:
			var data: Variant = JSON.parse_string(_listener.get_packet().get_string_from_utf8())
			var ip := _listener.get_packet_ip()
			if data is Dictionary and data.get("tag") == TAG and data.get("v") == float(Game.VERSION):
				var key := str(data.get("id"))  # une même partie peut s'annoncer par plusieurs adresses
				if not lan_games.has(key) or lan_games[key].ip == ip:
					lan_games[key] = {"ip": ip, "name": str(data.get("name")).left(24), "map": str(data.get("map")).left(40),
						"players": str(data.get("players")).left(8), "seen": Time.get_ticks_msec()}
		if _clock >= 1.0:
			for key: String in lan_games.keys():
				if Time.get_ticks_msec() - lan_games[key].seen > 4000:
					lan_games.erase(key)
			games_changed.emit()
	if _clock >= 1.0:
		_clock = 0.0


## Demande à la box d'ouvrir le port (UPnP) pour jouer par Internet. Lent : dans un fil à part.
func _open_port() -> void:
	var upnp := UPNP.new()
	if upnp.discover(1500, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS:
		return
	var gateway := upnp.get_gateway()
	if gateway and gateway.is_valid_gateway() and upnp.add_port_mapping(PORT, PORT, "Faset 2", "UDP", 7200) == UPNP.UPNP_RESULT_SUCCESS:
		_set_public_ip.call_deferred(upnp.query_external_address())


func _set_public_ip(ip: String) -> void:
	public_ip = ip


func _exit_tree() -> void:
	if _upnp_thread and _upnp_thread.is_started():
		_upnp_thread.wait_to_finish()
