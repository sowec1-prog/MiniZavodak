extends Node
class_name NetworkColorLobby

signal session_status_changed(message: String, connected: bool, host: bool)
signal roster_changed(roster: Array)
signal race_started(laps: int, field_size: int, seed_value: int, roster: Array)

const VehicleCatalog = preload("res://scripts/vehicle_catalog.gd")

var is_host: bool = false
var session_connected: bool = false
var roster: Array = []
var _profiles: Dictionary = {}
var _local_name: String = "Hráč"
var _local_vehicle_id: String = "racecar"
var _local_paint_color: Color = Color("#e34843")

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func update_local_profile(display_name: String, vehicle_id: String, paint_color: Color) -> void:
	_local_name = display_name.strip_edges()
	if _local_name.is_empty():
		_local_name = "Hráč"
	_local_vehicle_id = vehicle_id if VehicleCatalog.ids().has(vehicle_id) else "racecar"
	_local_paint_color = paint_color
	if is_host and session_connected:
		_profiles[1] = _make_profile(1)
		_broadcast_roster()
	elif session_connected and multiplayer.get_unique_id() != 1:
		rpc_id(1, "_rpc_submit_profile", _make_profile(multiplayer.get_unique_id()))

func host_server(port: int) -> int:
	close_session(false)
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_server(port, 9)
	if result != OK:
		_emit_status("Nelze otevřít UDP port %d (chyba %d)." % [port, result], false, false)
		return result
	multiplayer.multiplayer_peer = peer
	is_host = true
	session_connected = true
	_profiles.clear()
	_profiles[1] = _make_profile(1)
	_broadcast_roster()
	_emit_status("Host běží na UDP portu %d." % port, true, true)
	return OK

func join_server(address: String, port: int) -> int:
	close_session(false)
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(address.strip_edges(), port)
	if result != OK:
		_emit_status("Nelze zahájit připojení (chyba %d)." % result, false, false)
		return result
	multiplayer.multiplayer_peer = peer
	is_host = false
	session_connected = false
	roster.clear()
	_emit_status("Připojuji se k %s:%d…" % [address, port], false, false)
	return OK

func close_session(emit_status: bool = true) -> void:
	var peer = multiplayer.multiplayer_peer
	if peer != null:
		peer.close()
		multiplayer.multiplayer_peer = null
	is_host = false
	session_connected = false
	_profiles.clear()
	roster.clear()
	roster_changed.emit([])
	if emit_status:
		_emit_status("Odpojeno.", false, false)

func start_network_race(laps: int, field_size: int, seed_value: int) -> bool:
	if not is_host or not session_connected:
		return false
	var shared_roster := _build_roster()
	var safe_field_size := clampi(field_size, maxi(6, shared_roster.size()), 10)
	race_started.emit(laps, safe_field_size, seed_value, shared_roster)
	rpc("_rpc_start_race", laps, safe_field_size, seed_value, shared_roster)
	return true

func get_local_peer_id() -> int:
	if multiplayer.multiplayer_peer == null:
		return 1
	return multiplayer.get_unique_id()

func get_roster() -> Array:
	return roster.duplicate(true)

func _make_profile(peer_id: int) -> Dictionary:
	return {
		"peer_id": peer_id,
		"display_name": _local_name,
		"vehicle_id": _local_vehicle_id,
		"paint_color": _local_paint_color.to_html(false),
	}

func _normalize_profile(profile: Dictionary, peer_id: int) -> Dictionary:
	var vehicle_id := str(profile.get("vehicle_id", "racecar"))
	if not VehicleCatalog.ids().has(vehicle_id):
		vehicle_id = "racecar"
	var display_name := str(profile.get("display_name", "Hráč %d" % peer_id)).strip_edges()
	if display_name.is_empty():
		display_name = "Hráč %d" % peer_id
	var fallback_color: Color = VehicleCatalog.get_spec(vehicle_id).get("color", Color("#e34843"))
	var paint_color := Color.from_string(str(profile.get("paint_color", "")), fallback_color)
	return {
		"peer_id": peer_id,
		"display_name": display_name.substr(0, 24),
		"vehicle_id": vehicle_id,
		"paint_color": paint_color.to_html(false),
	}

func _build_roster() -> Array:
	var peer_ids: Array = _profiles.keys()
	peer_ids.sort()
	var result: Array = []
	for peer_id in peer_ids:
		result.append(_profiles[peer_id].duplicate(true))
	return result

func _broadcast_roster() -> void:
	if not is_host:
		return
	roster = _build_roster()
	roster_changed.emit(roster.duplicate(true))
	if multiplayer.multiplayer_peer != null:
		rpc("_rpc_receive_roster", roster)

func _emit_status(message: String, connected: bool, host: bool) -> void:
	session_status_changed.emit(message, connected, host)

func _on_peer_connected(peer_id: int) -> void:
	if not is_host:
		return
	rpc_id(peer_id, "_rpc_receive_roster", _build_roster())

func _on_peer_disconnected(peer_id: int) -> void:
	if not is_host:
		return
	_profiles.erase(peer_id)
	_broadcast_roster()

func _on_connected_to_server() -> void:
	session_connected = true
	is_host = false
	_emit_status("Připojeno k hostiteli.", true, false)
	rpc_id(1, "_rpc_submit_profile", _make_profile(multiplayer.get_unique_id()))

func _on_connection_failed() -> void:
	session_connected = false
	_emit_status("Připojení se nezdařilo.", false, false)

func _on_server_disconnected() -> void:
	session_connected = false
	is_host = false
	roster.clear()
	roster_changed.emit([])
	_emit_status("Hostitel se odpojil.", false, false)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit_profile(profile: Dictionary) -> void:
	if not is_host or not session_connected:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if peer_id <= 1:
		return
	_profiles[peer_id] = _normalize_profile(profile, peer_id)
	_broadcast_roster()

@rpc("authority", "call_remote", "reliable")
func _rpc_receive_roster(profiles: Array) -> void:
	if is_host:
		return
	roster = profiles.duplicate(true)
	roster_changed.emit(roster.duplicate(true))

@rpc("authority", "call_remote", "reliable")
func _rpc_start_race(laps: int, field_size: int, seed_value: int, profiles: Array) -> void:
	if is_host:
		return
	roster = profiles.duplicate(true)
	roster_changed.emit(roster.duplicate(true))
	race_started.emit(laps, field_size, seed_value, roster.duplicate(true))
