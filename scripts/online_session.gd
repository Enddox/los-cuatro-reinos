class_name OnlineSession
extends Node

## ENet host/client session for online co-op: authoritative host, RPC lobby and snapshots.

signal lobby_updated(payload: Dictionary)
signal match_started(snapshot: Dictionary)
signal snapshot_received(snapshot: Dictionary)
signal intent_received(peer_id: int, intent: Dictionary)
signal peer_left(peer_id: int)
signal player_reconnected(owner_id: int, peer_id: int)
signal reconnected(owner_id: int, snapshot: Dictionary)
signal connection_failed(reason: String)
signal disconnected_from_server(reason: String)
signal error_message(text: String)

const MAX_CLIENTS := 3
const DEFAULT_PORT := 7777

var is_host: bool = false
var local_id: int = 0
var in_lobby: bool = false
var in_match: bool = false
var lobby_players: Dictionary = {}
var _pending_name: String = ""
var _signals_connected: bool = false
var _client_token: String = ""
var _peer_to_owner: Dictionary = {}
var _owner_to_peer: Dictionary = {}
var _player_tokens: Dictionary = {}
var _disconnected_owners: Dictionary = {}


func is_active() -> bool:
	return in_lobby or in_match


func is_client() -> bool:
	return is_active() and not is_host


func _ensure_signals() -> void:
	if _signals_connected:
		return
	_signals_connected = true
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func reset_state() -> void:
	is_host = false
	local_id = 0
	in_lobby = false
	in_match = false
	lobby_players.clear()
	_pending_name = ""
	_peer_to_owner.clear()
	_owner_to_peer.clear()
	_player_tokens.clear()
	_disconnected_owners.clear()


func host_game(port: int, player_name: String = "Anfitrión") -> Error:
	_ensure_signals()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	is_host = true
	local_id = 1
	in_lobby = true
	in_match = false
	_peer_to_owner.clear()
	_owner_to_peer.clear()
	_player_tokens.clear()
	_disconnected_owners.clear()
	lobby_players = {1: {"id": 1, "name": player_name, "race": 0, "unit_class": 0, "host": true}}
	emit_signal("lobby_updated", lobby_payload())
	return OK


func join_game(ip: String, port: int, player_name: String = "") -> Error:
	_ensure_signals()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return err
	if _client_token == "":
		_client_token = "%d-%d-%d" % [Time.get_ticks_usec(), randi(), OS.get_process_id()]
	multiplayer.multiplayer_peer = peer
	is_host = false
	local_id = 0
	in_lobby = false
	in_match = false
	lobby_players.clear()
	_disconnected_owners.clear()
	_pending_name = player_name
	return OK


func lobby_payload() -> Dictionary:
	var players: Array = []
	var ids := lobby_players.keys()
	ids.sort()
	for id in ids:
		players.append((lobby_players[id] as Dictionary).duplicate())
	return {"players": players}


func _apply_lobby_payload(payload: Dictionary) -> void:
	lobby_players.clear()
	for entry in payload.get("players", []):
		lobby_players[int(entry["id"])] = (entry as Dictionary).duplicate()


func pick_local(race: int, unit_class: int) -> void:
	var race_value := clampi(race, 0, AdventureData.RACES.size() - 1)
	var class_value := int(AdventureData.CLASS_ORDER[clampi(unit_class, 0, AdventureData.CLASS_ORDER.size() - 1)])
	if is_host:
		if not in_lobby or not lobby_players.has(1):
			return
		lobby_players[1]["race"] = race_value
		lobby_players[1]["unit_class"] = class_value
		_broadcast_lobby()
	elif in_lobby:
		rpc_id(1, "_c2s_pick", race_value, class_value)


func send_intent(intent: Dictionary) -> void:
	if is_host:
		emit_signal("intent_received", 1, intent)
	elif in_match:
		rpc_id(1, "_c2s_intent", intent)


func start_match(snapshot: Dictionary) -> void:
	if not is_host or not is_active():
		return
	in_lobby = false
	in_match = true
	_disconnected_owners.clear()
	for id in multiplayer.get_peers():
		_s2c_match_started.rpc_id(id, snapshot)
	emit_signal("match_started", snapshot)


func broadcast_snapshot(snapshot: Dictionary) -> void:
	if not is_host or not in_match:
		return
	for id in multiplayer.get_peers():
		_s2c_snapshot.rpc_id(id, snapshot)


func send_reconnected(peer_id: int, owner_id: int, snapshot: Dictionary) -> void:
	if not is_host or not in_match:
		return
	_s2c_reconnected.rpc_id(peer_id, owner_id, snapshot)


func drop_disconnected_owners(owners: Array) -> void:
	if not is_host:
		return
	for owner_variant in owners:
		var owner_id := int(owner_variant)
		_disconnected_owners.erase(owner_id)
		_player_tokens.erase(owner_id)
		_owner_to_peer.erase(owner_id)
		lobby_players.erase(owner_id)
		for peer_variant in _peer_to_owner.keys():
			if int(_peer_to_owner[peer_variant]) == owner_id:
				_peer_to_owner.erase(peer_variant)


func leave() -> void:
	var peer := multiplayer.multiplayer_peer
	if peer != null:
		peer.close()
	multiplayer.multiplayer_peer = null
	reset_state()


