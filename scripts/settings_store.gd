class_name SettingsStore
extends RefCounted

## Versioned, crash-safe JSON persistence for player settings.

const VERSION := 1
const DEFAULT_PATH := "user://settings.json"
const REBINDABLE_ACTIONS: Array[StringName] = [
	&"end_turn", &"flip", &"new_game", &"mute", &"toggle_fullscreen",
]

const DEFAULT_KEYS := {
	"end_turn": 69,
	"flip": 70,
	"new_game": 78,
	"mute": 77,
	"toggle_fullscreen": 4194342,
}


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"audio": {"master": 85.0, "music": 55.0, "sfx": 92.0, "muted": false},
		"video": {"fullscreen": false, "vsync": true},
		"accessibility": {"shake": 100.0, "reduce_flash": false},
		"controls": DEFAULT_KEYS.duplicate(true),
	}


static func normalize(data: Variant) -> Dictionary:
	var result := defaults()
	if data is not Dictionary:
		return result
	var source := data as Dictionary
	var audio: Variant = source.get("audio", {})
	if audio is Dictionary:
		var audio_dict := audio as Dictionary
		result["audio"]["master"] = clampf(float(audio_dict.get("master", 85.0)), 0.0, 100.0)
		result["audio"]["music"] = clampf(float(audio_dict.get("music", 55.0)), 0.0, 100.0)
		result["audio"]["sfx"] = clampf(float(audio_dict.get("sfx", 92.0)), 0.0, 100.0)
		result["audio"]["muted"] = bool(audio_dict.get("muted", false))
	var video: Variant = source.get("video", {})
	if video is Dictionary:
		var video_dict := video as Dictionary
		result["video"]["fullscreen"] = bool(video_dict.get("fullscreen", false))
		result["video"]["vsync"] = bool(video_dict.get("vsync", true))
	var access: Variant = source.get("accessibility", {})
	if access is Dictionary:
		var access_dict := access as Dictionary
		result["accessibility"]["shake"] = clampf(float(access_dict.get("shake", 100.0)), 0.0, 100.0)
		result["accessibility"]["reduce_flash"] = bool(access_dict.get("reduce_flash", false))
	var controls: Variant = source.get("controls", {})
	if controls is Dictionary:
		var controls_dict := controls as Dictionary
		for action in REBINDABLE_ACTIONS:
			var key := String(action)
			var value := int(controls_dict.get(key, int(DEFAULT_KEYS.get(key, 0))))
			if value <= 0:
				value = int(DEFAULT_KEYS.get(key, 0))
			result["controls"][key] = value
	return result


static func load_settings(path: String = DEFAULT_PATH) -> Dictionary:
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
		return normalize(dictionary)
	return defaults()


static func save_settings(data: Dictionary, path: String = DEFAULT_PATH) -> Error:
	var payload := normalize(data)
	payload["version"] = VERSION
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
	var rename_error := DirAccess.rename_absolute(global_tmp, global_path)
	return rename_error
