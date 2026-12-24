class_name TacticsMain
extends Control

## PVP flow, clicks, HUD and overlays for Los Cuatro Reinos. No AI.

enum Screen { MENU, GAME }
enum Phase { NONE, MOVING, TARGETING }

const TEAM_LABELS: Array[String] = ["Azul", "Rojo"]
const REALM_NAMES: Array[String] = ["Reino del Alba", "Reino del Ocaso"]
const TEAM_COLORS: Array[Color] = [GameStyle.TEAM_BLUE, GameStyle.TEAM_RED]

const MUSIC_STREAM: AudioStream = preload("res://assets/audio/theme.wav")
const UI_CLICK_STREAM: AudioStream = preload("res://assets/audio/ui_click.wav")
const SELECT_STREAM: AudioStream = preload("res://assets/audio/select.wav")
const MOVE_STREAM: AudioStream = preload("res://assets/audio/move.wav")
const ARROW_STREAM: AudioStream = preload("res://assets/audio/arrow.wav")
const HIT_STREAM: AudioStream = preload("res://assets/audio/hit.wav")
const DEFEAT_STREAM: AudioStream = preload("res://assets/audio/defeat.wav")
const TURN_STREAM: AudioStream = preload("res://assets/audio/turn.wav")
const VICTORY_STREAM: AudioStream = preload("res://assets/audio/victory.wav")

const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"
const MUSIC_BUS_LINEAR := 0.30
const MUSIC_BUS_DUCKED_LINEAR := 0.14
const SFX_BUS_LINEAR := 0.85
const MUSIC_DUCK_FACTOR := 0.46
const RESERVED_KEYS: Array[int] = [
	KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_TAB,
]
const AUTO_END_DELAY := 0.45
const REBIND_LABELS := {
	&"end_turn": "Fin del turno",
	&"flip": "Girar tablero",
	&"new_game": "Nueva partida",
	&"mute": "Silenciar audio",
	&"toggle_fullscreen": "Pantalla completa",
}

@onready var board_view: TacticsBoardView = $BoardView

var settings_path: String = SettingsStore.DEFAULT_PATH
var game := TacticsGame.new()
var screen: Screen = Screen.MENU
var phase: Phase = Phase.NONE
var selected_unit: TacticsUnit = null
var reachable_tiles: Array[int] = []
var attack_targets_by_square: Dictionary = {}
var attack_targets: Array[TacticsUnit] = []
var log_lines: Array[String] = []
var _flipped: bool = false

var _status_label: Label
var _mode_label: Label
var _info_title: Label
var _info_body: Label
var _log_label: Label

var _end_turn_button: Button
var _flip_button: Button
var _restart_button: Button
var _menu_button: Button

var _menu_layer: ColorRect
var _menu_play_button: Button
var _menu_settings_button: Button
var _menu_hint_label: Label
var _pause_layer: ColorRect
var _pause_resume_button: Button
var _pause_settings_button: Button
var _result_layer: ColorRect
var _result_title: Label
var _result_subtitle: Label
var _result_new_button: Button

var _hint_secondary: Label
var _hint_tertiary: Label
var _turn_banner: Label
var _banner_tween: Tween = null
var _auto_end_timer: Timer
var _auto_end_pending: bool = false
var _audio_muted: bool = false
var _quitting: bool = false
var _sfx_rng := RandomNumberGenerator.new()
var _settings: Dictionary = {}
var _settings_dirty: bool = false
var _settings_save_timer: Timer = null
var _music_ducked: bool = false
var _settings_layer: ColorRect
var _settings_prev_focus: Control = null
var _settings_tab: int = 0
var _settings_tab_buttons: Array[Button] = []
var _settings_tab_panels: Array[Control] = []
var _settings_sliders: Dictionary = {}
var _settings_value_labels: Dictionary = {}
var _settings_toggles: Dictionary = {}
var _settings_key_buttons: Dictionary = {}
var _rebind_status_label: Label
var _rebind_action: StringName = &""
var _music_player: AudioStreamPlayer
var _ui_click_player: AudioStreamPlayer
var _select_player: AudioStreamPlayer
var _move_player: AudioStreamPlayer
var _arrow_player: AudioStreamPlayer
var _hit_player: AudioStreamPlayer
var _defeat_player: AudioStreamPlayer
var _turn_player: AudioStreamPlayer
var _victory_player: AudioStreamPlayer
var _audio_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	get_tree().auto_accept_quit = false
	_sfx_rng.seed = 20261222
	_load_settings()
	_apply_keybindings()
	_build_hud()
	_build_turn_banner()
	_setup_audio()
	_build_menu_overlay()
	_build_pause_overlay()
	_build_result_overlay()
	_build_settings_overlay()
	_setup_settings_save_timer()
	_setup_auto_end_timer()
	_apply_accessibility_settings()
	_apply_video_settings()
	board_view.square_clicked.connect(_on_board_square_clicked)
	_show_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_game()


func _quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	_cancel_auto_end()
	_flush_settings_save()
	_clear_turn_banner()
	for player in _audio_players:
		if player != null:
			player.stop()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()


func _exit_tree() -> void:
	_flush_settings_save()
	for player in _audio_players:
		if player != null:
			player.stop()
			player.stream = null
	_audio_players.clear()


func _load_settings() -> void:
	_settings = SettingsStore.load_settings(settings_path)
	_audio_muted = bool(_settings["audio"]["muted"])


func _save_settings() -> void:
	if _settings.is_empty():
		return
	var error: Error = SettingsStore.save_settings(_settings, settings_path)
	_settings_dirty = false
	if error != OK:
		push_warning("No se pudo guardar %s: %s" % [settings_path, error_string(error)])


func _settings_are_dirty() -> bool:
	return _settings_dirty


func _mark_settings_dirty() -> void:
	_settings_dirty = true
	if _settings_save_timer == null:
		return
	if _settings_save_timer.is_stopped():
		_settings_save_timer.start()
	else:
		_settings_save_timer.start()


func _flush_settings_save() -> void:
	if _settings_dirty:
		_save_settings()


func _setup_settings_save_timer() -> void:
	_settings_save_timer = Timer.new()
	_settings_save_timer.one_shot = true
	_settings_save_timer.wait_time = 0.25
	_settings_save_timer.timeout.connect(_flush_settings_save)
	add_child(_settings_save_timer)