func _broadcast_lobby() -> void:
	if not is_host:
		return
	var payload := lobby_payload()
	for id in multiplayer.get_peers():
		_s2c_lobby.rpc_id(id, payload)
	emit_signal("lobby_updated", payload)


@rpc("any_peer", "call_remote", "reliable")
func _c2s_hello(player_name: String, token: String) -> void:
	if not is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if in_lobby:
		if lobby_players.has(sender):
			return
		var count: int = lobby_players.size()
		if count >= AdventureData.MAX_PLAYERS:
			multiplayer.multiplayer_peer.disconnect_peer(sender)
			return
		var display_name := "Jugador %d" % (count + 1)
		if player_name.strip_edges() != "":
			display_name = player_name.strip_edges()
		lobby_players[sender] = {
			"id": sender,
			"name": display_name,
			"race": count % AdventureData.RACES.size(),
			"unit_class": int(AdventureData.CLASS_ORDER[count % AdventureData.CLASS_ORDER.size()]),
			"host": false,
		}
		_player_tokens[sender] = token
		_peer_to_owner[sender] = sender
		_owner_to_peer[sender] = sender
		_broadcast_lobby()
		return
	if in_match:
		var matched_owner := -1
		if token != "":
			for owner_variant in _disconnected_owners.keys():
				var owner_id := int(owner_variant)
				if String(_player_tokens.get(owner_id, "")) == token:
					matched_owner = owner_id
					break
		if matched_owner < 0:
			multiplayer.multiplayer_peer.disconnect_peer(sender)
			return
		_disconnected_owners.erase(matched_owner)
		_peer_to_owner[sender] = matched_owner
		_owner_to_peer[matched_owner] = sender
		emit_signal("player_reconnected", matched_owner, sender)
		return
	multiplayer.multiplayer_peer.disconnect_peer(sender)


@rpc("any_peer", "call_remote", "reliable")
func _c2s_pick(race: int, unit_class: int) -> void:
	if not is_host or not in_lobby:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not lobby_players.has(sender):
		return
	var entry: Dictionary = lobby_players[sender]
	entry["race"] = clampi(race, 0, AdventureData.RACES.size() - 1)
	if AdventureData.CLASS_ORDER.has(unit_class):
		entry["unit_class"] = unit_class
	_broadcast_lobby()


@rpc("any_peer", "call_remote", "reliable")
func _c2s_intent(intent: Dictionary) -> void:
	if not is_host or not in_match:
		return
	var sender := multiplayer.get_remote_sender_id()
	var logical_owner := int(_peer_to_owner.get(sender, sender))
	emit_signal("intent_received", logical_owner, intent)


@rpc("authority", "call_remote", "reliable")
func _s2c_lobby(payload: Dictionary) -> void:
	_apply_lobby_payload(payload)
	if not in_match:
		in_lobby = true
	emit_signal("lobby_updated", lobby_payload())


@rpc("authority", "call_remote", "reliable")
func _s2c_match_started(snapshot: Dictionary) -> void:
	in_lobby = false
	in_match = true
	emit_signal("match_started", snapshot)


@rpc("authority", "call_remote", "reliable")
func _s2c_snapshot(snapshot: Dictionary) -> void:
	emit_signal("snapshot_received", snapshot)


@rpc("authority", "call_remote", "reliable")
func _s2c_reconnected(owner_id: int, snapshot: Dictionary) -> void:
	in_lobby = false
	in_match = true
	emit_signal("reconnected", owner_id, snapshot)


@rpc("authority", "call_remote", "reliable")
func _s2c_message(text: String) -> void:
	emit_signal("error_message", text)


func _on_peer_connected(_peer_id: int) -> void:
	if not is_host or not is_active():
		return
	# During a match new connections are held until hello: known reconnect tokens resume a
	# paused slot, unknown/late joiners are disconnected by _c2s_hello.


func _on_peer_disconnected(peer_id: int) -> void:
	if not is_host or not is_active():
		return
	var logical_owner := int(_peer_to_owner.get(peer_id, peer_id))
	_peer_to_owner.erase(peer_id)
	if int(_owner_to_peer.get(logical_owner, -1)) == peer_id:
		_owner_to_peer.erase(logical_owner)
	if in_lobby:
		if lobby_players.has(logical_owner):
			lobby_players.erase(logical_owner)
			_player_tokens.erase(logical_owner)
			_broadcast_lobby()
			emit_signal("peer_left", logical_owner)
		return
	if in_match and _player_tokens.has(logical_owner):
		_disconnected_owners[logical_owner] = true
		emit_signal("peer_left", logical_owner)


func _on_connected_to_server() -> void:
	local_id = multiplayer.get_unique_id()
	rpc_id(1, "_c2s_hello", _pending_name, _client_token)


func _on_connection_failed() -> void:
	if not is_active() and local_id == 0:
		return
	multiplayer.multiplayer_peer = null
	reset_state()
	emit_signal("connection_failed", "No se pudo conectar al servidor.")


func _on_server_disconnected() -> void:
	if not is_active():
		return
	multiplayer.multiplayer_peer = null
	reset_state()
	emit_signal("disconnected_from_server", "El anfitrión cerró la partida.")
