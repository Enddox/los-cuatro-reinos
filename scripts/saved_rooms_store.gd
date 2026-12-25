class_name SavedRoomsStore
extends RefCounted

## Versioned, crash-safe local JSON persistence for saved online rooms.

const VERSION := 1
const MAX_ROOMS := 30
const MAX_NAME_LENGTH := 40
const DEFAULT_PATH := "user://saved_rooms.json"


static func _clean_name(raw_name: String, ip: String) -> String:
	var value := raw_name.strip_edges().replace("\n", " ").replace("\t", " ").replace("\r", " ")
	while value.contains("  "):
		value = value.replace("  ", " ")
	if value.length() > MAX_NAME_LENGTH:
		value = value.substr(0, MAX_NAME_LENGTH).strip_edges()
	if value == "":
		value = "Sala %s" % ip
	return value


static func _room(room_name: String, ip: String, port: int, last_used: int) -> Dictionary:
	return {
		"name": _clean_name(room_name, ip),
		"ip": ip,
		"port": port,
		"code": RoomCode.encode(ip, port),
		"last_used": maxi(0, last_used),
	}


static func _sort_rooms(rooms: Array[Dictionary]) -> void:
	rooms.sort_custom(func(first: Dictionary, second: Dictionary) -> bool:
		var first_used := int(first.get("last_used", 0))
		var second_used := int(second.get("last_used", 0))
		if first_used == second_used:
			return String(first.get("name", "")) < String(second.get("name", ""))
		return first_used > second_used
	)


static func _normalize_rooms(rooms: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen: Dictionary = {}
	for room_variant in rooms:
		if room_variant == null:
			continue
		var room: Dictionary = room_variant
		var ip := String(room.get("ip", "")).strip_edges()
		var port := int(room.get("port", 0))
		if not RoomCode.is_valid_ipv4(ip) or port < 1 or port > 65535:
			continue
		var key := "%s:%d" % [ip, port]
		if seen.has(key):
			continue
		seen[key] = true
		result.append(_room(String(room.get("name", "")), ip, port, int(room.get("last_used", 0))))
	_sort_rooms(result)
	if result.size() > MAX_ROOMS:
		result.resize(MAX_ROOMS)
	return result


static func load_rooms(path: String = DEFAULT_PATH) -> Array[Dictionary]:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var text := FileAccess.get_file_as_string(candidate)
		var json := JSON.new()
		if json.parse(text) != OK:
			continue
		var parsed: Variant = json.data
		if parsed is not Dictionary:
			continue
		var dictionary := parsed as Dictionary
		var version := int(dictionary.get("version", 0))
		if version <= 0 or version > VERSION:
			continue
		var rooms_variant: Variant = dictionary.get("rooms", [])
		if rooms_variant is not Array:
			continue
		var raw_rooms: Array[Dictionary] = []
		for entry in (rooms_variant as Array):
			if entry is Dictionary:
				raw_rooms.append(entry as Dictionary)
		return _normalize_rooms(raw_rooms)
	return []


static func save_rooms(rooms: Array[Dictionary], path: String = DEFAULT_PATH) -> Error:
	var payload := {"version": VERSION, "rooms": _normalize_rooms(rooms)}
	var global_path := ProjectSettings.globalize_path(path)
	var global_tmp := ProjectSettings.globalize_path(path + ".tmp")
	var global_bak := ProjectSettings.globalize_path(path + ".bak")
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	if not file.store_string(JSON.stringify(payload, "  ")):
		file.close()
		return ERR_FILE_CANT_WRITE
	file.close()
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(global_bak)
		var backup_error := DirAccess.rename_absolute(global_path, global_bak)
		if backup_error != OK:
			return backup_error
	return DirAccess.rename_absolute(global_tmp, global_path)


static func upsert_room(
		rooms: Array[Dictionary], room_name: String, ip: String, port: int, now: int = -1
) -> Array[Dictionary]:
	if not RoomCode.is_valid_ipv4(ip) or port < 1 or port > 65535:
		return _normalize_rooms(rooms)
	var stamp := now if now >= 0 else int(Time.get_unix_time_from_system())
	var result: Array[Dictionary] = []
	var found := false
	for room_variant in rooms:
		var room: Dictionary = room_variant
		var existing_ip := String(room.get("ip", "")).strip_edges()
		var existing_port := int(room.get("port", 0))
		if existing_ip == ip and existing_port == port:
			found = true
			var previous_name := String(room.get("name", ""))
			var merged_name := room_name if room_name.strip_edges() != "" else previous_name
			result.append(_room(merged_name, ip, port, stamp))
		elif RoomCode.is_valid_ipv4(existing_ip) and existing_port >= 1 and existing_port <= 65535:
			result.append(_room(String(room.get("name", "")), existing_ip, existing_port, int(room.get("last_used", 0))))
	if not found:
		result.append(_room(room_name, ip, port, stamp))
	_sort_rooms(result)
	if result.size() > MAX_ROOMS:
		result.resize(MAX_ROOMS)
	return result


static func remove_room(rooms: Array[Dictionary], ip: String, port: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for room_variant in rooms:
		var room: Dictionary = room_variant
		if String(room.get("ip", "")).strip_edges() == ip and int(room.get("port", 0)) == port:
			continue
		result.append(room.duplicate(true))
	_sort_rooms(result)
	return result


static func touch_room(rooms: Array[Dictionary], ip: String, port: int, now: int = -1) -> Array[Dictionary]:
	var stamp := now if now >= 0 else int(Time.get_unix_time_from_system())
	var result: Array[Dictionary] = []
	var found := false
	for room_variant in rooms:
		var room: Dictionary = room_variant
		var existing_ip := String(room.get("ip", "")).strip_edges()
		var existing_port := int(room.get("port", 0))
		if existing_ip == ip and existing_port == port:
			found = true
			result.append(_room(String(room.get("name", "")), ip, port, stamp))
		else:
			result.append(room.duplicate(true))
	if not found:
		result.append(_room("", ip, port, stamp))
	_sort_rooms(result)
	return result