func _setup_auto_end_timer() -> void:
	_auto_end_timer = Timer.new()
	_auto_end_timer.one_shot = true
	_auto_end_timer.wait_time = AUTO_END_DELAY
	_auto_end_timer.timeout.connect(_complete_auto_end_turn)
	add_child(_auto_end_timer)


func _apply_audio_settings() -> void:
	var master_index := AudioServer.get_bus_index(&"Master")
	if master_index != -1:
		var master_gain := pow(clampf(float(_settings["audio"]["master"]) / 100.0, 0.0, 1.0), 2.0)
		AudioServer.set_bus_mute(master_index, master_gain <= 0.0)
		AudioServer.set_bus_volume_linear(master_index, maxf(master_gain, 0.0001))
	var music_index := AudioServer.get_bus_index(MUSIC_BUS)
	if music_index != -1:
		var music_gain := pow(clampf(float(_settings["audio"]["music"]) / 100.0, 0.0, 1.0), 2.0)
		if _music_ducked:
			music_gain *= MUSIC_DUCK_FACTOR
		AudioServer.set_bus_mute(music_index, _audio_muted or music_gain <= 0.0)
		AudioServer.set_bus_volume_linear(music_index, maxf(music_gain, 0.0001))
	var sfx_index := AudioServer.get_bus_index(SFX_BUS)
	if sfx_index != -1:
		var sfx_gain := pow(clampf(float(_settings["audio"]["sfx"]) / 100.0, 0.0, 1.0), 2.0)
		AudioServer.set_bus_mute(sfx_index, _audio_muted or sfx_gain <= 0.0)
		AudioServer.set_bus_volume_linear(sfx_index, maxf(sfx_gain, 0.0001))
	_update_hint_labels()


func _apply_accessibility_settings() -> void:
	if board_view == null:
		return
	board_view.shake_strength = clampf(float(_settings["accessibility"]["shake"]) / 100.0, 0.0, 1.0)
	board_view.reduce_flash = bool(_settings["accessibility"]["reduce_flash"])


func _apply_video_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if bool(_settings["video"]["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if bool(_settings["video"]["vsync"]) else DisplayServer.VSYNC_DISABLED
	)


func _settings_key(action: StringName) -> int:
	var controls: Dictionary = _settings.get("controls", {})
	return int(controls.get(String(action), int(SettingsStore.DEFAULT_KEYS.get(String(action), 0))))


func _key_label(keycode: int) -> String:
	var label := OS.get_keycode_string(keycode)
	return label if not label.is_empty() else "?"


func _apply_keybindings() -> void:
	for action in SettingsStore.REBINDABLE_ACTIONS:
		_bind_action_key(action, _settings_key(action))


func _bind_action_key(action: StringName, keycode: int) -> void:
	if keycode <= 0:
		return
	var updated := false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			key_event.physical_keycode = keycode
			key_event.keycode = 0
			key_event.unicode = 0
			updated = true
			break
	if not updated:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = keycode
		InputMap.action_add_event(action, key_event)


func _assign_rebind(action: StringName, new_key: int) -> bool:
	if RESERVED_KEYS.has(new_key):
		_rebind_status_label.text = "Tecla reservada para menús. Elige otra."
		return false
	var controls: Dictionary = _settings["controls"]
	var old_key := _settings_key(action)
	if new_key == old_key:
		_rebind_status_label.text = "%s: %s (sin cambios)" % [REBIND_LABELS[action], _key_label(new_key)]
		return true
	for other in SettingsStore.REBINDABLE_ACTIONS:
		if other == action:
			continue
		if _settings_key(other) == new_key:
			controls[String(other)] = old_key
			_bind_action_key(other, old_key)
			break
	controls[String(action)] = new_key
	_bind_action_key(action, new_key)
	_rebind_status_label.text = "%s: %s" % [REBIND_LABELS[action], _key_label(new_key)]
	_refresh_settings_controls()
	_update_hint_labels()
	_save_settings()
	return true


func _reset_settings_defaults() -> void:
	_settings = SettingsStore.defaults()
	_audio_muted = bool(_settings["audio"]["muted"])
	_rebind_action = &""
	_apply_keybindings()
	_apply_audio_settings()
	_apply_accessibility_settings()
	_apply_video_settings()
	_refresh_settings_controls()
	_rebind_status_label.text = "Ajustes restablecidos."
	_update_hint_labels()
	_save_settings()


func _make_hud_panel(panel_position: Vector2, panel_size: Vector2, margin_h: int = 12, margin_v: int = 10) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = panel_position
	panel.size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_theme_stylebox_override("panel", GameStyle.panel_style())
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", margin_h)
	margin.add_theme_constant_override("margin_right", margin_h)
	margin.add_theme_constant_override("margin_top", margin_v)
	margin.add_theme_constant_override("margin_bottom", margin_v)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)
	return vbox


func _build_hud() -> void:
	# Top-left status HUD.
	var status_box := _make_hud_panel(Vector2(16, 16), Vector2(360, 116), 14, 10)
	var header_row := HBoxContainer.new()
	status_box.add_child(header_row)
	var brand := GameStyle.make_label("LOS CUATRO REINOS", 22, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.title_font())
	header_row.add_child(brand)
	var brand_spacer := Control.new()
	brand_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(brand_spacer)
	var tag := GameStyle.make_label("PVP", 11, GameStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font())
	header_row.add_child(tag)

	_status_label = GameStyle.make_label("Turno de Azul", 26, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font())
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size = Vector2(0, 32)
	status_box.add_child(_status_label)

	_mode_label = GameStyle.make_label("PVP LOCAL · TURNO 1", 13, GameStyle.TEXT_MUTED)
	_mode_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_mode_label)

	# Action bar.
	var action_box := _make_hud_panel(Vector2(16, 140), Vector2(360, 56), 8, 8)
	action_box.add_theme_constant_override("separation", 0)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	action_box.add_child(action_row)

	_end_turn_button = GameStyle.make_button("FIN TURNO", true, 0.0, 12, 36.0)
	_end_turn_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_turn_button.size_flags_stretch_ratio = 1.5
	_end_turn_button.tooltip_text = "Terminar el turno del equipo actual (E)"
	_end_turn_button.pressed.connect(_on_end_turn_pressed)
	action_row.add_child(_end_turn_button)

	_flip_button = GameStyle.make_button("GIRAR", false, 0.0, 12, 36.0)
	_flip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flip_button.tooltip_text = "Girar la vista del tablero (F)"
	_flip_button.pressed.connect(_on_flip_pressed)
	action_row.add_child(_flip_button)

	_restart_button = GameStyle.make_button("REINICIAR", false, 0.0, 12, 36.0)
	_restart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restart_button.tooltip_text = "Reiniciar la partida (N)"
	_restart_button.pressed.connect(_on_restart_pressed)
	action_row.add_child(_restart_button)

	_menu_button = GameStyle.make_button("MENÚ", false, 0.0, 12, 36.0)
	_menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_button.tooltip_text = "Pausa (Esc)"
	_menu_button.pressed.connect(_open_pause)
	action_row.add_child(_menu_button)

	# Top-right info card (classes or selected unit).
	var info_box := _make_hud_panel(Vector2(1004, 16), Vector2(260, 236), 14, 12)
	info_box.add_theme_constant_override("separation", 6)
	_info_title = GameStyle.make_label("CLASES", 14, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font())
	info_box.add_child(_info_title)
	_info_body = GameStyle.make_label("", 13, GameStyle.TEXT)
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_box.add_child(_info_body)

	# Bottom-right battle log.
	var log_box := _make_hud_panel(Vector2(1004, 426), Vector2(260, 268), 12, 10)
	log_box.add_theme_constant_override("separation", 6)
	var log_title := GameStyle.make_label("REGISTRO", 14, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font())
	log_box.add_child(log_title)
	var log_panel := PanelContainer.new()
	log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	log_panel.add_theme_stylebox_override("panel", GameStyle.inset_style(8, 8))
	log_box.add_child(log_panel)
	_log_label = GameStyle.make_label("", 13, GameStyle.TEXT_MUTED)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.add_child(_log_label)

	# Bottom-left controls reminder.
	var hint_box := _make_hud_panel(Vector2(16, 616), Vector2(360, 88), 12, 8)
	hint_box.add_theme_constant_override("separation", 1)
	var hint_primary := GameStyle.make_label("CLIC: elige unidad y casilla azul o enemigo rojo", 13, GameStyle.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.body_font(false, true))
	hint_box.add_child(hint_primary)
	_hint_secondary = GameStyle.make_label("Esc: esperar / cancelar / pausa  ·  E: fin del turno", 12, GameStyle.TEXT_DIM)
	hint_box.add_child(_hint_secondary)
	_hint_tertiary = GameStyle.make_label("N: reiniciar  ·  F: girar  ·  M: sonido  ·  F11: pantalla completa", 12, GameStyle.TEXT_DIM)
	hint_box.add_child(_hint_tertiary)


func _build_turn_banner() -> void:
	_turn_banner = GameStyle.make_label("", 50, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	_turn_banner.position = Vector2(140, 262)
	_turn_banner.size = Vector2(1000, 96)
	_turn_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_turn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_banner.add_theme_constant_override("outline_size", 10)
	_turn_banner.add_theme_color_override("font_outline_color", Color(0.02, 0.012, 0.02, 0.95))
	var ribbon := Panel.new()
	ribbon.name = "Ribbon"
	ribbon.show_behind_parent = true
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ribbon.add_theme_stylebox_override("panel", GameStyle.ribbon_style())
	ribbon.position = Vector2(170.0, 0.0)
	ribbon.size = Vector2(660.0, 96.0)
	_turn_banner.add_child(ribbon)
	_turn_banner.modulate.a = 0.0
	add_child(_turn_banner)


func _show_turn_banner(team: int) -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_turn_banner.text = "TURNO DEL ALBA" if team == TacticsGame.Team.BLUE else "TURNO DEL OCASO"
	_turn_banner.add_theme_color_override("font_color", TEAM_COLORS[team].lightened(0.18))
	_turn_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_banner_tween = create_tween()
	_banner_tween.set_ignore_time_scale(true)
	_banner_tween.tween_property(_turn_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_interval(0.5)
	_banner_tween.tween_property(_turn_banner, "modulate:a", 0.0, 0.3)


func _clear_turn_banner() -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	if _turn_banner != null:
		_turn_banner.modulate.a = 0.0


func _ensure_bus(bus_name: StringName, volume_linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
	AudioServer.set_bus_volume_linear(index, volume_linear)


func _configure_music_loop() -> void:
	var wav := MUSIC_STREAM as AudioStreamWAV
	if wav == null:
		return
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = int(round(wav.get_length() * wav.mix_rate))


func _setup_audio() -> void:
	_ensure_bus(MUSIC_BUS, MUSIC_BUS_LINEAR)
	_ensure_bus(SFX_BUS, SFX_BUS_LINEAR)
	_configure_music_loop()
	_music_player = _create_audio_player("Music", MUSIC_STREAM, MUSIC_BUS)
	_ui_click_player = _create_audio_player("UiClick", UI_CLICK_STREAM, SFX_BUS, 4)
	_select_player = _create_audio_player("Select", SELECT_STREAM, SFX_BUS, 3)
	_move_player = _create_audio_player("Move", MOVE_STREAM, SFX_BUS, 3)
	_arrow_player = _create_audio_player("Arrow", ARROW_STREAM, SFX_BUS, 3)
	_hit_player = _create_audio_player("Hit", HIT_STREAM, SFX_BUS, 4)
	_defeat_player = _create_audio_player("Defeat", DEFEAT_STREAM, SFX_BUS)
	_turn_player = _create_audio_player("Turn", TURN_STREAM, SFX_BUS)
	_victory_player = _create_audio_player("Victory", VICTORY_STREAM, SFX_BUS)
	_apply_audio_settings()


func _create_audio_player(node_name: String, stream: AudioStream, bus: StringName, polyphony: int = 2) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.stream = stream
	player.bus = bus
	player.max_polyphony = polyphony
	add_child(player)
	_audio_players.append(player)
	return player


func _play_sfx(player: AudioStreamPlayer, pitch_variation: float = 0.035) -> void:
	if player == null or _audio_muted:
		return
	player.pitch_scale = 1.0 + _sfx_rng.randf_range(-pitch_variation, pitch_variation)
	player.play()


func _play_music() -> void:
	if _music_player == null:
		return
	if not _music_player.playing:
		_music_player.play()


func _duck_music(ducked: bool) -> void:
	_music_ducked = ducked
	_apply_audio_settings()


func _toggle_audio_muted() -> void:
	_set_audio_muted(not _audio_muted)


func _set_audio_muted(muted: bool) -> void:
	_audio_muted = muted
	_settings["audio"]["muted"] = muted
	_apply_audio_settings()
	_refresh_settings_controls()
	_save_settings()
	if not muted:
		_play_sfx(_ui_click_player, 0.02)


func _update_hint_labels() -> void:
	var end_key := _key_label(_settings_key(&"end_turn"))
	var new_key := _key_label(_settings_key(&"new_game"))
	var flip_key := _key_label(_settings_key(&"flip"))
	var mute_key := _key_label(_settings_key(&"mute"))
	var full_key := _key_label(_settings_key(&"toggle_fullscreen"))
	if _hint_secondary != null:
		_hint_secondary.text = "Esc: esperar / cancelar / pausa  ·  %s: fin del turno" % end_key
	if _hint_tertiary != null:
		var mute_verb := "activar sonido" if _audio_muted else "silenciar"
		_hint_tertiary.text = "%s: reiniciar  ·  %s: girar  ·  %s: %s  ·  %s: pantalla" % [new_key, flip_key, mute_key, mute_verb, full_key]
	if _menu_hint_label != null:
		_menu_hint_label.text = (
			"Clic para mover y atacar  ·  Esc pausa/cancelar  ·  %s fin del turno\n" % end_key
			+ "%s reiniciar  ·  %s girar  ·  %s sonido  ·  F11 pantalla completa\n" % [new_key, flip_key, mute_key]
			+ "Esc en este menú cierra el juego"
		)


func _create_overlay(panel_width: float) -> Dictionary:
	var layer := ColorRect.new()
	layer.color = Color(0.02, 0.012, 0.018, 0.88)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.visible = false
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_width, 0)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_theme_stylebox_override("panel", GameStyle.panel_style())
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	return {"layer": layer, "vbox": vbox}


func _build_menu_overlay() -> void:
	var built := _create_overlay(660.0)
	_menu_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	var title := GameStyle.make_label("LOS CUATRO REINOS", 60, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(title)

	var subtitle := GameStyle.make_label(
			"EL ALBA CONTRA EL OCASO  ·  TÁCTICO PVP  ·  2 JUGADORES",
			14,
			GameStyle.ACCENT,
			HORIZONTAL_ALIGNMENT_CENTER,
			GameStyle.heading_font()
	)
	vbox.add_child(subtitle)
	vbox.add_child(GameStyle.make_divider(360.0))

	var top_spacer := Control.new()
	top_spacer.custom_minimum_size = Vector2(0, 2)
	vbox.add_child(top_spacer)

	_menu_play_button = GameStyle.make_button("2 JUGADORES  ·  PVP", true, 0.0, 20, 52.0)
	_menu_play_button.pressed.connect(_on_menu_play_pressed)
	vbox.add_child(_menu_play_button)

	_menu_settings_button = GameStyle.make_button("AJUSTES", false, 0.0, 18, 44.0)
	_menu_settings_button.pressed.connect(_on_menu_settings_pressed)
	vbox.add_child(_menu_settings_button)

	var rules_title := GameStyle.make_label("CÓMO SE JUEGA", 15, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font())
	vbox.add_child(rules_title)

	var rules := GameStyle.make_label(
			"•  Dos equipos: Azul y Rojo. Los turnos se alternan en el mismo equipo.\n" +
			"•  Cada unidad puede moverse y luego atacar, o atacar sin moverse, una vez por turno.\n" +
			"•  Guerrero: cuerpo a cuerpo (alcance 1). Arquero: a distancia (alcance 2).\n" +
			"•  Solo ataque básico: sin armas, habilidades ni objetos. No hay IA.\n" +
			"•  Gana el primer reino que derrote a todas las unidades enemigas.",
			15,
			GameStyle.TEXT_MUTED
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(rules)

	var bottom_spacer := Control.new()
	bottom_spacer.custom_minimum_size = Vector2(0, 2)
	vbox.add_child(bottom_spacer)

	_menu_hint_label = GameStyle.make_label(
			"Clic para mover y atacar  ·  Esc pausa/cancelar  ·  E fin del turno\nN reiniciar  ·  F girar  ·  M sonido  ·  F11 pantalla completa\nEsc en este menú cierra el juego",
			13,
			GameStyle.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER
	)
	_menu_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_menu_hint_label)


func _build_pause_overlay() -> void:
	var built := _create_overlay(430.0)
	_pause_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	var title := GameStyle.make_label("PAUSA", 48, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(title)

	var subtitle := GameStyle.make_label("La batalla espera.", 17, GameStyle.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.body_font(true))
	vbox.add_child(subtitle)
	vbox.add_child(GameStyle.make_divider(300.0))

	_pause_resume_button = GameStyle.make_button("CONTINUAR", true, 0.0, 18, 46.0)
	_pause_resume_button.pressed.connect(_close_pause)
	vbox.add_child(_pause_resume_button)

	_pause_settings_button = GameStyle.make_button("AJUSTES", false, 0.0, 18, 46.0)
	_pause_settings_button.pressed.connect(_on_pause_settings_pressed)
	vbox.add_child(_pause_settings_button)

	var restart_button := GameStyle.make_button("REINICIAR PARTIDA", false, 0.0, 18, 46.0)
	restart_button.pressed.connect(_on_restart_pressed)
	vbox.add_child(restart_button)

	var main_menu_button := GameStyle.make_button("MENÚ PRINCIPAL", false, 0.0, 18, 46.0)
	main_menu_button.pressed.connect(_show_menu)
	vbox.add_child(main_menu_button)


func _build_result_overlay() -> void:
	var built := _create_overlay(520.0)
	_result_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	_result_title = GameStyle.make_label("¡VICTORIA AZUL!", 50, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(_result_title)

	_result_subtitle = GameStyle.make_label("", 17, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_result_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_result_subtitle)
	vbox.add_child(GameStyle.make_divider(300.0))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(spacer)

	_result_new_button = GameStyle.make_button("NUEVA PARTIDA", true, 0.0, 18, 46.0)
	_result_new_button.pressed.connect(_on_restart_pressed)
	vbox.add_child(_result_new_button)

	var main_menu_button := GameStyle.make_button("MENÚ PRINCIPAL", false, 0.0, 18, 46.0)
	main_menu_button.pressed.connect(_show_menu)
	vbox.add_child(main_menu_button)


func _build_settings_overlay() -> void:
	var built := _create_overlay(820.0)
	_settings_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer
	vbox.add_theme_constant_override("separation", 10)

	var title := GameStyle.make_label("AJUSTES", 46, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(title)

	var subtitle := GameStyle.make_label(
			"AUDIO  ·  VÍDEO  ·  JUEGO  ·  CONTROLES", 14, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.heading_font()
	)
	vbox.add_child(subtitle)
	vbox.add_child(GameStyle.make_divider(320.0))

	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs_row)
	var tab_names: Array[String] = ["AUDIO", "VÍDEO", "JUEGO", "CONTROLES"]
	for index in 4:
		var tab_button := GameStyle.make_toggle_button(tab_names[index], 14)
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.pressed.connect(_on_settings_tab_pressed.bind(index))
		tabs_row.add_child(tab_button)
		_settings_tab_buttons.append(tab_button)

	var content_panel := PanelContainer.new()
	content_panel.custom_minimum_size = Vector2(0, 326)
	content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	content_panel.add_theme_stylebox_override("panel", GameStyle.inset_style(16, 16))
	vbox.add_child(content_panel)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 294)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_panel.add_child(holder)

	for _index in 4:
		var tab_panel := VBoxContainer.new()
		tab_panel.add_theme_constant_override("separation", 12)
		tab_panel.visible = false
		holder.add_child(tab_panel)
		tab_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_settings_tab_panels.append(tab_panel)

	# Audio tab.
	var audio_tab := _settings_tab_panels[0] as VBoxContainer
	_add_settings_slider(audio_tab, "master", "Volumen general")
	_add_settings_slider(audio_tab, "music", "Música")
	_add_settings_slider(audio_tab, "sfx", "Efectos de sonido")
	_add_settings_toggle(audio_tab, "muted", "Silenciar todo (M)")
	var audio_note := GameStyle.make_label(
			"El volumen se aplica al instante. La música baja durante la pausa.",
			13,
			GameStyle.TEXT_MUTED
	)
	audio_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	audio_tab.add_child(audio_note)

	# Video tab.
	var video_tab := _settings_tab_panels[1] as VBoxContainer
	_add_settings_toggle(video_tab, "fullscreen", "Pantalla completa")
	_add_settings_toggle(video_tab, "vsync", "Sincronización vertical (V-Sync)")
	var video_note := GameStyle.make_label(
			"Ventana 1280 × 720 con escalado adaptable. F11 también alterna pantalla completa.",
			13,
			GameStyle.TEXT_MUTED
	)
	video_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	video_tab.add_child(video_note)

	# Game accessibility tab.
	var game_tab := _settings_tab_panels[2] as VBoxContainer
	_add_settings_slider(game_tab, "shake", "Sacudida de pantalla")
	_add_settings_toggle(game_tab, "reduce_flash", "Reducir destellos")
	var game_note := GameStyle.make_label(
			"Ajustes de accesibilidad para el feedback de combate. El daño y los avisos siguen siendo visibles.",
			13,
			GameStyle.TEXT_MUTED
	)
	game_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game_tab.add_child(game_note)

	# Controls tab.
	var controls_tab := _settings_tab_panels[3] as VBoxContainer
	controls_tab.add_theme_constant_override("separation", 8)
	var fixed_note := GameStyle.make_label(
			"Fijos: Clic = mover/atacar · Esc = esperar/cancelar/pausa · Enter/Espacio = confirmar",
			13,
			GameStyle.TEXT_MUTED
	)
	fixed_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_tab.add_child(fixed_note)
	for action in SettingsStore.REBINDABLE_ACTIONS:
		_add_settings_key_row(controls_tab, action)
	_rebind_status_label = GameStyle.make_label(
			"Pulsa un botón de tecla para reasignarla. Esc cancela.",
			13,
			GameStyle.TEXT_MUTED
	)
	_rebind_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_tab.add_child(_rebind_status_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	vbox.add_child(footer)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	var reset_button := GameStyle.make_button("RESTABLECER", false, 170.0, 15, 42.0)
	reset_button.pressed.connect(_on_settings_reset_pressed)
	footer.add_child(reset_button)
	var close_button := GameStyle.make_button("CERRAR", true, 170.0, 16, 42.0)
	close_button.pressed.connect(_close_settings)
	footer.add_child(close_button)
	_refresh_settings_controls()


func _add_settings_slider(parent: VBoxContainer, key: String, label_text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := GameStyle.make_label(label_text, 16, GameStyle.TEXT)
	label.custom_minimum_size.x = 190.0
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0.0, 28.0)
	slider.value = _settings_slider_value(key)
	slider.value_changed.connect(_on_settings_slider_changed.bind(key))
	GameStyle.apply_slider_style(slider)
	row.add_child(slider)
	var value_label := GameStyle.make_label("%d%%" % int(round(slider.value)), 15, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT, GameStyle.heading_font())
	value_label.custom_minimum_size.x = 56.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	_settings_sliders[key] = slider
	_settings_value_labels[key] = value_label


func _add_settings_toggle(parent: VBoxContainer, key: String, label_text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := GameStyle.make_label(label_text, 16, GameStyle.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button := GameStyle.make_toggle_button("NO", 14)
	button.custom_minimum_size = Vector2(110.0, 36.0)
	button.pressed.connect(_on_settings_toggle_pressed.bind(key))
	row.add_child(button)
	_settings_toggles[key] = button


func _add_settings_key_row(parent: VBoxContainer, action: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := GameStyle.make_label(String(REBIND_LABELS.get(action, String(action))), 15, GameStyle.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button := GameStyle.make_button(_key_label(_settings_key(action)), false, 190.0, 13, 32.0)
	button.pressed.connect(_on_rebind_button_pressed.bind(action))
	row.add_child(button)
	_settings_key_buttons[String(action)] = button


func _settings_slider_value(key: String) -> float:
	if key == "shake":
		return float(_settings["accessibility"]["shake"])
	return float(_settings["audio"][key])


func _settings_toggle_value(key: String) -> bool:
	match key:
		"muted": return bool(_settings["audio"]["muted"])
		"fullscreen": return bool(_settings["video"]["fullscreen"])
		"vsync": return bool(_settings["video"]["vsync"])
		"reduce_flash": return bool(_settings["accessibility"]["reduce_flash"])
	return false


func _refresh_settings_tabs() -> void:
	for index in _settings_tab_buttons.size():
		_settings_tab_buttons[index].set_pressed_no_signal(index == _settings_tab)
		_settings_tab_panels[index].visible = index == _settings_tab


func _refresh_settings_controls() -> void:
	if _settings.is_empty():
		return
	for key in _settings_sliders.keys():
		var slider: HSlider = _settings_sliders[key]
		var value := _settings_slider_value(str(key))
		slider.set_value_no_signal(value)
		var value_label: Label = _settings_value_labels[key]
		value_label.text = "%d%%" % int(round(value))
	for key in _settings_toggles.keys():
		var toggle: Button = _settings_toggles[key]
		var enabled := _settings_toggle_value(str(key))
		toggle.set_pressed_no_signal(enabled)
		toggle.text = "SÍ" if enabled else "NO"
	for action in SettingsStore.REBINDABLE_ACTIONS:
		var button: Button = _settings_key_buttons.get(String(action), null)
		if button != null:
			if _rebind_action == action:
				button.text = "PULSA UNA TECLA..."
			else:
				button.text = _key_label(_settings_key(action))
	_update_hint_labels()


func _on_settings_tab_pressed(index: int) -> void:
	_settings_tab = index
	if _rebind_action != &"":
		_rebind_action = &""
		_rebind_status_label.text = "Asignación cancelada."
	_play_sfx(_ui_click_player, 0.02)
	_refresh_settings_tabs()
	_refresh_settings_controls()


func _on_settings_slider_changed(value: float, key: String) -> void:
	if key == "shake":
		_settings["accessibility"]["shake"] = value
		_apply_accessibility_settings()
	else:
		_settings["audio"][key] = value
		_apply_audio_settings()
	var label: Label = _settings_value_labels.get(key, null)
	if label != null:
		label.text = "%d%%" % int(round(value))
	_mark_settings_dirty()


func _on_settings_toggle_pressed(key: String) -> void:
	var button: Button = _settings_toggles.get(key, null)
	if button == null:
		return
	var pressed := button.button_pressed
	_play_sfx(_ui_click_player, 0.02)
	match key:
		"muted":
			_set_audio_muted(pressed)
		"fullscreen":
			_settings["video"]["fullscreen"] = pressed
			_apply_video_settings()
			_refresh_settings_controls()
			_save_settings()
		"vsync":
			_settings["video"]["vsync"] = pressed
			_apply_video_settings()
			_refresh_settings_controls()
			_save_settings()
		"reduce_flash":
			_settings["accessibility"]["reduce_flash"] = pressed
			_apply_accessibility_settings()
			_refresh_settings_controls()
			_save_settings()


func _on_rebind_button_pressed(action: StringName) -> void:
	if _rebind_status_label == null:
		return
	_rebind_action = action
	_rebind_status_label.text = "Pulsa una tecla para «%s». Esc cancela." % REBIND_LABELS.get(action, String(action))
	_play_sfx(_ui_click_player, 0.02)
	_refresh_settings_controls()


func _on_settings_reset_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_reset_settings_defaults()
	_refresh_settings_tabs()


func _open_settings(return_focus: Control) -> void:
	_settings_prev_focus = return_focus
	_settings_tab = 0
	_rebind_action = &""
	if _rebind_status_label != null:
		_rebind_status_label.text = "Pulsa un botón de tecla para reasignarla. Esc cancela."
	_refresh_settings_tabs()
	_refresh_settings_controls()
	_settings_layer.visible = true
	if _settings_tab_buttons.size() > 0:
		_settings_tab_buttons[0].call_deferred("grab_focus")


func _close_settings() -> void:
	if _rebind_action != &"":
		_rebind_action = &""
	_refresh_settings_controls()
	_flush_settings_save()
	_settings_layer.visible = false
	if _settings_prev_focus != null and is_instance_valid(_settings_prev_focus):
		_settings_prev_focus.call_deferred("grab_focus")


func _on_menu_settings_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_open_settings(_menu_settings_button)


func _on_pause_settings_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_open_settings(_pause_settings_button)


func _input(event: InputEvent) -> void:
	if _rebind_action == &"":
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		get_viewport().set_input_as_handled()
		var keycode := key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
		var action := _rebind_action
		_rebind_action = &""
		if keycode == KEY_ESCAPE:
			_rebind_status_label.text = "Asignación cancelada."
		else:
			_assign_rebind(action, keycode)
		_refresh_settings_controls()


func _show_menu() -> void:
	screen = Screen.MENU
	_cancel_auto_end()
	game.reset()
	_flipped = false
	_clear_selection()
	board_view.clear_effects()
	_clear_turn_banner()
	if _settings_layer != null:
		_settings_layer.visible = false
	_rebind_action = &""
	_pause_layer.visible = false
	_result_layer.visible = false
	_menu_layer.visible = true
	log_lines.clear()
	_duck_music(false)
	_play_music()
	_sync_board()
	_update_ui()
	_menu_play_button.call_deferred("grab_focus")


func _start_game() -> void:
	_cancel_auto_end()
	_menu_layer.visible = false
	_pause_layer.visible = false
	_result_layer.visible = false
	if _settings_layer != null:
		_settings_layer.visible = false
	_rebind_action = &""
	screen = Screen.GAME
	game.reset()
	_flipped = false
	_clear_selection()
	board_view.clear_effects()
	_clear_turn_banner()
	log_lines.clear()
	_append_log("Turno 1 · Azul")
	_duck_music(false)
	_play_music()
	_play_sfx(_turn_player, 0.0)
	_sync_board()
	_update_ui()
	_show_turn_banner(game.active_team)
	_check_auto_end_turn()


func _clear_selection() -> void:
	selected_unit = null
	phase = Phase.NONE
	reachable_tiles.clear()
	attack_targets_by_square.clear()
	attack_targets.clear()


func _sync_board() -> void:
	board_view.game = game
	board_view.flipped = _flipped
	board_view.selected_square = selected_unit.square_index() if selected_unit != null and selected_unit.is_alive() else -1
	board_view.reachable_tiles = reachable_tiles
	board_view.attack_targets = attack_targets_by_square
	board_view.queue_redraw()


func _update_ui() -> void:
	var status := "Turno de Azul"
	var status_color := GameStyle.TEXT
	if screen == Screen.MENU:
		status = "Turno de Azul"
		status_color = GameStyle.TEAM_BLUE
	elif game.winner != -1:
		status = "¡Victoria de %s!" % TEAM_LABELS[game.winner]
		status_color = TEAM_COLORS[game.winner]
	elif _auto_end_pending:
		status = "Cambiando de turno..."
		status_color = GameStyle.ACCENT
	elif phase == Phase.MOVING:
		status = "Mueve o ataca"
		status_color = GameStyle.ACCENT
	elif phase == Phase.TARGETING:
		status = "Ataca o espera"
		status_color = GameStyle.ACCENT
	elif not game.team_has_actions(game.active_team):
		status = "Pulsa Fin del turno"
		status_color = GameStyle.ACCENT
	else:
		status = "Turno de %s" % TEAM_LABELS[game.active_team]
		status_color = TEAM_COLORS[game.active_team]
	_status_label.text = status
	_status_label.add_theme_color_override("font_color", status_color)

	if screen == Screen.MENU:
		_mode_label.text = "PVP LOCAL · 2 JUGADORES"
	else:
		_mode_label.text = "PVP LOCAL · TURNO %d · %s" % [game.turn_number, REALM_NAMES[game.active_team].to_upper()]

	var active := screen == Screen.GAME and not _auto_end_pending
	_end_turn_button.disabled = not active or game.winner != -1
	_flip_button.disabled = not active
	_restart_button.disabled = not active
	_menu_button.disabled = not active

	_update_info_panel()
	_update_log_label()


func _update_info_panel() -> void:
	if selected_unit != null and selected_unit.is_alive():
		_info_title.text = "SELECCIÓN"
		_info_title.add_theme_color_override("font_color", TEAM_COLORS[selected_unit.team])
		var lines := [
			"%s  ·  %s" % [TacticsGame.class_name_for(selected_unit.unit_class), TEAM_LABELS[selected_unit.team]],
			"PV %d/%d  ·  ATQ %d  ·  DEF %d" % [
				selected_unit.hp, selected_unit.max_hp, selected_unit.atk, selected_unit.def
			],
			"MOV %d  ·  ALC %d" % [selected_unit.move_range, selected_unit.max_range],
			"",
		]
		if phase == Phase.TARGETING:
			lines.append("Elige un enemigo rojo para atacar.")
			lines.append("Clic fuera o Esc: esperar.")
		else:
			lines.append("Casillas azules: mover.")
			lines.append("Enemigos rojos: atacar sin moverse.")
			lines.append("Esc: cancelar selección.")
		_info_body.text = "\n".join(lines)
		_info_body.add_theme_color_override("font_color", GameStyle.TEXT)
		return

	_info_title.text = "CLASES"
	_info_title.add_theme_color_override("font_color", GameStyle.ACCENT_GOLD)
	_info_body.text = (
		"GUERRERO\nPV 24 · ATQ 9 · DEF 3\nMOV 4 · ALC 1 (cuerpo a cuerpo)\n\n"
		+ "ARQUERO\nPV 18 · ATQ 8 · DEF 1\nMOV 4 · ALC 2 (a distancia)\n\n"
		+ "Objetivo: derrotar a todas las unidades del reino enemigo."
	)
	_info_body.add_theme_color_override("font_color", GameStyle.TEXT_MUTED)


func _append_log(text: String) -> void:
	log_lines.append(text)
	if _log_label != null:
		_update_log_label()


func _update_log_label() -> void:
	if _log_label == null:
		return
	var visible_lines: Array[String] = []
	var start := maxi(0, log_lines.size() - 6)
	for index in range(start, log_lines.size()):
		visible_lines.append("• " + log_lines[index])
	_log_label.text = "\n".join(visible_lines)


func _piece_label(unit: TacticsUnit) -> String:
	return "%s %s" % [TacticsGame.class_name_for(unit.unit_class), TEAM_LABELS[unit.team]]


func _compute_attack_targets(unit: TacticsUnit) -> void:
	attack_targets_by_square.clear()
	attack_targets.clear()
	for target in game.attack_targets(unit):
		attack_targets_by_square[target.square_index()] = target
		attack_targets.append(target)


func _select_unit(unit: TacticsUnit) -> void:
	selected_unit = unit
	phase = Phase.MOVING
	reachable_tiles = game.reachable_tiles(unit)
	_compute_attack_targets(unit)
	_play_sfx(_select_player, 0.025)
	_sync_board()
	_update_ui()


func _is_attack_target(unit: TacticsUnit) -> bool:
	return unit != null and attack_targets_by_square.get(unit.square_index(), null) == unit


func _on_board_square_clicked(square: int) -> void:
	if screen != Screen.GAME or _pause_layer.visible or _result_layer.visible or _auto_end_pending:
		return
	if game.winner != -1:
		return

	var clicked := game.unit_at_square(square)
	if phase == Phase.NONE:
		if clicked != null and clicked.team == game.active_team and not clicked.done:
			_select_unit(clicked)
		return
	if selected_unit == null:
		_clear_selection()
		_sync_board()
		_update_ui()
		return

	if phase == Phase.MOVING:
		if clicked != null and clicked.team != game.active_team and _is_attack_target(clicked):
			_perform_attack(selected_unit, clicked)
			return
		if clicked != null and clicked.team == game.active_team and not clicked.done and clicked != selected_unit:
			_select_unit(clicked)
			return
		if reachable_tiles.has(square):
			var row := square >> 3
			var col := square & 7
			var from_row := selected_unit.row
			var from_col := selected_unit.col
			if game.move_unit(selected_unit, row, col):
				var mover := selected_unit
				_append_log("%s se mueve" % _piece_label(mover))
				_play_sfx(_move_player, 0.05)
				board_view.play_move_animation(mover, from_row, from_col, row, col)
				reachable_tiles.clear()
				_compute_attack_targets(mover)
				if attack_targets_by_square.is_empty():
					game.finish_unit(mover)
					_clear_selection()
					_sync_board()
					_update_ui()
					_check_auto_end_turn()
				else:
					phase = Phase.TARGETING
					_sync_board()
					_update_ui()
			return
		if clicked == selected_unit:
			return
		_clear_selection()
		_sync_board()
		_update_ui()
		return

	# Phase.TARGETING: after moving, attack a red target or wait on any other click.
	if clicked != null and _is_attack_target(clicked):
		_perform_attack(selected_unit, clicked)
	else:
		_finish_wait()


func _perform_attack(attacker: TacticsUnit, defender: TacticsUnit) -> void:
	var defender_square := defender.square_index()
	var attacker_class := attacker.unit_class
	var result := game.perform_attack(attacker, defender)
	if not bool(result["ok"]):
		return
	var damage := int(result["damage"])
	var defeated := bool(result["defeated"])
	var text := "%s ataca a %s (-%d PV)" % [_piece_label(attacker), _piece_label(defender), damage]
	if defeated:
		text = "%s derrota a %s (-%d PV)" % [_piece_label(attacker), _piece_label(defender), damage]
	_append_log(text)
	if attacker_class == TacticsGame.UnitClass.ARCHER:
		_play_sfx(_arrow_player, 0.05)
	_play_sfx(_hit_player, 0.04)
	if defeated:
		_play_sfx(_defeat_player, 0.02)
	board_view.play_attack_feedback(defender_square, damage, defeated)
	_clear_selection()
	if game.winner != -1:
		_append_log("¡Victoria de %s!" % TEAM_LABELS[game.winner])
		_play_sfx(_victory_player, 0.0)
		_sync_board()
		_update_ui()
		_show_result_overlay()
		return
	_sync_board()
	_update_ui()
	_check_auto_end_turn()


func _finish_wait() -> void:
	if selected_unit == null:
		return
	var waiting := selected_unit
	_append_log("%s espera" % _piece_label(waiting))
	game.finish_unit(waiting)
	_clear_selection()
	_sync_board()
	_update_ui()
	_check_auto_end_turn()


func _cancel_auto_end() -> void:
	_auto_end_pending = false
	if _auto_end_timer != null:
		_auto_end_timer.stop()


func _check_auto_end_turn() -> void:
	if screen != Screen.GAME or _pause_layer.visible or _result_layer.visible:
		return
	if game.winner != -1 or _auto_end_pending:
		return
	if game.team_has_actions(game.active_team):
		return
	# The other team's done flags are stale from its previous turn; ignore them to see
	# whether it will have anything to do after the switch.
	# If neither side can act, automatic switching would bounce forever; keep the manual button.
	if not game.team_has_actions(TacticsGame.other_team(game.active_team), true):
		return
	_auto_end_pending = true
	_clear_selection()
	_sync_board()
	_update_ui()
	_auto_end_timer.start()


func _complete_auto_end_turn() -> void:
	if not _auto_end_pending:
		return
	_auto_end_pending = false
	if screen != Screen.GAME or game.winner != -1:
		return
	_perform_end_turn()


func _on_end_turn_pressed() -> void:
	if screen != Screen.GAME or _pause_layer.visible or _result_layer.visible or game.winner != -1 or _auto_end_pending:
		return
	_clear_selection()
	_perform_end_turn()


func _perform_end_turn() -> void:
	if not game.end_turn():
		_sync_board()
		_update_ui()
		return
	_append_log("Turno %d · %s" % [game.turn_number, TEAM_LABELS[game.active_team]])
	_play_sfx(_turn_player)
	_sync_board()
	_update_ui()
	_show_turn_banner(game.active_team)
	_check_auto_end_turn()


func _on_restart_pressed() -> void:
	if screen != Screen.GAME or _auto_end_pending:
		return
	_play_sfx(_ui_click_player, 0.02)
	_start_game()


func _on_flip_pressed() -> void:
	if screen != Screen.GAME or _auto_end_pending:
		return
	_play_sfx(_ui_click_player, 0.02)
	_flipped = not _flipped
	board_view.flipped = _flipped
	board_view.queue_redraw()


func _show_result_overlay() -> void:
	if game.winner == -1:
		return
	_result_title.text = "¡VICTORIA DE %s!" % TEAM_LABELS[game.winner].to_upper()
	_result_title.add_theme_color_override("font_color", TEAM_COLORS[game.winner])
	_result_subtitle.text = "El %s conquista el campo de batalla en %d turnos." % [REALM_NAMES[game.winner], game.turn_number]
	_result_layer.visible = true
	_result_new_button.call_deferred("grab_focus")


func _open_pause() -> void:
	if screen != Screen.GAME or _result_layer.visible or _auto_end_pending:
		return
	if phase == Phase.TARGETING:
		_finish_wait()
		if _auto_end_pending:
			return
	else:
		_clear_selection()
	_sync_board()
	_update_ui()
	_play_sfx(_ui_click_player, 0.02)
	_duck_music(true)
	_clear_turn_banner()
	_pause_layer.visible = true
	_pause_resume_button.call_deferred("grab_focus")


func _on_menu_play_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_start_game()


func _close_pause() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_pause_layer.visible = false
	_duck_music(false)
	_update_ui()


func _set_fullscreen(enabled: bool) -> void:
	_settings["video"]["fullscreen"] = enabled
	_apply_video_settings()
	_refresh_settings_controls()
	_save_settings()


func _toggle_fullscreen() -> void:
	_set_fullscreen(not bool(_settings["video"]["fullscreen"]))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		_toggle_fullscreen()
		return

	if event.is_action_pressed("mute"):
		_toggle_audio_muted()
		return

	if _settings_layer.visible:
		if event.is_action_pressed("back"):
			_close_settings()
		return

	if screen == Screen.MENU:
		if event.is_action_pressed("back"):
			_quit_game()
		return

	if _pause_layer.visible:
		if event.is_action_pressed("back"):
			_close_pause()
		elif event.is_action_pressed("new_game"):
			_on_restart_pressed()
		return

	if _result_layer.visible:
		if event.is_action_pressed("confirm") or event.is_action_pressed("new_game"):
			_on_restart_pressed()
		elif event.is_action_pressed("back"):
			_show_menu()
		return

	if _auto_end_pending:
		return

	if event.is_action_pressed("back"):
		if phase == Phase.TARGETING:
			_finish_wait()
		elif phase == Phase.MOVING:
			_clear_selection()
			_sync_board()
			_update_ui()
		else:
			_open_pause()
	elif event.is_action_pressed("end_turn"):
		_on_end_turn_pressed()
	elif event.is_action_pressed("new_game"):
		_on_restart_pressed()
	elif event.is_action_pressed("flip"):
		_on_flip_pressed()
