class_name TacticsMain
extends Control

## Menu, lobby, PVP flow, online co-op adventure flow, clicks, HUD and overlays.

enum Screen { MENU, LOBBY, GAME }
enum Phase { NONE, MOVING, TARGETING }
enum GameMode { LOCAL_PVP, LOCAL_ADVENTURE, ONLINE_ADVENTURE }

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
const ADVENTURE_TURN_DELAY := 0.55
const ADVENTURE_AI_STEP_DELAY := 0.42
const REBIND_LABELS := {
	&"end_turn": "Fin del turno",
	&"flip": "Girar tablero",
	&"new_game": "Nueva partida",
	&"mute": "Silenciar audio",
	&"toggle_fullscreen": "Pantalla completa",
}

@onready var board_view: TacticsBoardView = $BoardView

var settings_path: String = SettingsStore.DEFAULT_PATH
var saved_rooms_path: String = SavedRoomsStore.DEFAULT_PATH
var _saved_rooms: Array[Dictionary] = []
var _upnp_result_override: Dictionary = {}
var _port_mapper: PortMapper = null
var _host_port_mapping: Dictionary = {}
var _host_room_code: String = ""
var _host_port: int = 0
var game := TacticsGame.new()
var screen: Screen = Screen.MENU
var mode: GameMode = GameMode.LOCAL_PVP
var phase: Phase = Phase.NONE
var _action_focus: String = ""
var selected_unit: TacticsUnit = null
var reachable_tiles: Array[int] = []
var attack_targets_by_square: Dictionary = {}
var attack_targets: Array[TacticsUnit] = []
var summon_tiles: Array[int] = []
var log_lines: Array[String] = []
var _flipped: bool = false

var _online: OnlineSession
var _my_player_id: int = 1
var _adventure_busy: bool = false
var _adventure_enemy_running: bool = false
var _adventure_ally_running: bool = false
var _adventure_pending_phase: String = "human"
var _adventure_paused: bool = false
var _adventure_paused_owners: Array[int] = []
var _adventure_wait_confirmed: bool = false
var _paused_display_names: Array[String] = []
var _adventure_generation: int = 0
var _adventure_hero_specs: Array[Dictionary] = []
var _adventure_enemy_count: int = -1
var _adventure_turn_delay: float = ADVENTURE_TURN_DELAY
var _adventure_step_delay: float = ADVENTURE_AI_STEP_DELAY
var _adventure_seed_override: int = -1
var _adventure_notice: String = ""
var _adventure_timer: Timer
var _tag_label: Label
var _hint_primary: Label

var _status_label: Label
var _mode_label: Label
var _info_title: Label
var _info_body: Label
var _log_label: Label

var _end_turn_button: Button
var _flip_button: Button
var _restart_button: Button
var _menu_button: Button

var _action_menu: PanelContainer
var _action_menu_title: Label
var _action_menu_move_button: Button
var _action_menu_attack_button: Button
var _action_menu_abilities_button: Button
var _action_menu_wait_button: Button
var _action_menu_cancel_button: Button
var _ability_menu: PanelContainer
var _ability_menu_title: Label
var _ability_list_box: VBoxContainer
var _ability_desc_label: Label
var _ability_menu_back_button: Button
var _ability_buttons: Dictionary = {}
var _ability_menu_open: bool = false
var _selected_ability: String = ""
var _ability_menu_unit_id: int = -1

var _menu_layer: ColorRect
var _menu_play_button: Button
var _menu_host_button: Button
var _menu_join_button: Button
var _menu_adventure_button: Button
var _menu_ip_edit: LineEdit
var _menu_port_edit: LineEdit
var _menu_status_label: Label
var _menu_settings_button: Button
var _menu_update_button: Button
var _menu_saved_rooms_button: Button
var _rooms_layer: ColorRect
var _rooms_list_box: VBoxContainer
var _rooms_code_edit: LineEdit
var _rooms_name_edit: LineEdit
var _rooms_feedback_label: Label
var _rooms_add_button: Button
var _rooms_close_button: Button
var _menu_version_label: Label
var _menu_update_notice_label: Label
var _menu_hint_label: Label
var _menu_update_available: bool = false
var _menu_update_latest_version: String = ""
var _menu_update_checking: bool = false
var _menu_update_check_generation: int = 0
var _menu_update_auto_check: bool = true
var _menu_update_pulse_tween: Tween = null
var _update_layer: ColorRect
var _update_status_label: Label
var _update_notes_label: Label
var _update_progress_bar: ProgressBar
var _update_close_button: Button
var _update_restart_button: Button
var _pending_update_payload: Dictionary = {}
var _pending_update_platform: String = ""
var _update_service: UpdateService
var _update_busy: bool = false
var _update_progress: float = 0.0
var _update_expected_size: int = 0
var _update_api_url: String = ""
var _update_platform_override: String = ""
var _update_current_version_override: String = ""
var _update_install_dir_override: String = ""
var _update_apply_override: Callable = Callable()
var _lobby_layer: ColorRect
var _lobby_title: Label
var _lobby_subtitle: Label
var _lobby_players_box: VBoxContainer
var _lobby_self_race_button: Button
var _lobby_self_class_button: Button
var _lobby_desc_label: Label
var _lobby_share_row: HBoxContainer
var _lobby_code_label: Label
var _lobby_copy_code_button: Button
var _lobby_share_hint_label: Label
var _lobby_status_label: Label
var _lobby_start_button: Button
var _lobby_leave_button: Button
var _lobby_local: bool = false
var _lobby_self_race: int = 0
var _lobby_self_class_index: int = 0
var _lobby_local_players: int = 1
var _lobby_local_bots: int = 0
var _lobby_local_enemies: int = 1
var _lobby_p2_race: int = 1
var _lobby_p2_class_index: int = 1
var _lobby_players_toggle_button: Button
var _lobby_bots_button: Button
var _lobby_enemies_button: Button
var _lobby_p2_race_button: Button
var _lobby_p2_class_button: Button
var _last_port_text: String = "7777"
var _pause_layer: ColorRect
var _pause_resume_button: Button
var _pause_settings_button: Button
var _pause_restart_button: Button
var _result_layer: ColorRect
var _result_title: Label
var _result_subtitle: Label
var _result_new_button: Button
var _result_menu_button: Button
var _disconnect_layer: ColorRect
var _disconnect_subtitle: Label
var _disconnect_wait_button: Button
var _disconnect_continue_button: Button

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
	_load_saved_rooms()
	_port_mapper = PortMapper.new()
	_apply_keybindings()
	_online = OnlineSession.new()
	_online.name = "OnlineSession"
	add_child(_online)
	_update_service = UpdateService.new()
	_update_service.name = "UpdateService"
	add_child(_update_service)
	_connect_online_signals()
	_build_hud()
	_build_action_menu()
	_build_turn_banner()
	_setup_audio()
	_build_menu_overlay()
	_build_lobby_overlay()
	_build_pause_overlay()
	_build_result_overlay()
	_build_settings_overlay()
	_build_disconnect_overlay()
	_build_update_overlay()
	_build_saved_rooms_overlay()
	_setup_settings_save_timer()
	_setup_auto_end_timer()
	_setup_adventure_timer()
	_apply_accessibility_settings()
	_apply_video_settings()
	_menu_update_auto_check = DisplayServer.get_name() != "headless"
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
	_cancel_adventure_flow()
	_invalidate_menu_update_check()
	_close_host_port_mapping()
	if _online != null:
		_online.leave()
	_flush_settings_save()
	_clear_turn_banner()
	for player in _audio_players:
		if player != null:
			player.stop()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()


func _exit_tree() -> void:
	_close_host_port_mapping()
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


func _setup_adventure_timer() -> void:
	_adventure_timer = Timer.new()
	_adventure_timer.one_shot = true
	_adventure_timer.wait_time = ADVENTURE_TURN_DELAY
	_adventure_timer.timeout.connect(_on_adventure_timer_timeout)
	add_child(_adventure_timer)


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
	_tag_label = GameStyle.make_label("PVP", 11, GameStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font())
	header_row.add_child(_tag_label)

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
	_hint_primary = GameStyle.make_label("CLIC: elige unidad y casilla azul o enemigo rojo", 13, GameStyle.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.body_font(false, true))
	hint_box.add_child(_hint_primary)
	_hint_secondary = GameStyle.make_label("Esc: esperar / cancelar / pausa  ·  E: fin del turno", 12, GameStyle.TEXT_DIM)
	hint_box.add_child(_hint_secondary)
	_hint_tertiary = GameStyle.make_label("N: reiniciar  ·  F: girar  ·  M: sonido  ·  F11: pantalla completa", 12, GameStyle.TEXT_DIM)
	hint_box.add_child(_hint_tertiary)


func _build_action_menu() -> void:
	_action_menu = PanelContainer.new()
	_action_menu.visible = false
	_action_menu.custom_minimum_size = Vector2(156.0, 0.0)
	_action_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_action_menu.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_action_menu.add_theme_stylebox_override("panel", GameStyle.panel_style(16, 14))
	add_child(_action_menu)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_action_menu.add_child(box)

	_action_menu_title = GameStyle.make_label("", 13, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.heading_font())
	_action_menu_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_action_menu_title)

	_action_menu_move_button = _make_action_menu_button("MOVER", "Elegir casilla azul para moverse", _on_action_menu_move_pressed)
	box.add_child(_action_menu_move_button)
	_action_menu_attack_button = _make_action_menu_button("ATACAR", "Elegir una casilla roja al alcance (enemigo, aliado o vacía)", _on_action_menu_attack_pressed)
	box.add_child(_action_menu_attack_button)
	_action_menu_abilities_button = _make_action_menu_button("HABILIDADES", "Abrir las habilidades de la clase", _on_action_menu_abilities_pressed)
	box.add_child(_action_menu_abilities_button)
	_action_menu_wait_button = _make_action_menu_button("ESPERAR", "Terminar el turno de esta unidad", _on_action_menu_wait_pressed)
	box.add_child(_action_menu_wait_button)
	_action_menu_cancel_button = _make_action_menu_button("CANCELAR", "Cerrar el menú sin gastar la unidad", _on_action_menu_cancel_pressed)
	box.add_child(_action_menu_cancel_button)

	_ability_menu = PanelContainer.new()
	_ability_menu.visible = false
	_ability_menu.custom_minimum_size = Vector2(178.0, 0.0)
	_ability_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_ability_menu.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ability_menu.add_theme_stylebox_override("panel", GameStyle.panel_style(16, 14))
	add_child(_ability_menu)
	var ability_box := VBoxContainer.new()
	ability_box.add_theme_constant_override("separation", 4)
	_ability_menu.add_child(ability_box)
	_ability_menu_title = GameStyle.make_label("HABILIDADES", 13, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.heading_font())
	ability_box.add_child(_ability_menu_title)
	_ability_list_box = VBoxContainer.new()
	_ability_list_box.add_theme_constant_override("separation", 4)
	ability_box.add_child(_ability_list_box)
	_ability_desc_label = GameStyle.make_label("", 11, GameStyle.TEXT_MUTED)
	_ability_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_desc_label.custom_minimum_size = Vector2(146.0, 32.0)
	ability_box.add_child(_ability_desc_label)
	_ability_menu_back_button = _make_action_menu_button("VOLVER", "Volver al menú de acciones", _on_ability_menu_back_pressed)
	ability_box.add_child(_ability_menu_back_button)


func _make_action_menu_button(text: String, tooltip: String, callback: Callable) -> Button:
	var button := GameStyle.make_button(text, false, 124.0, 12, 30.0)
	button.tooltip_text = tooltip
	button.pressed.connect(callback)
	return button


func _adventure_menu_active() -> bool:
	if mode == GameMode.LOCAL_PVP or screen != Screen.GAME or _adventure_paused:
		return false
	if selected_unit == null or not selected_unit.is_alive() or selected_unit.done:
		return false
	if _adventure_busy or _adventure_enemy_running:
		return false
	var adv := game as AdventureGame
	if adv == null or game.winner != -1 or not adv.is_active_unit(selected_unit):
		return false
	return _can_command(selected_unit)


func _cancel_action_focus() -> void:
	_action_focus = ""
	_selected_ability = ""
	_ability_menu_open = false
	_sync_board()
	_update_ui()


func _selected_ability_target_kind() -> String:
	if _selected_ability == "" or selected_unit == null:
		return ""
	var adv := game as AdventureGame
	if adv == null:
		return ""
	return adv.ability_target_kind(selected_unit, _selected_ability)


func _on_action_menu_move_pressed() -> void:
	if not _adventure_menu_active() or reachable_tiles.is_empty():
		return
	_play_sfx(_ui_click_player, 0.02)
	_action_focus = "move"
	_selected_ability = ""
	_ability_menu_open = false
	phase = Phase.MOVING
	_sync_board()
	_update_ui()


func _on_action_menu_attack_pressed() -> void:
	if not _adventure_menu_active() or attack_targets_by_square.is_empty():
		return
	_play_sfx(_ui_click_player, 0.02)
	_action_focus = "attack"
	_selected_ability = ""
	_ability_menu_open = false
	phase = Phase.TARGETING
	_sync_board()
	_update_ui()


func _on_action_menu_abilities_pressed() -> void:
	if not _adventure_menu_active() or selected_unit == null or selected_unit.attacked:
		return
	var adv := game as AdventureGame
	if adv == null or adv.abilities_for_unit(selected_unit).is_empty():
		return
	_play_sfx(_ui_click_player, 0.02)
	_action_focus = ""
	_selected_ability = ""
	_ability_menu_open = true
	_refresh_ability_menu()
	_update_ui()


func _on_ability_menu_back_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_ability_menu_open = false
	_update_ui()


func _show_ability_desc(desc: String) -> void:
	if _ability_desc_label != null:
		_ability_desc_label.text = desc


func _refresh_ability_menu() -> void:
	if _ability_list_box == null:
		return
	for child in _ability_list_box.get_children():
		_ability_list_box.remove_child(child)
		child.free()
	_ability_buttons.clear()
	_ability_menu_unit_id = -1
	if selected_unit == null or not selected_unit.is_alive():
		_ability_desc_label.text = ""
		return
	var adv := game as AdventureGame
	if adv == null:
		return
	_ability_menu_unit_id = selected_unit.id
	var first_desc := ""
	for ability_variant in adv.abilities_for_unit(selected_unit):
		var ability: Dictionary = ability_variant
		var ability_id := String(ability.get("id", ""))
		var description := String(ability.get("desc", ""))
		var button := GameStyle.make_button(String(ability.get("name", ability_id)).to_upper(), false, 146.0, 11, 30.0)
		button.tooltip_text = description
		button.disabled = not adv.can_use_ability(selected_unit, ability_id)
		button.pressed.connect(_on_ability_chosen.bind(ability_id))
		button.mouse_entered.connect(_show_ability_desc.bind(description))
		button.focus_entered.connect(_show_ability_desc.bind(description))
		_ability_list_box.add_child(button)
		_ability_buttons[ability_id] = button
		if first_desc == "":
			first_desc = description
	_ability_desc_label.text = first_desc


func _on_ability_chosen(ability_id: String) -> void:
	if not _adventure_menu_active() or selected_unit == null:
		return
	var adv := game as AdventureGame
	if adv == null or selected_unit.attacked:
		return
	var ability := adv.find_ability(selected_unit, ability_id)
	if ability.is_empty() or not adv.can_use_ability(selected_unit, ability_id):
		return
	_play_sfx(_ui_click_player, 0.02)
	var target_kind := str(ability.get("target", "self"))
	_ability_menu_open = false
	if target_kind == "self":
		_selected_ability = ""
		_submit_adventure_action({"type": "ability", "unit_id": selected_unit.id, "ability": ability_id})
		return
	_selected_ability = ability_id
	_action_focus = "ability"
	phase = Phase.TARGETING
	_sync_board()
	_update_ui()


func _on_action_menu_wait_pressed() -> void:
	if not _adventure_menu_active():
		return
	_play_sfx(_ui_click_player, 0.02)
	_submit_adventure_action({"type": "wait", "unit_id": selected_unit.id})


func _on_action_menu_cancel_pressed() -> void:
	if not _adventure_menu_active():
		return
	_play_sfx(_ui_click_player, 0.02)
	_clear_selection()
	_sync_board()
	_update_ui()


func _update_action_menu() -> void:
	if _action_menu == null or _ability_menu == null:
		return
	var base := _adventure_menu_active() and _action_focus == "" and selected_unit != null
	var show_main := base and not _ability_menu_open
	var show_abilities := base and _ability_menu_open
	_action_menu.visible = false
	_ability_menu.visible = false
	if not base:
		_ability_menu_open = false
		if _action_focus != "ability":
			_selected_ability = ""
		return
	if show_main:
		_action_menu_title.text = _adventure_unit_title(selected_unit)
		_action_menu_move_button.text = "MOVER (%d)" % selected_unit.move_left
		_action_menu_move_button.disabled = reachable_tiles.is_empty()
		_action_menu_attack_button.disabled = attack_targets_by_square.is_empty()
		var adv := game as AdventureGame
		var has_abilities := adv != null and not adv.abilities_for_unit(selected_unit).is_empty()
		_action_menu_abilities_button.visible = has_abilities
		_action_menu_abilities_button.disabled = selected_unit.attacked or not has_abilities
		_action_menu_wait_button.disabled = false
		_action_menu_cancel_button.disabled = false
		_action_menu.visible = true
		_position_menu(_action_menu)
	elif show_abilities:
		if _ability_menu_unit_id != selected_unit.id or _ability_buttons.is_empty():
			_refresh_ability_menu()
		_ability_menu.visible = true
		_position_menu(_ability_menu)


func _position_menu(menu: Control) -> void:
	if menu == null or selected_unit == null:
		return
	var unit_pos := board_view.square_center(selected_unit.square_index())
	var menu_size := menu.get_combined_minimum_size()
	if menu_size.x <= 0.0:
		menu_size = menu.custom_minimum_size
	var x := unit_pos.x + 64.0
	if x + menu_size.x > 1264.0:
		x = unit_pos.x - 64.0 - menu_size.x
	var y := unit_pos.y - menu_size.y * 0.5
	x = clampf(x, 8.0, maxf(8.0, 1272.0 - menu_size.x))
	y = clampf(y, 8.0, maxf(8.0, 712.0 - menu_size.y))
	menu.position = Vector2(roundf(x), roundf(y))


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
	if mode == GameMode.LOCAL_PVP:
		_turn_banner.text = "TURNO DEL ALBA" if team == TacticsGame.Team.BLUE else "TURNO DEL OCASO"
	else:
		_turn_banner.text = "TURNO DE LOS HÉROES" if team == TacticsGame.Team.BLUE else "TURNO ENEMIGO"
	_turn_banner.add_theme_color_override("font_color", TEAM_COLORS[team].lightened(0.18))
	_turn_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_banner_tween = create_tween()
	_banner_tween.set_ignore_time_scale(true)
	_banner_tween.tween_property(_turn_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_interval(0.5)
	_banner_tween.tween_property(_turn_banner, "modulate:a", 0.0, 0.3)


func _show_turn_banner_for_unit(unit: TacticsUnit) -> void:
	if unit == null or not unit.is_alive():
		return
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	var unit_name := _adventure_unit_title(unit).to_upper()
	_turn_banner.text = ("TURNO ENEMIGO · %s" if unit.team == TacticsGame.Team.RED else "TURNO DE %s") % unit_name
	_turn_banner.add_theme_color_override("font_color", TEAM_COLORS[unit.team].lightened(0.18))
	_turn_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_banner_tween = create_tween()
	_banner_tween.set_ignore_time_scale(true)
	_banner_tween.tween_property(_turn_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_interval(0.5)
	_banner_tween.tween_property(_turn_banner, "modulate:a", 0.0, 0.3)


func _show_turn_banner_for_active() -> void:
	var adv := game as AdventureGame
	if adv != null and mode != GameMode.LOCAL_PVP:
		_show_turn_banner_for_unit(adv.active_unit())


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
	if _hint_primary != null:
		if mode == GameMode.LOCAL_PVP or screen != Screen.GAME:
			_hint_primary.text = "CLIC: elige unidad y casilla azul o enemigo rojo"
		else:
			_hint_primary.text = "CLIC: la unidad activa abre el menú de acciones"
	if _hint_secondary != null:
		if mode == GameMode.LOCAL_PVP or screen != Screen.GAME:
			_hint_secondary.text = "Esc: esperar / cancelar / pausa  ·  %s: fin del turno" % end_key
		else:
			_hint_secondary.text = "Esc: volver / pausa  ·  %s: pasar unidad activa" % end_key
	if _hint_tertiary != null:
		var mute_verb := "activar sonido" if _audio_muted else "silenciar"
		_hint_tertiary.text = "%s: reiniciar  ·  %s: girar  ·  %s: %s  ·  %s: pantalla" % [new_key, flip_key, mute_key, mute_verb, full_key]
	if _menu_hint_label != null:
		_menu_hint_label.text = (
			"Clic para mover y atacar  ·  Esc pausa/cancelar  ·  %s fin del turno\n" % end_key
			+ "%s reiniciar  ·  %s girar  ·  %s sonido  ·  F11 pantalla completa  ·  Esc en el menú cierra el juego" % [new_key, flip_key, mute_key]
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
	var built := _create_overlay(700.0)
	_menu_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer
	vbox.add_theme_constant_override("separation", 8)

	var title := GameStyle.make_label("LOS CUATRO REINOS", 56, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(title)

	var subtitle := GameStyle.make_label(
			"AVENTURA COOPERATIVA EN LÍNEA  ·  TÁCTICO MEDIEVAL",
			14,
			GameStyle.ACCENT,
			HORIZONTAL_ALIGNMENT_CENTER,
			GameStyle.heading_font()
	)
	vbox.add_child(subtitle)
	_menu_version_label = GameStyle.make_label(
			"VERSIÓN ACTUAL · v%s" % UpdateService.current_version(),
			13,
			GameStyle.TEXT_MUTED,
			HORIZONTAL_ALIGNMENT_CENTER,
			GameStyle.heading_font()
	)
	vbox.add_child(_menu_version_label)
	vbox.add_child(GameStyle.make_divider(360.0))

	_menu_host_button = GameStyle.make_button("CREAR PARTIDA (ANFITRIÓN)", true, 0.0, 19, 48.0)
	_menu_host_button.pressed.connect(_on_menu_host_pressed)
	vbox.add_child(_menu_host_button)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	vbox.add_child(join_row)
	_menu_ip_edit = GameStyle.make_line_edit("127.0.0.1", 220.0, 15)
	_menu_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_ip_edit.placeholder_text = "IP del anfitrión"
	join_row.add_child(_menu_ip_edit)
	_menu_port_edit = GameStyle.make_line_edit("7777", 92.0, 15)
	_menu_port_edit.placeholder_text = "Puerto"
	join_row.add_child(_menu_port_edit)
	_menu_join_button = GameStyle.make_button("UNIRSE", false, 150.0, 16, 48.0)
	_menu_join_button.pressed.connect(_on_menu_join_pressed)
	join_row.add_child(_menu_join_button)

	_menu_status_label = GameStyle.make_label("", 13, GameStyle.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_menu_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_menu_status_label)

	var local_row := HBoxContainer.new()
	local_row.add_theme_constant_override("separation", 8)
	vbox.add_child(local_row)
	_menu_adventure_button = GameStyle.make_button("AVENTURA LOCAL · 1 JUGADOR", false, 0.0, 15, 44.0)
	_menu_adventure_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_adventure_button.pressed.connect(_on_menu_adventure_pressed)
	local_row.add_child(_menu_adventure_button)
	_menu_play_button = GameStyle.make_button("PRUEBA LOCAL · PVP 2 JUGADORES", false, 0.0, 15, 44.0)
	_menu_play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_play_button.pressed.connect(_on_menu_play_pressed)
	local_row.add_child(_menu_play_button)

	var options_row := HBoxContainer.new()
	options_row.add_theme_constant_override("separation", 8)
	vbox.add_child(options_row)
	_menu_saved_rooms_button = GameStyle.make_button("SALAS GUARDADAS", false, 0.0, 15, 40.0)
	_menu_saved_rooms_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_saved_rooms_button.tooltip_text = "Ver, añadir y unirte a salas guardadas por código o IP."
	_menu_saved_rooms_button.pressed.connect(_on_menu_saved_rooms_pressed)
	options_row.add_child(_menu_saved_rooms_button)
	_menu_update_button = GameStyle.make_button("ACTUALIZAR", false, 0.0, 16, 40.0)
	_menu_update_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_update_button.tooltip_text = "Buscar e instalar la última versión desde GitHub (versión actual v%s)" % UpdateService.current_version()
	_menu_update_button.pressed.connect(_on_menu_update_pressed)
	options_row.add_child(_menu_update_button)
	_menu_settings_button = GameStyle.make_button("AJUSTES", false, 0.0, 16, 40.0)
	_menu_settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_settings_button.pressed.connect(_on_menu_settings_pressed)
	options_row.add_child(_menu_settings_button)

	_menu_update_notice_label = GameStyle.make_label(
			"", 13, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.heading_font()
	)
	_menu_update_notice_label.visible = false
	vbox.add_child(_menu_update_notice_label)

	var rules_title := GameStyle.make_label("CÓMO SE JUEGA", 15, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font())
	vbox.add_child(rules_title)

	var rules := GameStyle.make_label(
			"•  En línea: uno crea la partida y comparte el código de sala; los demás lo añaden en SALAS GUARDADAS (hasta 4 héroes).\n" +
			"•  Cada jugador elige raza y clase para su héroe. El campo y los enemigos son procedurales.\n" +
			"•  Local 1 jugador: 1v1 por defecto; en la sala puedes añadir bots aliados y hasta 6 enemigos.\n" +
			"•  En línea o 2 jugadores locales: 2v2; si el anfitrión inicia solo se añade un compañero IA.\n" +
			"•  El Mago puede invocar Espíritus aliados. Los enemigos y aliados IA usan IA simple.\n" +
			"•  Prueba local PVP: Azul y Rojo se alternan en el mismo equipo con 3 unidades cada uno.",
			14,
			GameStyle.TEXT_MUTED
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(rules)

	_menu_hint_label = GameStyle.make_label("", 12, GameStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_menu_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_menu_hint_label)


func _build_lobby_overlay() -> void:
	var built := _create_overlay(600.0)
	_lobby_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer
	vbox.add_theme_constant_override("separation", 10)

	_lobby_title = GameStyle.make_label("SALA DE HÉROES", 46, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(_lobby_title)
	_lobby_subtitle = GameStyle.make_label("AVENTURA LOCAL", 14, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.heading_font())
	vbox.add_child(_lobby_subtitle)
	vbox.add_child(GameStyle.make_divider(320.0))

	_lobby_players_box = VBoxContainer.new()
	_lobby_players_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_lobby_players_box)

	var self_row := HBoxContainer.new()
	self_row.add_theme_constant_override("separation", 10)
	vbox.add_child(self_row)
	_lobby_self_race_button = GameStyle.make_button("RAZA: Humano", false, 0.0, 15, 42.0)
	_lobby_self_race_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_self_race_button.tooltip_text = "Cambiar la raza del héroe"
	_lobby_self_race_button.pressed.connect(_on_lobby_cycle_race)
	self_row.add_child(_lobby_self_race_button)
	_lobby_self_class_button = GameStyle.make_button("CLASE: Guerrero", false, 0.0, 15, 42.0)
	_lobby_self_class_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_self_class_button.tooltip_text = "Cambiar la clase del héroe"
	_lobby_self_class_button.pressed.connect(_on_lobby_cycle_class)
	self_row.add_child(_lobby_self_class_button)

	var second_row := HBoxContainer.new()
	second_row.add_theme_constant_override("separation", 10)
	vbox.add_child(second_row)
	_lobby_p2_race_button = GameStyle.make_button("HÉROE 2 · RAZA: Elfo", false, 0.0, 14, 40.0)
	_lobby_p2_race_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_p2_race_button.tooltip_text = "Cambiar la raza del segundo héroe"
	_lobby_p2_race_button.pressed.connect(_on_lobby_cycle_p2_race)
	second_row.add_child(_lobby_p2_race_button)
	_lobby_p2_class_button = GameStyle.make_button("HÉROE 2 · CLASE: Arquero", false, 0.0, 14, 40.0)
	_lobby_p2_class_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_p2_class_button.tooltip_text = "Cambiar la clase del segundo héroe"
	_lobby_p2_class_button.pressed.connect(_on_lobby_cycle_p2_class)
	second_row.add_child(_lobby_p2_class_button)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	vbox.add_child(mode_row)
	_lobby_players_toggle_button = GameStyle.make_button("JUGADORES LOCALES: 1", false, 0.0, 13, 38.0)
	_lobby_players_toggle_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_players_toggle_button.tooltip_text = "1 jugador juega solo (1v1 por defecto); con 2 se comparte la PC."
	_lobby_players_toggle_button.pressed.connect(_on_lobby_cycle_local_players)
	mode_row.add_child(_lobby_players_toggle_button)
	_lobby_bots_button = GameStyle.make_button("BOTS ALIADOS: 0", false, 0.0, 13, 38.0)
	_lobby_bots_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_bots_button.tooltip_text = "Añade héroes aliados controlados por la IA (hasta 4 héroes en total)."
	_lobby_bots_button.pressed.connect(_on_lobby_cycle_local_bots)
	mode_row.add_child(_lobby_bots_button)
	_lobby_enemies_button = GameStyle.make_button("ENEMIGOS: 1", false, 0.0, 13, 38.0)
	_lobby_enemies_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_enemies_button.tooltip_text = "Cantidad de enemigos (1–6). Por defecto 1 en solo (1v1)."
	_lobby_enemies_button.pressed.connect(_on_lobby_cycle_local_enemies)
	mode_row.add_child(_lobby_enemies_button)

	_lobby_desc_label = GameStyle.make_label("", 14, GameStyle.TEXT_MUTED)
	_lobby_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lobby_desc_label.custom_minimum_size = Vector2(0, 44)
	vbox.add_child(_lobby_desc_label)

	_lobby_share_row = HBoxContainer.new()
	_lobby_share_row.add_theme_constant_override("separation", 10)
	_lobby_share_row.visible = false
	vbox.add_child(_lobby_share_row)
	_lobby_code_label = GameStyle.make_label("CÓDIGO DE SALA:", 15, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font())
	_lobby_code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_code_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lobby_share_row.add_child(_lobby_code_label)
	_lobby_copy_code_button = GameStyle.make_button("COPIAR CÓDIGO", false, 150.0, 14, 38.0)
	_lobby_copy_code_button.pressed.connect(_on_lobby_copy_code_pressed)
	_lobby_share_row.add_child(_lobby_copy_code_button)
	_lobby_share_hint_label = GameStyle.make_label("", 12, GameStyle.TEXT_MUTED)
	_lobby_share_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lobby_share_hint_label.visible = false
	vbox.add_child(_lobby_share_hint_label)

	_lobby_status_label = GameStyle.make_label("", 14, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_lobby_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_lobby_status_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	vbox.add_child(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_lobby_leave_button = GameStyle.make_button("SALIR", false, 170.0, 16, 44.0)
	_lobby_leave_button.pressed.connect(_on_lobby_leave_pressed)
	footer.add_child(_lobby_leave_button)
	_lobby_start_button = GameStyle.make_button("INICIAR AVENTURA", true, 210.0, 16, 44.0)
	_lobby_start_button.pressed.connect(_on_lobby_start_pressed)
	footer.add_child(_lobby_start_button)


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

	_pause_restart_button = GameStyle.make_button("REINICIAR PARTIDA", false, 0.0, 18, 46.0)
	_pause_restart_button.pressed.connect(_on_restart_pressed)
	vbox.add_child(_pause_restart_button)

	var main_menu_button := GameStyle.make_button("MENÚ PRINCIPAL", false, 0.0, 18, 46.0)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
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

	_result_menu_button = GameStyle.make_button("MENÚ PRINCIPAL", false, 0.0, 18, 46.0)
	_result_menu_button.pressed.connect(_on_main_menu_pressed)
	vbox.add_child(_result_menu_button)


func _build_disconnect_overlay() -> void:
	var built := _create_overlay(560.0)
	_disconnect_layer = built["layer"] as ColorRect
	_disconnect_layer.visible = false
	var vbox := built["vbox"] as VBoxContainer

	var title := GameStyle.make_label("PARTIDA EN PAUSA", 44, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(title)

	_disconnect_subtitle = GameStyle.make_label("", 17, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_disconnect_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_disconnect_subtitle.custom_minimum_size = Vector2(480.0, 0.0)
	vbox.add_child(_disconnect_subtitle)
	vbox.add_child(GameStyle.make_divider(340.0))

	_disconnect_wait_button = GameStyle.make_button("SEGUIR ESPERANDO", false, 0.0, 17, 46.0)
	_disconnect_wait_button.pressed.connect(_on_disconnect_wait_pressed)
	vbox.add_child(_disconnect_wait_button)

	_disconnect_continue_button = GameStyle.make_button("CONTINUAR SIN EL JUGADOR", true, 0.0, 17, 46.0)
	_disconnect_continue_button.pressed.connect(_on_disconnect_continue_pressed)
	vbox.add_child(_disconnect_continue_button)


func _build_update_overlay() -> void:
	var built := _create_overlay(620.0)
	_update_layer = built["layer"] as ColorRect
	_update_layer.visible = false
	var vbox := built["vbox"] as VBoxContainer
	vbox.add_theme_constant_override("separation", 10)

	var title := GameStyle.make_label("ACTUALIZAR JUEGO", 46, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(title)

	var version_label := GameStyle.make_label(
			"VERSIÓN INSTALADA v%s  ·  RELEASES DE GITHUB" % UpdateService.current_version(),
			13,
			GameStyle.ACCENT,
			HORIZONTAL_ALIGNMENT_CENTER,
			GameStyle.heading_font()
	)
	vbox.add_child(version_label)
	vbox.add_child(GameStyle.make_divider(340.0))

	_update_status_label = GameStyle.make_label("", 17, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_update_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_status_label.custom_minimum_size = Vector2(540.0, 48.0)
	vbox.add_child(_update_status_label)

	var notes_scroll := ScrollContainer.new()
	notes_scroll.custom_minimum_size = Vector2(0.0, 190.0)
	notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	notes_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(notes_scroll)
	_update_notes_label = GameStyle.make_label("", 14, GameStyle.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	_update_notes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_notes_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_notes_label.custom_minimum_size = Vector2(520.0, 0.0)
	notes_scroll.add_child(_update_notes_label)

	_update_progress_bar = ProgressBar.new()
	_update_progress_bar.min_value = 0.0
	_update_progress_bar.max_value = 100.0
	_update_progress_bar.value = 0.0
	_update_progress_bar.show_percentage = true
	_update_progress_bar.custom_minimum_size = Vector2(0.0, 26.0)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.09, 0.075, 0.105)
	background.border_color = Color(0.56, 0.42, 0.2)
	background.border_width_left = 1
	background.border_width_top = 1
	background.border_width_right = 1
	background.border_width_bottom = 1
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.56, 0.185, 0.15)
	fill.border_color = Color(0.78, 0.63, 0.37)
	fill.border_width_top = 1
	_update_progress_bar.add_theme_stylebox_override("background", background)
	_update_progress_bar.add_theme_stylebox_override("fill", fill)
	_update_progress_bar.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_update_progress_bar)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	vbox.add_child(footer)
	_update_close_button = GameStyle.make_button("CERRAR", false, 0.0, 17, 46.0)
	_update_close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_close_button.pressed.connect(_on_update_close_pressed)
	footer.add_child(_update_close_button)
	_update_restart_button = GameStyle.make_button("REINICIAR", true, 0.0, 17, 46.0)
	_update_restart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_restart_button.visible = false
	_update_restart_button.disabled = true
	_update_restart_button.tooltip_text = "Cerrar el juego, instalar la actualización y abrir la nueva versión."
	_update_restart_button.pressed.connect(_on_update_restart_pressed)
	footer.add_child(_update_restart_button)


func _reset_update_overlay() -> void:
	_update_busy = false
	_update_progress = 0.0
	_update_expected_size = 0
	_pending_update_payload.clear()
	_pending_update_platform = ""
	if _update_layer != null:
		_update_layer.visible = false
	if _update_close_button != null:
		_update_close_button.disabled = false
		_update_close_button.text = "CERRAR"
	if _update_restart_button != null:
		_update_restart_button.visible = false
		_update_restart_button.disabled = true
		_update_restart_button.text = "REINICIAR"
	if _menu_update_button != null:
		_menu_update_button.disabled = false


func _stop_menu_update_pulse() -> void:
	if _menu_update_pulse_tween != null and _menu_update_pulse_tween.is_valid():
		_menu_update_pulse_tween.kill()
	_menu_update_pulse_tween = null
	if _menu_update_button != null:
		_menu_update_button.modulate = Color.WHITE


func _cancel_menu_update_highlight() -> void:
	_stop_menu_update_pulse()
	_menu_update_available = false
	_menu_update_latest_version = ""
	_menu_update_checking = false
	if _menu_update_button != null:
		_menu_update_button.text = "ACTUALIZAR"
		_menu_update_button.tooltip_text = "Buscar e instalar la última versión desde GitHub (versión actual v%s)" % UpdateService.current_version()
		GameStyle.set_button_primary(_menu_update_button, false)
		_menu_update_button.modulate = Color.WHITE
	if _menu_update_notice_label != null:
		_menu_update_notice_label.text = ""
		_menu_update_notice_label.visible = false


func _invalidate_menu_update_check() -> void:
	_menu_update_check_generation += 1
	_cancel_menu_update_highlight()


func _start_menu_update_pulse() -> void:
	_stop_menu_update_pulse()
	if _menu_update_button == null:
		return
	_menu_update_button.modulate = Color.WHITE
	_menu_update_pulse_tween = create_tween().set_loops()
	_menu_update_pulse_tween.tween_property(_menu_update_button, "modulate", Color(1.0, 0.82, 0.45, 1.0), 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_menu_update_pulse_tween.tween_property(_menu_update_button, "modulate", Color.WHITE, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _apply_menu_update_available(info: Dictionary) -> void:
	_menu_update_available = true
	_menu_update_latest_version = String(info.get("version", ""))
	var current := String(info.get("current_version", UpdateService.current_version()))
	if _menu_update_button != null:
		_menu_update_button.text = "ACTUALIZAR · v%s" % _menu_update_latest_version
		_menu_update_button.tooltip_text = "Actualización disponible: v%s (instalada v%s). Pulsa para descargar e instalar." % [
			_menu_update_latest_version, current
		]
		GameStyle.set_button_primary(_menu_update_button, true)
	if _menu_update_notice_label != null:
		_menu_update_notice_label.text = "ACTUALIZACIÓN DISPONIBLE · v%s" % _menu_update_latest_version
		_menu_update_notice_label.visible = true
	_start_menu_update_pulse()


func _refresh_menu_update_status() -> void:
	if _menu_update_button == null or _update_service == null:
		return
	_menu_update_check_generation += 1
	var generation := _menu_update_check_generation
	_cancel_menu_update_highlight()
	if screen != Screen.MENU or _update_layer.visible:
		return
	_menu_update_checking = true
	_menu_update_button.tooltip_text = "Buscando actualizaciones..."
	var platform := _update_platform_override if _update_platform_override != "" else UpdateService.current_platform()
	var api_url := _update_api_url if _update_api_url != "" else UpdateService.GITHUB_API_URL
	var info: Dictionary = await _update_service.check_for_update(api_url, platform, _update_current_version_override)
	if generation != _menu_update_check_generation or screen != Screen.MENU or _update_layer.visible:
		return
	_menu_update_checking = false
	if bool(info.get("ok", false)) and bool(info.get("update_available", false)):
		_apply_menu_update_available(info)
	else:
		_cancel_menu_update_highlight()


func _on_menu_update_pressed() -> void:
	if _update_busy:
		return
	_menu_update_check_generation += 1
	_menu_update_checking = false
	_stop_menu_update_pulse()
	_play_sfx(_ui_click_player, 0.02)
	_open_update_overlay()
	_run_update_flow()


func _open_update_overlay() -> void:
	_update_busy = true
	_update_progress = 0.0
	_update_expected_size = 0
	_pending_update_payload.clear()
	_pending_update_platform = ""
	_update_progress_bar.value = 0.0
	_update_progress_bar.visible = true
	_update_notes_label.text = ""
	_update_status_label.text = "Buscando actualizaciones en GitHub..."
	_update_close_button.disabled = true
	_update_close_button.text = "CERRAR"
	_update_restart_button.visible = false
	_update_restart_button.disabled = true
	_update_restart_button.text = "REINICIAR"
	_menu_update_button.disabled = true
	_update_layer.visible = true
	_update_layer.move_to_front()


func _finish_update_flow(message: String) -> void:
	_update_busy = false
	_update_status_label.text = message
	_update_close_button.disabled = false
	_menu_update_button.disabled = false


func _on_update_close_pressed() -> void:
	if _update_busy:
		return
	_play_sfx(_ui_click_player, 0.02)
	_pending_update_payload.clear()
	_pending_update_platform = ""
	_update_layer.visible = false
	if screen == Screen.MENU:
		if _menu_update_auto_check:
			_refresh_menu_update_status()
		elif _menu_update_available:
			_start_menu_update_pulse()
	_menu_update_button.grab_focus()


func _on_update_download_progress(downloaded: int, total: int) -> void:
	var expected := total if total > 0 else _update_expected_size
	if expected <= 0:
		return
	var percent := clampf(float(downloaded) / float(expected) * 100.0, 0.0, 100.0)
	if percent < _update_progress and downloaded < expected:
		return
	_update_progress = maxf(_update_progress, percent)
	_update_progress_bar.value = _update_progress
	_update_status_label.text = "Descargando actualización... %d%% (%.1f / %.1f MB)" % [
		int(_update_progress), float(downloaded) / 1048576.0, float(expected) / 1048576.0
	]


func _run_update_flow() -> void:
	var platform := _update_platform_override if _update_platform_override != "" else UpdateService.current_platform()
	var api_url := _update_api_url if _update_api_url != "" else UpdateService.GITHUB_API_URL
	var info: Dictionary = await _update_service.check_for_update(api_url, platform, _update_current_version_override)
	if not bool(info.get("ok", false)):
		_update_progress_bar.visible = false
		_finish_update_flow("No se pudo comprobar la actualización.\n%s" % String(info.get("error", "Error desconocido.")))
		return
	if not bool(info.get("update_available", false)):
		_update_progress_bar.visible = false
		var current := String(info.get("current_version", UpdateService.current_version()))
		_update_notes_label.text = "Versión instalada: v%s" % current
		_finish_update_flow("Ya tienes la última versión (v%s)." % current)
		return
	var current_version := String(info.get("current_version", UpdateService.current_version()))
	var latest_version := String(info.get("version", ""))
	_update_expected_size = int(info.get("size", 0))
	_update_notes_label.text = "v%s → v%s\n%s" % [
		current_version, latest_version, UpdateService.summarize_notes(String(info.get("notes", "")), 30)
	]
	_update_status_label.text = "Nueva versión v%s disponible. Iniciando descarga..." % latest_version
	var download_path := ProjectSettings.globalize_path("user://updates/%s" % String(info.get("asset_name", "update.bin")))
	var download: Dictionary = await _update_service.download_file(
			String(info.get("download_url", "")), download_path, String(info.get("sha256", "")),
			_update_expected_size, Callable(self, "_on_update_download_progress")
	)
	if not bool(download.get("ok", false)):
		_update_progress_bar.visible = false
		_finish_update_flow("No se pudo descargar la actualización.\n%s" % String(download.get("error", "Error desconocido.")))
		return
	_update_progress_bar.value = 100.0
	_update_status_label.text = "Archivo verificado. Preparando la instalación..."
	var payload: Dictionary = info.duplicate(true)
	payload["download_path"] = download_path
	payload["platform"] = platform
	if platform == "windows":
		var stage_dir := ProjectSettings.globalize_path("user://updates/staged")
		var extracted: Dictionary = UpdateService.extract_windows_update_zip(download_path, stage_dir)
		if not bool(extracted.get("ok", false)):
			_update_progress_bar.visible = false
			_finish_update_flow("No se pudo preparar la actualización.\n%s" % String(extracted.get("error", "Error desconocido.")))
			return
		payload["stage_dir"] = stage_dir
	_mark_update_ready(info, payload, platform)


func _mark_update_ready(info: Dictionary, payload: Dictionary, platform: String) -> void:
	_pending_update_payload = payload.duplicate(true)
	_pending_update_platform = platform
	_update_busy = false
	_update_progress = 100.0
	_update_progress_bar.visible = true
	_update_progress_bar.value = 100.0
	_update_close_button.disabled = false
	_menu_update_button.disabled = false
	var label := "REINICIAR" if platform == "windows" else "INSTALAR"
	_update_restart_button.text = label
	_update_restart_button.tooltip_text = (
		"Cerrar el juego, instalar la actualización y abrir la nueva versión."
		if platform == "windows"
		else "Abrir el instalador de Android para confirmar la actualización."
	)
	_update_restart_button.visible = true
	_update_restart_button.disabled = false
	_update_status_label.text = "Actualización lista. Lee las novedades y pulsa %s." % label
	_update_restart_button.call_deferred("grab_focus")


func _on_update_restart_pressed() -> void:
	if _update_busy or _pending_update_payload.is_empty():
		return
	_play_sfx(_ui_click_player, 0.02)
	_update_busy = true
	_update_restart_button.disabled = true
	_update_close_button.disabled = true
	var platform := _pending_update_platform
	var payload := _pending_update_payload.duplicate(true)
	_update_status_label.text = (
		"Reiniciando para instalar la actualización..."
		if platform == "windows"
		else "Abriendo el instalador de Android..."
	)
	if _update_apply_override.is_valid():
		var override_result: Dictionary = _update_apply_override.call(payload)
		if bool(override_result.get("ok", false)):
			_update_restart_button.visible = false
			_finish_update_flow(String(override_result.get("message", "Actualización preparada.")))
		else:
			_update_progress_bar.visible = false
			_update_restart_button.visible = false
			_finish_update_flow("No se pudo aplicar la actualización.\n%s" % String(override_result.get("error", "Error desconocido.")))
		return
	if platform == "windows":
		await _launch_windows_update(payload)
	else:
		_apply_android_downloaded_update(payload, String(payload.get("download_path", "")))


func _launch_windows_update(payload: Dictionary) -> void:
	var stage_dir := String(payload.get("stage_dir", ""))
	var script_path := ProjectSettings.globalize_path("user://updates/apply_update.ps1")
	var written: Dictionary = UpdateService.write_windows_updater(script_path)
	if not bool(written.get("ok", false)):
		_update_progress_bar.visible = false
		_update_restart_button.disabled = false
		_finish_update_flow("No se pudo preparar el actualizador.\n%s" % String(written.get("error", "Error desconocido.")))
		return
	var install_dir := _update_install_dir_override if _update_install_dir_override != "" else OS.get_executable_path().get_base_dir()
	var log_path := ProjectSettings.globalize_path("user://updates/update.log")
	var launched: Dictionary = UpdateService.launch_windows_updater(script_path, stage_dir, install_dir, OS.get_process_id(), log_path)
	if not bool(launched.get("ok", false)):
		_update_progress_bar.visible = false
		_update_restart_button.disabled = false
		_finish_update_flow("No se pudo iniciar el actualizador.\n%s" % String(launched.get("error", "Error desconocido.")))
		return
	_update_status_label.text = "Reiniciando para instalar la actualización..."
	await get_tree().create_timer(0.9).timeout
	_quit_game()


func _apply_android_downloaded_update(info: Dictionary, download_path: String) -> void:
	var fallback_url := String(info.get("html_url", UpdateService.GITHUB_RELEASES_URL))
	var opened: Dictionary = _update_service.open_android_installer(download_path, fallback_url)
	if bool(opened.get("ok", false)):
		_update_restart_button.visible = false
		_finish_update_flow(String(opened.get("message", "Instalador abierto. Confirma la instalación para actualizar.")))
	else:
		_update_progress_bar.visible = false
		_update_restart_button.disabled = false
		_finish_update_flow("No se pudo abrir el instalador de Android.\n%s" % String(opened.get("error", "Error desconocido.")))


func _build_saved_rooms_overlay() -> void:
	var built := _create_overlay(720.0)
	_rooms_layer = built["layer"] as ColorRect
	_rooms_layer.visible = false
	var vbox := built["vbox"] as VBoxContainer
	vbox.add_theme_constant_override("separation", 10)
	var title := GameStyle.make_label("SALAS GUARDADAS", 46, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.title_font())
	vbox.add_child(title)
	var subtitle := GameStyle.make_label("CÓDIGOS Y DIRECCIONES EN ESTE EQUIPO", 14, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, GameStyle.heading_font())
	vbox.add_child(subtitle)
	vbox.add_child(GameStyle.make_divider(340.0))
	var desc := GameStyle.make_label(
			"Añade una sala con el código que te compartan (REINOS-XXXX-XXXX-XXXX) o con IP:puerto. Se guardan en este equipo para no volver a escribirla.",
			14, GameStyle.TEXT_MUTED
	)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc)
	var form := HBoxContainer.new()
	form.add_theme_constant_override("separation", 8)
	vbox.add_child(form)
	_rooms_code_edit = GameStyle.make_line_edit("", 260.0, 15)
	_rooms_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rooms_code_edit.placeholder_text = "Código REINOS-… o IP:puerto"
	_rooms_code_edit.text_submitted.connect(func(_text: String) -> void: _on_saved_rooms_add_pressed())
	form.add_child(_rooms_code_edit)
	_rooms_name_edit = GameStyle.make_line_edit("", 170.0, 15)
	_rooms_name_edit.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rooms_name_edit.placeholder_text = "Nombre (opcional)"
	form.add_child(_rooms_name_edit)
	_rooms_add_button = GameStyle.make_button("AÑADIR", true, 110.0, 15, 40.0)
	_rooms_add_button.pressed.connect(_on_saved_rooms_add_pressed)
	form.add_child(_rooms_add_button)
	_rooms_feedback_label = GameStyle.make_label("", 13, GameStyle.TEXT_MUTED)
	_rooms_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rooms_feedback_label.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(_rooms_feedback_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 230.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)
	_rooms_list_box = VBoxContainer.new()
	_rooms_list_box.add_theme_constant_override("separation", 8)
	_rooms_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rooms_list_box)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	vbox.add_child(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_rooms_close_button = GameStyle.make_button("CERRAR", false, 180.0, 16, 44.0)
	_rooms_close_button.pressed.connect(_on_saved_rooms_close_pressed)
	footer.add_child(_rooms_close_button)


func _load_saved_rooms() -> void:
	_saved_rooms = SavedRoomsStore.load_rooms(saved_rooms_path)


func _on_menu_saved_rooms_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_open_saved_rooms()


func _open_saved_rooms() -> void:
	_rooms_code_edit.text = ""
	_rooms_name_edit.text = ""
	_rooms_feedback_label.text = ""
	_rooms_feedback_label.add_theme_color_override("font_color", GameStyle.TEXT_MUTED)
	_refresh_saved_rooms()
	_rooms_layer.visible = true
	_rooms_layer.move_to_front()
	_rooms_code_edit.call_deferred("grab_focus")


func _close_saved_rooms(restore_focus: bool = true) -> void:
	if _rooms_layer != null:
		_rooms_layer.visible = false
	if restore_focus and _menu_saved_rooms_button != null:
		_menu_saved_rooms_button.call_deferred("grab_focus")


func _on_saved_rooms_close_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_close_saved_rooms()


func _set_rooms_feedback(message: String, is_error: bool) -> void:
	_rooms_feedback_label.text = message
	_rooms_feedback_label.add_theme_color_override("font_color", GameStyle.TEAM_RED if is_error else GameStyle.ACCENT_GOLD)


func _refresh_saved_rooms() -> void:
	if _rooms_list_box == null:
		return
	for child in _rooms_list_box.get_children():
		_rooms_list_box.remove_child(child)
		child.free()
	if _saved_rooms.is_empty():
		var empty := GameStyle.make_label("No hay salas guardadas todavía. Añade un código o una dirección IP:puerto.", 14, GameStyle.TEXT_MUTED)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(0, 40)
		_rooms_list_box.add_child(empty)
		return
	for room_variant in _saved_rooms:
		var room: Dictionary = room_variant
		var ip := String(room.get("ip", ""))
		var port := int(room.get("port", 7777))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 0)
		info.add_child(GameStyle.make_label(String(room.get("name", "Sala")), 15, GameStyle.ACCENT_GOLD, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font()))
		var address := "%s:%d" % [ip, port]
		var stored_code := String(room.get("code", ""))
		if stored_code != "":
			address += "  ·  " + stored_code
		info.add_child(GameStyle.make_label(address, 12, GameStyle.TEXT_MUTED))
		row.add_child(info)
		var join_button := GameStyle.make_button("UNIRSE", true, 110.0, 14, 36.0)
		join_button.pressed.connect(_on_saved_room_join_pressed.bind(ip, port))
		row.add_child(join_button)
		var delete_button := GameStyle.make_button("ELIMINAR", false, 110.0, 14, 36.0)
		delete_button.pressed.connect(_on_saved_room_delete_pressed.bind(ip, port))
		row.add_child(delete_button)
		_rooms_list_box.add_child(row)


func _on_saved_rooms_add_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	var parsed := RoomCode.parse_address(_rooms_code_edit.text)
	if not bool(parsed.get("ok", false)):
		_set_rooms_feedback(String(parsed.get("error", "El código o la dirección no son válidos.")), true)
		return
	var ip := String(parsed.get("ip", ""))
	var port := int(parsed.get("port", OnlineSession.DEFAULT_PORT))
	var existed := false
	for room_variant in _saved_rooms:
		var room: Dictionary = room_variant
		if String(room.get("ip", "")) == ip and int(room.get("port", 0)) == port:
			existed = true
			break
	_saved_rooms = SavedRoomsStore.upsert_room(_saved_rooms, _rooms_name_edit.text, ip, port)
	var save_error := SavedRoomsStore.save_rooms(_saved_rooms, saved_rooms_path)
	if save_error != OK:
		_set_rooms_feedback("No se pudo guardar la sala (%s)." % error_string(save_error), true)
		return
	_rooms_code_edit.text = ""
	_rooms_name_edit.text = ""
	_set_rooms_feedback("Sala actualizada." if existed else "Sala añadida. Pulsa UNIRSE cuando quieras.", false)
	_refresh_saved_rooms()
	_rooms_code_edit.grab_focus()


func _on_saved_room_join_pressed(ip: String, port: int) -> void:
	if not RoomCode.is_valid_ipv4(ip) or port < 1 or port > 65535:
		return
	_close_saved_rooms(false)
	_menu_ip_edit.text = ip
	_menu_port_edit.text = str(port)
	_saved_rooms = SavedRoomsStore.touch_room(_saved_rooms, ip, port)
	SavedRoomsStore.save_rooms(_saved_rooms, saved_rooms_path)
	_on_menu_join_pressed()


func _on_saved_room_delete_pressed(ip: String, port: int) -> void:
	_play_sfx(_ui_click_player, 0.02)
	_saved_rooms = SavedRoomsStore.remove_room(_saved_rooms, ip, port)
	var save_error := SavedRoomsStore.save_rooms(_saved_rooms, saved_rooms_path)
	if save_error != OK:
		_set_rooms_feedback("No se pudo guardar la sala (%s)." % error_string(save_error), true)
		return
	_set_rooms_feedback("Sala eliminada.", false)
	_refresh_saved_rooms()


func _try_open_host_port(port: int) -> Dictionary:
	if not _upnp_result_override.is_empty():
		return _upnp_result_override.duplicate(true)
	if DisplayServer.get_name() == "headless":
		return {"ok": false, "external_ip": "", "port": port, "error": "UPnP no disponible en modo headless."}
	if _port_mapper == null:
		_port_mapper = PortMapper.new()
	return _port_mapper.open_port(port)


func _close_host_port_mapping() -> void:
	if _port_mapper != null:
		_port_mapper.close_port()
	_host_port_mapping = {}
	_host_room_code = ""
	_host_port = 0


func _local_ipv4() -> String:
	for ip in IP.get_local_addresses():
		if RoomCode.is_valid_ipv4(ip) and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			return ip
	return "127.0.0.1"


func _make_host_room_code(port: int) -> String:
	var ip := ""
	if bool(_host_port_mapping.get("ok", false)):
		var external := String(_host_port_mapping.get("external_ip", ""))
		if RoomCode.is_valid_ipv4(external):
			ip = external
	if ip == "":
		ip = _local_ipv4()
	return RoomCode.encode(ip, port)


func _on_lobby_copy_code_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	if _host_room_code == "":
		return
	DisplayServer.clipboard_set(_host_room_code)
	_lobby_share_hint_label.text = "Código copiado al portapapeles. Compártelo con tus amigos."
	_lobby_share_hint_label.add_theme_color_override("font_color", GameStyle.ACCENT_GOLD)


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


# --- Online session, lobby and co-op adventure flow ---

func _connect_online_signals() -> void:
	_online.lobby_updated.connect(_on_online_lobby_updated)
	_online.match_started.connect(_on_online_match_started)
	_online.snapshot_received.connect(_on_online_snapshot)
	_online.intent_received.connect(_on_online_intent)
	_online.peer_left.connect(_on_online_peer_left)
	_online.player_reconnected.connect(_on_online_player_reconnected)
	_online.reconnected.connect(_on_online_reconnected)
	_online.connection_failed.connect(_on_online_connection_failed)
	_online.disconnected_from_server.connect(_on_online_disconnected)
	_online.error_message.connect(_on_online_message)


func _parse_port() -> int:
	var port := int(_menu_port_edit.text.strip_edges()) if _menu_port_edit != null else 0
	if port <= 0 or port > 65535:
		port = OnlineSession.DEFAULT_PORT
	return port


func _local_ip_hint() -> String:
	var ip := _local_ipv4()
	return ip if ip != "127.0.0.1" else "tu IP local"


func _on_menu_host_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_close_host_port_mapping()
	var port := _parse_port()
	_last_port_text = str(port)
	var err := _online.host_game(port)
	if err != OK:
		_menu_status_label.text = "No se pudo abrir el puerto %d (%s)." % [port, error_string(err)]
		return
	_host_port = port
	_host_port_mapping = _try_open_host_port(port)
	_host_room_code = _make_host_room_code(port)
	_menu_status_label.text = ""
	_lobby_local = false
	_open_lobby()


func _on_menu_join_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	var ip := _menu_ip_edit.text.strip_edges()
	if ip == "":
		ip = "127.0.0.1"
		_menu_ip_edit.text = ip
	var port := _parse_port()
	_last_port_text = str(port)
	var err := _online.join_game(ip, port)
	if err != OK:
		_menu_status_label.text = "No se pudo iniciar la conexión (%s)." % error_string(err)
		return
	_menu_status_label.text = "Conectando a %s:%d..." % [ip, port]


func _on_menu_adventure_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	_lobby_local = true
	_lobby_local_players = 1
	_lobby_local_bots = 0
	_lobby_local_enemies = 1
	_lobby_self_race = 0
	_lobby_self_class_index = 0
	_lobby_p2_race = AdventureData.DEFAULT_COMPANION_RACE
	_lobby_p2_class_index = AdventureData.DEFAULT_COMPANION_CLASS
	_open_lobby()


func _open_lobby() -> void:
	_cancel_auto_end()
	_reset_update_overlay()
	_invalidate_menu_update_check()
	screen = Screen.LOBBY
	_menu_layer.visible = false
	_pause_layer.visible = false
	_result_layer.visible = false
	if _settings_layer != null:
		_settings_layer.visible = false
	if _rooms_layer != null:
		_rooms_layer.visible = false
	_lobby_layer.visible = true
	_refresh_lobby()
	_update_ui()
	if _lobby_local or _online.is_host:
		_lobby_start_button.call_deferred("grab_focus")
	else:
		_lobby_self_race_button.call_deferred("grab_focus")


func _refresh_lobby() -> void:
	if _lobby_players_box == null:
		return
	for child in _lobby_players_box.get_children():
		_lobby_players_box.remove_child(child)
		child.free()
	if _lobby_local:
		_lobby_local_players = 2 if _lobby_local_players >= 2 else 1
		_lobby_local_bots = clampi(_lobby_local_bots, 0, maxi(0, AdventureData.MAX_PLAYERS - _lobby_local_players))
		_lobby_local_enemies = clampi(_lobby_local_enemies, 1, BattlefieldGenerator.MAX_ENEMIES)
		var class1: int = int(AdventureData.CLASS_ORDER[_lobby_self_class_index])
		var class2: int = int(AdventureData.CLASS_ORDER[_lobby_p2_class_index])
		var heroes := _local_lobby_heroes()
		_lobby_title.text = "SALA DE HÉROES"
		var side_text := "1 JUGADOR" if _lobby_local_players <= 1 else "2 JUGADORES EN LA MISMA PC"
		if _lobby_local_bots > 0:
			side_text += " + %d BOT%s" % [_lobby_local_bots, "" if _lobby_local_bots == 1 else "S"]
		_lobby_subtitle.text = "AVENTURA LOCAL · %s · %dv%d" % [side_text, heroes.size(), _lobby_local_enemies]
		_lobby_players_box.add_child(_make_lobby_row(
				{"name": "Jugador 1", "race": _lobby_self_race, "unit_class": class1, "tag": "TÚ"},
				false
		))
		if _lobby_local_players >= 2:
			_lobby_players_box.add_child(_make_lobby_row(
					{"name": "Jugador 2", "race": _lobby_p2_race, "unit_class": class2, "tag": "MISMA PC"},
					false
			))
		for index in _lobby_local_bots:
			var bot := _local_lobby_bot_spec(index)
			_lobby_players_box.add_child(_make_lobby_row(
					{"name": "Bot %d" % (index + 1), "race": int(bot["race"]), "unit_class": int(bot["unit_class"]), "tag": "IA"},
					false
			))
		_lobby_self_race_button.text = "RAZA: %s" % AdventureData.race_name(_lobby_self_race)
		_lobby_self_class_button.text = "CLASE: %s" % TacticsGame.class_name_for(class1)
		var show_second_selectors := _lobby_local_players >= 2 or _lobby_local_bots >= 1
		_lobby_p2_race_button.visible = show_second_selectors
		_lobby_p2_class_button.visible = show_second_selectors
		var second_prefix := "P2" if _lobby_local_players >= 2 else "BOT 1"
		_lobby_p2_race_button.text = "%s · RAZA: %s" % [second_prefix, AdventureData.race_name(_lobby_p2_race)]
		_lobby_p2_class_button.text = "%s · CLASE: %s" % [second_prefix, TacticsGame.class_name_for(class2)]
		_lobby_players_toggle_button.visible = true
		_lobby_players_toggle_button.text = "JUGADORES LOCALES: %d" % _lobby_local_players
		_lobby_bots_button.visible = true
		_lobby_bots_button.text = "BOTS ALIADOS: %d" % _lobby_local_bots
		_lobby_bots_button.tooltip_text = "Bots aliados controlados por la IA (0–%d). El Bot 1 usa la fila de abajo." % maxi(0, AdventureData.MAX_PLAYERS - _lobby_local_players)
		_lobby_enemies_button.visible = true
		_lobby_enemies_button.text = "ENEMIGOS: %d" % _lobby_local_enemies
		_lobby_enemies_button.tooltip_text = "Enemigos (1–%d). Por defecto %d." % [BattlefieldGenerator.MAX_ENEMIES, maxi(1, _lobby_local_players)]
		_lobby_desc_label.text = "%s  ·  %s: %s\n%s" % [
			AdventureData.race_desc(_lobby_self_race),
			TacticsGame.class_name_for(class1),
			AdventureData.class_desc(class1),
			"Mago: casillas violetas para invocar Espíritus (máx. 2). Solo: 1v1 por defecto; añade bots aliados o enemigos con los botones. El Bot 1 usa la fila de abajo; los demás, plantillas.",
		]
		_lobby_status_label.text = "Enfrentamiento %dv%d · pulsa INICIAR AVENTURA." % [heroes.size(), _lobby_local_enemies]
		_lobby_share_row.visible = false
		_lobby_share_hint_label.visible = false
		_lobby_start_button.visible = true
		_lobby_start_button.disabled = false
		_lobby_start_button.text = "INICIAR AVENTURA"
		return
	_lobby_p2_race_button.visible = false
	_lobby_p2_class_button.visible = false
	_lobby_players_toggle_button.visible = false
	_lobby_bots_button.visible = false
	_lobby_enemies_button.visible = false
	var players: Array = _online.lobby_payload()["players"]
	var my_entry: Dictionary = {}
	for entry_variant in players:
		var entry: Dictionary = (entry_variant as Dictionary).duplicate()
		var is_self := int(entry["id"]) == _online.local_id
		if is_self:
			my_entry = entry
		_lobby_players_box.add_child(_make_lobby_row(entry, is_self))
	if not my_entry.is_empty():
		_lobby_self_race = clampi(int(my_entry["race"]), 0, AdventureData.RACES.size() - 1)
		var found := AdventureData.CLASS_ORDER.find(int(my_entry["unit_class"]))
		_lobby_self_class_index = found if found >= 0 else 0
	else:
		_lobby_self_race = clampi(_lobby_self_race, 0, AdventureData.RACES.size() - 1)
		_lobby_self_class_index = clampi(_lobby_self_class_index, 0, AdventureData.CLASS_ORDER.size() - 1)
	_lobby_title.text = "SALA DE HÉROES"
	_lobby_subtitle.text = "AVENTURA EN LÍNEA · %s" % ("ANFITRIÓN" if _online.is_host else "INVITADO")
	_lobby_self_race_button.text = "RAZA: %s" % AdventureData.race_name(_lobby_self_race)
	_lobby_self_class_button.text = "CLASE: %s" % TacticsGame.class_name_for(int(AdventureData.CLASS_ORDER[_lobby_self_class_index]))
	var lobby_class: int = int(AdventureData.CLASS_ORDER[_lobby_self_class_index])
	_lobby_desc_label.text = "%s  ·  %s: %s\n%s" % [
		AdventureData.race_desc(_lobby_self_race),
		TacticsGame.class_name_for(lobby_class),
		AdventureData.class_desc(lobby_class),
		"Mago: casillas violetas para invocar Espíritus (máx. 2). Si el anfitrión inicia solo, se añade un compañero IA (Elfo Arquero) para el 2v2.",
	]
	var host := _online.is_host
	_lobby_start_button.visible = host
	_lobby_start_button.disabled = not host
	_lobby_start_button.text = "INICIAR AVENTURA"
	_lobby_share_row.visible = host
	_lobby_share_hint_label.visible = host
	if host:
		_lobby_code_label.text = "CÓDIGO DE SALA: %s" % (_host_room_code if _host_room_code != "" else "no disponible")
		_lobby_copy_code_button.disabled = _host_room_code == ""
		_lobby_share_hint_label.add_theme_color_override("font_color", GameStyle.TEXT_MUTED)
		if bool(_host_port_mapping.get("ok", false)):
			_lobby_status_label.text = "Puerto %s · UPnP activo · %d/%d héroes" % [
				_last_port_text, players.size(), AdventureData.MAX_PLAYERS
			]
			_lobby_share_hint_label.text = "Código listo. Tus amigos lo pegan en SALAS GUARDADAS → AÑADIR SALA."
		else:
			_lobby_status_label.text = "Puerto %s · UPnP no disponible · %d/%d héroes" % [
				_last_port_text, players.size(), AdventureData.MAX_PLAYERS
			]
			_lobby_share_hint_label.text = "No se pudo abrir el puerto automáticamente. Para jugar por Internet, abre el puerto UDP %s en tu router; el código usa tu IP local (%s)." % [
				_last_port_text, _local_ipv4()
			]
	else:
		_lobby_status_label.text = "Conectado como %s · esperando a que el anfitrión inicie la aventura..." % String(my_entry.get("name", "Jugador"))


func _make_lobby_row(entry: Dictionary, is_self: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_text := String(entry.get("name", "Jugador")) + (" · TÚ" if is_self else "")
	var name_label := GameStyle.make_label(
			name_text, 16, GameStyle.ACCENT if is_self else GameStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font()
	)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var info := "%s · %s" % [
		AdventureData.race_name(int(entry.get("race", 0))),
		TacticsGame.class_name_for(int(entry.get("unit_class", 0))),
	]
	row.add_child(GameStyle.make_label(info, 15, GameStyle.TEXT_MUTED))
	var tag := String(entry.get("tag", "ANFITRIÓN" if bool(entry.get("host", false)) else ""))
	if tag != "":
		row.add_child(GameStyle.make_label(tag, 12, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_LEFT, GameStyle.heading_font()))
	return row


func _on_lobby_cycle_race() -> void:
	_play_sfx(_ui_click_player, 0.02)
	var next_race := (_lobby_self_race + 1) % AdventureData.RACES.size()
	_apply_self_pick(next_race, int(AdventureData.CLASS_ORDER[_lobby_self_class_index]))


func _on_lobby_cycle_class() -> void:
	_play_sfx(_ui_click_player, 0.02)
	var next_index := (_lobby_self_class_index + 1) % AdventureData.CLASS_ORDER.size()
	_apply_self_pick(_lobby_self_race, int(AdventureData.CLASS_ORDER[next_index]))


func _apply_self_pick(race: int, class_id: int) -> void:
	_lobby_self_race = clampi(race, 0, AdventureData.RACES.size() - 1)
	var found := AdventureData.CLASS_ORDER.find(class_id)
	_lobby_self_class_index = found if found >= 0 else 0
	if _lobby_local:
		_refresh_lobby()
	else:
		_online.pick_local(_lobby_self_race, int(AdventureData.CLASS_ORDER[_lobby_self_class_index]))


func _on_lobby_cycle_p2_race() -> void:
	_play_sfx(_ui_click_player, 0.02)
	if not _lobby_local:
		return
	_lobby_p2_race = (_lobby_p2_race + 1) % AdventureData.RACES.size()
	_refresh_lobby()


func _on_lobby_cycle_p2_class() -> void:
	_play_sfx(_ui_click_player, 0.02)
	if not _lobby_local:
		return
	_lobby_p2_class_index = (_lobby_p2_class_index + 1) % AdventureData.CLASS_ORDER.size()
	_refresh_lobby()


func _local_lobby_bot_spec(index: int) -> Dictionary:
	if _lobby_local_players <= 1 and index == 0:
		return {
			"race": _lobby_p2_race,
			"unit_class": int(AdventureData.CLASS_ORDER[_lobby_p2_class_index]),
		}
	var loadouts: Array[Dictionary] = AdventureData.BOT_LOADOUTS
	var loadout: Dictionary = loadouts[clampi(index, 0, loadouts.size() - 1)]
	return {"race": int(loadout["race"]), "unit_class": int(loadout["unit_class"])}


func _local_lobby_heroes() -> Array[Dictionary]:
	var heroes: Array[Dictionary] = [{
		"owner_id": 1,
		"race": _lobby_self_race,
		"unit_class": int(AdventureData.CLASS_ORDER[_lobby_self_class_index]),
	}]
	if _lobby_local_players >= 2:
		heroes.append({
			"owner_id": 2,
			"race": _lobby_p2_race,
			"unit_class": int(AdventureData.CLASS_ORDER[_lobby_p2_class_index]),
		})
	for index in _lobby_local_bots:
		var bot := _local_lobby_bot_spec(index)
		heroes.append({
			"owner_id": AdventureData.AI_OWNER_ID,
			"race": int(bot["race"]),
			"unit_class": int(bot["unit_class"]),
		})
	return heroes


func _on_lobby_cycle_local_players() -> void:
	_play_sfx(_ui_click_player, 0.02)
	if not _lobby_local:
		return
	var enemies_were_default := _lobby_local_enemies == maxi(1, _lobby_local_players)
	_lobby_local_players = 2 if _lobby_local_players <= 1 else 1
	_lobby_local_bots = mini(_lobby_local_bots, maxi(0, AdventureData.MAX_PLAYERS - _lobby_local_players))
	if enemies_were_default:
		_lobby_local_enemies = maxi(1, _lobby_local_players)
	_refresh_lobby()


func _on_lobby_cycle_local_bots() -> void:
	_play_sfx(_ui_click_player, 0.02)
	if not _lobby_local:
		return
	var max_bots := maxi(0, AdventureData.MAX_PLAYERS - _lobby_local_players)
	_lobby_local_bots = 0 if _lobby_local_bots >= max_bots else _lobby_local_bots + 1
	_refresh_lobby()


func _on_lobby_cycle_local_enemies() -> void:
	_play_sfx(_ui_click_player, 0.02)
	if not _lobby_local:
		return
	_lobby_local_enemies = 1 if _lobby_local_enemies >= BattlefieldGenerator.MAX_ENEMIES else _lobby_local_enemies + 1
	_refresh_lobby()


func _on_lobby_leave_pressed() -> void:
	_play_sfx(_ui_click_player, 0.02)
	if _lobby_local:
		_show_menu()
	else:
		_show_menu("Has salido de la sala.")


func _on_lobby_start_pressed() -> void:
	if _lobby_local:
		_play_sfx(_ui_click_player, 0.02)
		var heroes := _local_lobby_heroes()
		_start_local_adventure(heroes, _pick_adventure_seed(), _lobby_local_enemies)
		return
	if _online.is_host:
		_play_sfx(_ui_click_player, 0.02)
		_reset_disconnect_pause()
		var heroes: Array[Dictionary] = []
		for entry_variant in _online.lobby_payload()["players"]:
			var entry: Dictionary = entry_variant
			heroes.append({"owner_id": int(entry["id"]), "race": int(entry["race"]), "unit_class": int(entry["unit_class"])})
		if heroes.size() == 1:
			heroes.append({
				"owner_id": AdventureData.AI_OWNER_ID,
				"race": AdventureData.DEFAULT_COMPANION_RACE,
				"unit_class": AdventureData.DEFAULT_COMPANION_CLASS,
			})
		_adventure_hero_specs = heroes.duplicate(true)
		var adv := AdventureGame.new()
		adv.reset_adventure(_pick_adventure_seed(), heroes)
		log_lines = _initial_adventure_log(adv)
		var snapshot := _make_adventure_snapshot(adv, false, {})
		_online.start_match(snapshot)


func _initial_adventure_log(adv: AdventureGame) -> Array[String]:
	var lines: Array[String] = ["Ronda %d · Por iniciativa" % adv.round_number(), "Campo procedural · semilla %d" % adv.map_seed]
	var order_text: Array[String] = []
	for unit_id in adv.turn_order:
		var unit := adv.unit_by_id(unit_id)
		if unit != null and unit.is_alive():
			order_text.append("%s (INIC %d)" % [_adventure_unit_title(unit), unit.initiative])
	if not order_text.is_empty():
		lines.append("Orden: %s." % ", ".join(order_text))
	var ai_allies: Array[String] = []
	for unit in adv.units:
		if unit.is_alive() and unit.kind == TacticsUnit.Kind.HERO and unit.owner_id == AdventureData.AI_OWNER_ID:
			ai_allies.append(unit.label)
	if ai_allies.size() == 1:
		lines.append("Compañero controlado por la IA: %s." % ai_allies[0])
	elif ai_allies.size() > 1:
		lines.append("Bots aliados controlados por la IA: %s." % ", ".join(ai_allies))
	return lines


func _pick_adventure_seed() -> int:
	if _adventure_seed_override >= 0:
		return _adventure_seed_override
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng.randi_range(1, 2147483646)


func _make_adventure_snapshot(adv: AdventureGame, busy: bool, event: Dictionary) -> Dictionary:
	var snapshot := adv.to_snapshot()
	snapshot["log"] = log_lines.duplicate()
	snapshot["busy"] = busy
	snapshot["event"] = event
	snapshot["paused"] = _adventure_paused
	snapshot["paused_owners"] = _adventure_paused_owners.duplicate()
	snapshot["paused_names"] = _paused_owner_names()
	return snapshot


func _broadcast_adventure_snapshot(event: Dictionary) -> void:
	if mode != GameMode.ONLINE_ADVENTURE or _online == null or not _online.is_host:
		return
	var adv := game as AdventureGame
	if adv == null:
		return
	_online.broadcast_snapshot(_make_adventure_snapshot(adv, _adventure_busy, event))


func _prepare_adventure_screen() -> void:
	_cancel_auto_end()
	_clear_turn_banner()
	board_view.clear_effects()
	_flipped = false
	_menu_layer.visible = false
	_lobby_layer.visible = false
	_pause_layer.visible = false
	_result_layer.visible = false
	if _settings_layer != null:
		_settings_layer.visible = false
	_rebind_action = &""
	screen = Screen.GAME
	phase = Phase.NONE
	_clear_selection()
	_update_hint_labels()
	_duck_music(false)
	_play_music()


func _start_local_adventure(heroes: Array[Dictionary], adv_seed: int, p_enemy_count: int = -1) -> void:
	_cancel_adventure_flow()
	_reset_disconnect_pause()
	_adventure_hero_specs = heroes.duplicate(true)
	_adventure_enemy_count = p_enemy_count
	var adv := AdventureGame.new()
	adv.reset_adventure(adv_seed, heroes, p_enemy_count)
	game = adv
	mode = GameMode.LOCAL_ADVENTURE
	_my_player_id = 1
	_adventure_busy = false
	_adventure_enemy_running = false
	log_lines.clear()
	for line in _initial_adventure_log(adv):
		log_lines.append(line)
	_prepare_adventure_screen()
	_play_sfx(_turn_player, 0.0)
	_sync_board()
	_update_ui()
	_show_turn_banner_for_active()
	_begin_adventure_turn_flow({"kind": "start"})


func _on_online_match_started(snapshot: Dictionary) -> void:
	_cancel_adventure_flow()
	_reset_disconnect_pause()
	var adv := AdventureGame.new()
	adv.apply_snapshot(snapshot)
	game = adv
	mode = GameMode.ONLINE_ADVENTURE
	_my_player_id = _online.local_id if _online.local_id > 0 else 1
	log_lines.clear()
	for line in snapshot.get("log", []):
		log_lines.append(String(line))
	_adventure_busy = bool(snapshot.get("busy", false)) and not _online.is_host
	_adventure_enemy_running = false
	_adventure_ally_running = false
	_prepare_adventure_screen()
	_play_sfx(_turn_player, 0.0)
	_sync_board()
	_update_ui()
	_show_turn_banner_for_active()
	if _online.is_host:
		_begin_adventure_turn_flow({"kind": "start"})


func _on_online_lobby_updated(_payload: Dictionary) -> void:
	if screen == Screen.MENU and _online.in_lobby:
		_lobby_local = false
		_open_lobby()
	elif screen == Screen.LOBBY and not _lobby_local:
		_refresh_lobby()


func _on_online_connection_failed(reason: String) -> void:
	if screen == Screen.LOBBY and not _lobby_local:
		_show_menu(reason)
	elif _menu_status_label != null:
		_menu_status_label.text = reason


func _on_online_disconnected(reason: String) -> void:
	_cancel_adventure_flow()
	_show_menu(reason)


func _on_online_message(text: String) -> void:
	if _menu_status_label != null and screen == Screen.MENU:
		_menu_status_label.text = text


func _on_online_intent(peer_id: int, intent: Dictionary) -> void:
	if mode == GameMode.ONLINE_ADVENTURE and _online.is_host:
		_server_apply_adventure_action(peer_id, intent)


func _on_online_peer_left(owner_id: int) -> void:
	if screen != Screen.GAME or mode != GameMode.ONLINE_ADVENTURE or not _online.is_host:
		return
	var adv := game as AdventureGame
	if adv == null or adv.winner != -1:
		return
	if _adventure_paused_owners.has(owner_id):
		return
	_adventure_paused_owners.append(owner_id)
	_adventure_paused = true
	_adventure_wait_confirmed = false
	_cancel_adventure_flow()
	_clear_selection()
	if _pause_layer != null:
		_pause_layer.visible = false
	if _settings_layer != null:
		_settings_layer.visible = false
	_rebind_action = &""
	_duck_music(true)
	_append_log("%s se desconectó; la partida queda en pausa." % _player_display_name(owner_id))
	_sync_board()
	_update_ui()
	_refresh_disconnect_overlay()
	_broadcast_adventure_snapshot({"kind": "paused", "owner_id": owner_id})


func _on_online_player_reconnected(owner_id: int, peer_id: int) -> void:
	if screen != Screen.GAME or mode != GameMode.ONLINE_ADVENTURE or not _online.is_host:
		return
	var adv := game as AdventureGame
	if adv == null:
		return
	if not _adventure_paused_owners.has(owner_id):
		_online.send_reconnected(peer_id, owner_id, _make_adventure_snapshot(adv, _adventure_busy, {"kind": "resync"}))
		return
	_adventure_paused_owners.erase(owner_id)
	_adventure_paused = not _adventure_paused_owners.is_empty()
	var player_name := _player_display_name(owner_id)
	_append_log("%s se reconectó; la partida continúa." % player_name)
	if _adventure_paused:
		_refresh_disconnect_overlay()
		_update_ui()
		var paused_snapshot := _make_adventure_snapshot(adv, false, {"kind": "paused"})
		_online.send_reconnected(peer_id, owner_id, paused_snapshot)
		_broadcast_adventure_snapshot({"kind": "paused"})
		return
	_adventure_wait_confirmed = false
	_paused_display_names.clear()
	_duck_music(false)
	_clear_selection()
	_sync_board()
	_update_ui()
	_refresh_disconnect_overlay()
	var snapshot_for_player := _make_adventure_snapshot(adv, _adventure_busy, {"kind": "resumed"})
	_online.send_reconnected(peer_id, owner_id, snapshot_for_player)
	_begin_adventure_turn_flow({"kind": "resumed"})


func _on_online_reconnected(owner_id: int, snapshot: Dictionary) -> void:
	_cancel_adventure_flow()
	_reset_disconnect_pause()
	var adv := AdventureGame.new()
	adv.apply_snapshot(snapshot)
	game = adv
	mode = GameMode.ONLINE_ADVENTURE
	_my_player_id = owner_id
	log_lines.clear()
	for line in snapshot.get("log", []):
		log_lines.append(String(line))
	_adventure_busy = bool(snapshot.get("busy", false))
	_adventure_enemy_running = false
	_adventure_ally_running = false
	_load_pause_from_snapshot(snapshot)
	_prepare_adventure_screen()
	_play_sfx(_turn_player, 0.0)
	_sync_board()
	_update_ui()
	_refresh_disconnect_overlay()
	if _adventure_paused:
		_duck_music(true)
	else:
		_show_turn_banner_for_active()
	if adv.winner != -1 and not _result_layer.visible:
		_show_result_overlay()


func _on_online_snapshot(snapshot: Dictionary) -> void:
	if screen != Screen.GAME or mode != GameMode.ONLINE_ADVENTURE or not _online.is_client():
		return
	var adv := game as AdventureGame
	if adv == null:
		return
	var previous_active_id := adv.active_unit_id
	adv.apply_snapshot(snapshot)
	log_lines.clear()
	for line in snapshot.get("log", []):
		log_lines.append(String(line))
	_adventure_busy = bool(snapshot.get("busy", false))
	_load_pause_from_snapshot(snapshot)
	_refresh_disconnect_overlay()
	if _adventure_paused:
		_duck_music(true)
		_clear_selection()
		_sync_board()
		_update_ui()
		return
	_duck_music(false)
	var event: Dictionary = (snapshot.get("event", {}) as Dictionary).duplicate()
	_clear_selection()
	_play_adventure_event(event)
	if adv.active_unit_id >= 0 and adv.active_unit_id != previous_active_id:
		_show_turn_banner_for_active()
	var event_kind := str(event.get("kind", ""))
	var candidate_id := -1
	if event_kind == "move" or event_kind == "attack" or event_kind == "ability":
		candidate_id = int(event.get("unit_id", -1))
	if candidate_id >= 0 and not _adventure_busy and adv.winner == -1:
		var acted := adv.unit_by_id(candidate_id)
		if acted != null and acted.is_alive() and not acted.done and adv.is_active_unit(acted) and _is_my_adventure_unit(acted):
			_select_unit(acted)
	_sync_board()
	_update_ui()
	if adv.winner != -1 and not _result_layer.visible:
		_show_result_overlay()


func _submit_adventure_action(action: Dictionary) -> void:
	if mode == GameMode.LOCAL_PVP or _adventure_paused:
		return
	if _online.is_client():
		_online.send_intent(action)
		_clear_selection()
		_sync_board()
		_update_ui()
	else:
		_server_apply_adventure_action(_my_player_id, action)


func _on_adventure_square_clicked(square: int) -> void:
	if _adventure_paused or _adventure_busy or _adventure_enemy_running or game.winner != -1:
		return
	var clicked := game.unit_at_square(square)
	if selected_unit == null or not selected_unit.is_alive() or phase == Phase.NONE:
		if clicked != null and _can_command(clicked):
			_select_unit(clicked)
		elif clicked != null:
			var denied := _command_denied_notice(clicked)
			_clear_selection()
			_adventure_notice = denied
			_sync_board()
			_update_ui()
		return
	# Clicking another of our ready units switches the selection and reopens the action menu.
	if clicked != null and clicked != selected_unit and _can_command(clicked):
		_select_unit(clicked)
		return
	match _action_focus:
		"move":
			if clicked == null and reachable_tiles.has(square):
				_submit_adventure_action({"type": "move", "unit_id": selected_unit.id, "row": square >> 3, "col": square & 7})
			else:
				_cancel_action_focus()
			return
		"attack":
			if attack_targets_by_square.has(square):
				_submit_adventure_action({
					"type": "attack", "unit_id": selected_unit.id,
					"row": square >> 3, "col": square & 7,
				})
			else:
				_cancel_action_focus()
			return
		"ability":
			var target_kind := _selected_ability_target_kind()
			if target_kind == "enemy":
				if clicked != null and _is_attack_target(clicked):
					_submit_adventure_action({
						"type": "ability", "unit_id": selected_unit.id,
						"ability": _selected_ability, "target_id": clicked.id,
					})
				else:
					_cancel_action_focus()
			elif target_kind == "tile":
				if clicked == null and summon_tiles.has(square):
					_submit_adventure_action({
						"type": "ability", "unit_id": selected_unit.id,
						"ability": _selected_ability, "row": square >> 3, "col": square & 7,
					})
				else:
					_cancel_action_focus()
			else:
				_cancel_action_focus()
			return
		_:
			# Action menu is open: clicking the unit keeps it open, clicking elsewhere cancels it.
			if clicked == null:
				_clear_selection()
				_sync_board()
				_update_ui()
			elif clicked != selected_unit:
				var denied_other := _command_denied_notice(clicked)
				_clear_selection()
				_adventure_notice = denied_other
				_sync_board()
				_update_ui()
			return


func _command_denied_notice(unit: TacticsUnit) -> String:
	if unit == null:
		return ""
	if unit.team != TacticsGame.Team.BLUE:
		return "Ese enemigo está fuera de alcance."
	if unit.owner_id == AdventureData.AI_OWNER_ID:
		return "Ese héroe es tu compañero y lo controla la IA."
	var adv := game as AdventureGame
	if adv != null and adv.active_unit_id != unit.id:
		return "No es el turno de esa unidad."
	if not _is_my_adventure_unit(unit):
		return "Esa unidad pertenece a otro jugador."
	if unit.done:
		return "Esa unidad ya actuó este turno."
	return ""


func _server_apply_adventure_action(peer_id: int, action: Dictionary) -> bool:
	if mode != GameMode.LOCAL_ADVENTURE and mode != GameMode.ONLINE_ADVENTURE:
		return false
	if _online.is_client():
		return false
	var adv := game as AdventureGame
	if adv == null or _adventure_busy or _adventure_enemy_running or _adventure_paused or screen != Screen.GAME or _result_layer.visible:
		return false
	if adv.winner != -1:
		return false
	var previous_active_id := adv.active_unit_id
	var kind := str(action.get("type", ""))
	var event: Dictionary = {}
	var ok := false
	var acted_unit: TacticsUnit = null
	match kind:
		"move":
			var unit := adv.unit_by_id(int(action.get("unit_id", -1)))
			var target_row := int(action.get("row", -1))
			var target_col := int(action.get("col", -1))
			if _adventure_unit_owned_by(unit, peer_id) and adv.is_active_unit(unit) and not unit.done and adv.is_reachable(unit, target_row, target_col):
				var from_row := unit.row
				var from_col := unit.col
				if adv.move_unit(unit, target_row, target_col):
					ok = true
					acted_unit = unit
					event = {"kind": "move", "unit_id": unit.id, "from_row": from_row, "from_col": from_col, "to_row": unit.row, "to_col": unit.col}
					_append_log("%s se mueve" % _adventure_unit_title(unit))
					if not adv.unit_has_followup(unit):
						adv.finish_unit(unit)
		"attack":
			var attacker := adv.unit_by_id(int(action.get("unit_id", -1)))
			var target_row := int(action.get("row", -1))
			var target_col := int(action.get("col", -1))
			if target_row < 0 or target_col < 0:
				var target_by_id := adv.unit_by_id(int(action.get("target_id", -1)))
				if target_by_id != null:
					target_row = target_by_id.row
					target_col = target_by_id.col
			if _adventure_unit_owned_by(attacker, peer_id) and adv.is_active_unit(attacker) and not attacker.done and not attacker.attacked and adv.in_attack_range(attacker, target_row, target_col):
				var result := adv.perform_manual_attack(attacker, target_row, target_col)
				if bool(result["ok"]):
					ok = true
					acted_unit = attacker
					var result_kind := str(result.get("kind", ""))
					var target_id := int(result.get("target_id", -1))
					event = {
						"kind": "attack", "unit_id": attacker.id, "target_id": target_id,
						"square": int(result["square"]), "damage": int(result["damage"]),
						"defeated": bool(result["defeated"]), "empty": result_kind == "empty",
						"ally": result_kind == "ally",
					}
					if result_kind == "empty":
						_append_log("%s ataca una casilla vacía" % _adventure_unit_title(attacker))
					else:
						var target_unit := adv.unit_by_id(target_id)
						_log_attack_adventure(
								attacker, target_unit, int(result["damage"]), bool(result["defeated"]), result_kind == "ally"
						)
		"ability":
			var user := adv.unit_by_id(int(action.get("unit_id", -1)))
			var ability_id := str(action.get("ability", ""))
			if _adventure_unit_owned_by(user, peer_id) and adv.is_active_unit(user) and not user.attacked:
				var ability_result := adv.use_ability(
						user, ability_id, int(action.get("target_id", -1)),
						int(action.get("row", -1)), int(action.get("col", -1))
				)
				if bool(ability_result.get("ok", false)):
					ok = true
					acted_unit = user
					match str(ability_result.get("kind", "")):
						"enemy":
							var ability_target := adv.unit_by_id(int(ability_result.get("target_id", -1)))
							event = {
								"kind": "ability", "ability": ability_id, "unit_id": user.id,
								"target_id": ability_target.id, "square": int(ability_result["square"]),
								"damage": int(ability_result["damage"]), "defeated": bool(ability_result["defeated"]),
							}
							_log_ability_attack_adventure(user, ability_target, ability_id, int(ability_result["damage"]), bool(ability_result["defeated"]))
						"self":
							var healed := int(ability_result["healed"])
							event = {
								"kind": "ability", "ability": ability_id, "unit_id": user.id,
								"healed": healed, "square": int(ability_result["square"]),
							}
							_append_log("%s usa %s (+%d PV)" % [
								_adventure_unit_title(user), AdventureData.ability_name(user.unit_class, ability_id), healed
							])
						"tile":
							var spirit := ability_result.get("spirit") as TacticsUnit
							if spirit != null:
								event = {
									"kind": "ability", "ability": ability_id, "unit_id": user.id,
									"spirit_id": spirit.id, "square": spirit.square_index(),
								}
								_append_log("%s invoca a %s" % [_adventure_unit_title(user), spirit.label])
		"wait":
			var waiter := adv.unit_by_id(int(action.get("unit_id", -1)))
			if _adventure_unit_owned_by(waiter, peer_id) and adv.is_active_unit(waiter) and not waiter.done:
				adv.finish_unit(waiter)
				ok = true
				acted_unit = waiter
				event = {"kind": "wait", "unit_id": waiter.id}
				_append_log("%s espera" % _adventure_unit_title(waiter))
		"end_turn":
			var ender := adv.active_unit()
			if ender != null and _adventure_unit_owned_by(ender, peer_id) and not ender.done:
				adv.finish_unit(ender)
				ok = true
				acted_unit = ender
				event = {"kind": "wait", "unit_id": ender.id}
				_append_log("%s espera" % _adventure_unit_title(ender))
	if not ok:
		if _online != null and _online.is_host and _online.in_match and peer_id != _my_player_id:
			_broadcast_adventure_snapshot({"kind": "resync"})
		return false

	_clear_selection()
	_play_adventure_event(event)
	if adv.winner != -1:
		_adventure_busy = false
		_adventure_enemy_running = false
		_adventure_ally_running = false
		_sync_board()
		_update_ui()
		_show_result_overlay()
		_broadcast_adventure_snapshot({"kind": "end"})
		return true

	if acted_unit != null:
		adv.settle_unit(acted_unit)
	var turn_changed := false
	if acted_unit != null and acted_unit.done:
		var transition := adv.advance_turn()
		turn_changed = true
		if bool(transition.get("new_round", false)):
			_append_log("Ronda %d · Por iniciativa" % adv.round_number())
			_play_sfx(_turn_player)
		if adv.active_unit_id != previous_active_id:
			_show_turn_banner_for_active()
	if not turn_changed and acted_unit != null and acted_unit.is_alive() and not acted_unit.done and _is_my_adventure_unit(acted_unit):
		var active := adv.active_unit()
		if active != null and active.id == acted_unit.id:
			_select_unit(acted_unit)
	_begin_adventure_turn_flow(event)
	return true


func _log_attack_adventure(attacker: TacticsUnit, defender: TacticsUnit, damage: int, defeated: bool, ally: bool = false) -> void:
	var target_text := _adventure_unit_title(defender)
	if ally:
		var text := "%s ataca a su aliado %s (-%d PV)" % [_adventure_unit_title(attacker), target_text, damage]
		if defeated:
			text = "%s derrota a su aliado %s (-%d PV)" % [_adventure_unit_title(attacker), target_text, damage]
		_append_log(text)
		return
	var text := "%s ataca a %s (-%d PV)" % [_adventure_unit_title(attacker), target_text, damage]
	if defeated:
		text = "%s derrota a %s (-%d PV)" % [_adventure_unit_title(attacker), target_text, damage]
	_append_log(text)


func _log_ability_attack_adventure(user: TacticsUnit, defender: TacticsUnit, ability_id: String, damage: int, defeated: bool) -> void:
	var ability_name := AdventureData.ability_name(user.unit_class, ability_id)
	var text := "%s usa %s sobre %s (-%d PV)" % [
		_adventure_unit_title(user), ability_name, _adventure_unit_title(defender), damage
	]
	if defeated:
		text = "%s usa %s y derrota a %s (-%d PV)" % [
			_adventure_unit_title(user), ability_name, _adventure_unit_title(defender), damage
		]
	_append_log(text)


func _log_enemy_event(event: Dictionary) -> void:
	var kind := str(event.get("kind", ""))
	var unit := game.unit_by_id(int(event.get("unit_id", -1)))
	if kind == "attack" or kind == "move_attack":
		var target := game.unit_by_id(int(event.get("target_id", -1)))
		_log_attack_adventure(unit, target, int(event.get("damage", 0)), bool(event.get("defeated", false)))
	elif kind == "move":
		_append_log("%s se mueve" % _adventure_unit_title(unit))
	elif kind == "wait":
		_append_log("%s espera" % _adventure_unit_title(unit))


func _play_adventure_event(event: Dictionary) -> void:
	var kind := str(event.get("kind", ""))
	match kind:
		"move":
			var unit := game.unit_by_id(int(event.get("unit_id", -1)))
			if unit != null:
				board_view.play_move_animation(
						unit, int(event.get("from_row", 0)), int(event.get("from_col", 0)),
						int(event.get("to_row", 0)), int(event.get("to_col", 0))
				)
			_play_sfx(_move_player, 0.05)
		"attack", "move_attack":
			if kind == "move_attack":
				var mover := game.unit_by_id(int(event.get("unit_id", -1)))
				if mover != null:
					board_view.play_move_animation(
							mover, int(event.get("from_row", 0)), int(event.get("from_col", 0)),
							int(event.get("to_row", 0)), int(event.get("to_col", 0))
					)
			var attacker := game.unit_by_id(int(event.get("unit_id", -1)))
			if attacker != null and attacker.unit_class == TacticsGame.UnitClass.ARCHER:
				_play_sfx(_arrow_player, 0.05)
			if bool(event.get("empty", false)):
				if attacker == null or attacker.unit_class != TacticsGame.UnitClass.ARCHER:
					_play_sfx(_select_player, 0.03)
				board_view.play_text_popup(int(event.get("square", -1)), "FALLO", Color("b3a596"))
			else:
				_play_sfx(_hit_player, 0.04)
				if bool(event.get("defeated", false)):
					_play_sfx(_defeat_player, 0.02)
				board_view.play_attack_feedback(int(event.get("square", -1)), int(event.get("damage", 0)), bool(event.get("defeated", false)))
		"ability":
			if event.has("damage"):
				var user := game.unit_by_id(int(event.get("unit_id", -1)))
				if user != null and user.unit_class == TacticsGame.UnitClass.ARCHER:
					_play_sfx(_arrow_player, 0.05)
				_play_sfx(_hit_player, 0.04)
				if bool(event.get("defeated", false)):
					_play_sfx(_defeat_player, 0.02)
				board_view.play_attack_feedback(
						int(event.get("square", -1)), int(event.get("damage", 0)), bool(event.get("defeated", false))
				)
			elif event.has("healed"):
				_play_sfx(_select_player, 0.03)
				board_view.play_text_popup(int(event.get("square", -1)), "+%d" % int(event.get("healed", 0)), Color("9fe0a0"))
			else:
				_play_sfx(_select_player, 0.03)
		"end":
			_play_sfx(_victory_player, 0.0)


func _cancel_adventure_flow() -> void:
	_adventure_generation += 1
	_adventure_busy = false
	_adventure_enemy_running = false
	_adventure_ally_running = false
	_adventure_pending_phase = "human"
	if _adventure_timer != null:
		_adventure_timer.stop()


func _begin_adventure_turn_countdown() -> void:
	if _adventure_timer == null:
		return
	_adventure_timer.start(maxf(0.01, _adventure_turn_delay))


func _on_adventure_timer_timeout() -> void:
	_run_adventure_ai_turn()


func _begin_adventure_turn_flow(event: Dictionary = {}) -> void:
	# Authoritative side (local or online host): find the active unit and either schedule
	# the AI or hand control to the human player who owns it.
	if _adventure_paused:
		return
	if screen != Screen.GAME or (mode != GameMode.LOCAL_ADVENTURE and mode != GameMode.ONLINE_ADVENTURE):
		return
	if _online.is_client():
		return
	var adv := game as AdventureGame
	if adv == null:
		return
	if adv.winner != -1:
		_adventure_busy = false
		_adventure_enemy_running = false
		_adventure_ally_running = false
		_sync_board()
		_update_ui()
		if not _result_layer.visible:
			_show_result_overlay()
		_broadcast_adventure_snapshot({"kind": "end"})
		return
	var active := adv.active_unit()
	if active != null and adv.is_ai_controlled(active):
		_adventure_busy = true
		_adventure_enemy_running = false
		_adventure_ally_running = false
		_adventure_pending_phase = "ally" if active.team == TacticsGame.Team.BLUE else "enemy"
		_clear_selection()
		_sync_board()
		_update_ui()
		_broadcast_adventure_snapshot(event)
		_begin_adventure_turn_countdown()
		return
	_adventure_busy = false
	_adventure_enemy_running = false
	_adventure_ally_running = false
	_adventure_pending_phase = "human"
	_broadcast_adventure_snapshot(event)
	_sync_board()
	_update_ui()


func _run_adventure_ai_turn() -> void:
	if _adventure_paused:
		return
	if screen != Screen.GAME or (mode != GameMode.LOCAL_ADVENTURE and mode != GameMode.ONLINE_ADVENTURE):
		_adventure_busy = false
		return
	if _online.is_client():
		return
	var adv := game as AdventureGame
	if adv == null or adv.winner != -1:
		_adventure_busy = false
		return
	var active := adv.active_unit()
	if active == null or not adv.is_ai_controlled(active):
		_adventure_busy = false
		_adventure_enemy_running = false
		_adventure_ally_running = false
		_begin_adventure_turn_flow({"kind": "resync"})
		return
	_adventure_busy = true
	_adventure_enemy_running = true
	_adventure_ally_running = active.team == TacticsGame.Team.BLUE
	var generation := _adventure_generation
	var step_delay := maxf(0.01, _adventure_step_delay)
	_clear_selection()
	_sync_board()
	_update_ui()
	await get_tree().create_timer(step_delay).timeout
	if generation != _adventure_generation or screen != Screen.GAME or _adventure_paused:
		return
	adv = game as AdventureGame
	if adv == null or adv.winner != -1:
		_adventure_busy = false
		_adventure_enemy_running = false
		_adventure_ally_running = false
		return
	active = adv.active_unit()
	if active == null or not adv.is_ai_controlled(active):
		_adventure_busy = false
		_adventure_enemy_running = false
		_adventure_ally_running = false
		if generation == _adventure_generation and screen == Screen.GAME:
			_begin_adventure_turn_flow({"kind": "resync"})
		return
	var plan := EnemyAI.plan_action(adv, active)
	var event := adv.execute_enemy_plan(active, plan)
	if not event.is_empty():
		_log_enemy_event(event)
		_clear_selection()
		_play_adventure_event(event)
		_sync_board()
		_update_ui()
	if adv.winner == -1:
		var transition := adv.advance_turn()
		if bool(transition.get("new_round", false)):
			_append_log("Ronda %d · Por iniciativa" % adv.round_number())
			_play_sfx(_turn_player)
		if adv.active_unit_id >= 0 and adv.active_unit_id != active.id:
			_show_turn_banner_for_active()
	_adventure_enemy_running = false
	_adventure_ally_running = false
	if generation != _adventure_generation or screen != Screen.GAME:
		return
	_begin_adventure_turn_flow(event)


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


func _show_menu(status_message: String = "") -> void:
	_close_host_port_mapping()
	if _online != null and _online.is_active():
		_online.leave()
	_cancel_auto_end()
	_cancel_adventure_flow()
	_reset_disconnect_pause()
	_reset_update_overlay()
	screen = Screen.MENU
	mode = GameMode.LOCAL_PVP
	_my_player_id = 1
	if game is AdventureGame:
		game = TacticsGame.new()
	else:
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
	if _lobby_layer != null:
		_lobby_layer.visible = false
	if _rooms_layer != null:
		_rooms_layer.visible = false
	_menu_layer.visible = true
	if _menu_status_label != null:
		_menu_status_label.text = status_message
	log_lines.clear()
	_duck_music(false)
	_play_music()
	_update_hint_labels()
	_sync_board()
	_update_ui()
	_invalidate_menu_update_check()
	if _menu_update_auto_check:
		_refresh_menu_update_status()
	_menu_play_button.call_deferred("grab_focus")


func _start_game() -> void:
	_cancel_auto_end()
	_cancel_adventure_flow()
	_reset_update_overlay()
	_invalidate_menu_update_check()
	mode = GameMode.LOCAL_PVP
	_my_player_id = 1
	_menu_layer.visible = false
	if _lobby_layer != null:
		_lobby_layer.visible = false
	if _rooms_layer != null:
		_rooms_layer.visible = false
	_pause_layer.visible = false
	_result_layer.visible = false
	if _settings_layer != null:
		_settings_layer.visible = false
	_rebind_action = &""
	screen = Screen.GAME
	if game is AdventureGame:
		game = TacticsGame.new()
	else:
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
	_update_hint_labels()
	_sync_board()
	_update_ui()
	_show_turn_banner(game.active_team)
	_check_auto_end_turn()


func _clear_selection() -> void:
	selected_unit = null
	phase = Phase.NONE
	_action_focus = ""
	_selected_ability = ""
	_ability_menu_open = false
	_ability_menu_unit_id = -1
	reachable_tiles.clear()
	attack_targets_by_square.clear()
	attack_targets.clear()
	summon_tiles.clear()
	_adventure_notice = ""


func _sync_board() -> void:
	board_view.game = game
	board_view.flipped = _flipped
	var active_square := -1
	if mode != GameMode.LOCAL_PVP and screen == Screen.GAME and game != null:
		var adventure := game as AdventureGame
		if adventure != null and adventure.winner == -1:
			var active := adventure.active_unit()
			if active != null and active.is_alive():
				active_square = active.square_index()
	board_view.active_square = active_square
	board_view.selected_square = selected_unit.square_index() if selected_unit != null and selected_unit.is_alive() else -1
	board_view.reachable_tiles = reachable_tiles
	board_view.attack_targets = attack_targets_by_square
	board_view.summon_tiles = summon_tiles
	if mode != GameMode.LOCAL_PVP and selected_unit != null:
		var show_move := _action_focus == "move"
		var show_attack := _action_focus == "attack"
		var show_summon := false
		if _action_focus == "ability":
			var target_kind := _selected_ability_target_kind()
			show_attack = target_kind == "enemy"
			show_summon = target_kind == "tile"
		if not show_move:
			board_view.reachable_tiles = []
		if not show_attack:
			board_view.attack_targets = {}
		elif _action_focus == "ability":
			var enemy_targets: Dictionary = {}
			for target in game.attack_targets(selected_unit):
				enemy_targets[target.square_index()] = target
			board_view.attack_targets = enemy_targets
		if not show_summon:
			board_view.summon_tiles = []
	board_view.queue_redraw()


func _update_ui() -> void:
	var status := "Turno de Azul"
	var status_color := GameStyle.TEXT
	if screen == Screen.MENU:
		status = "Turno de Azul"
		status_color = GameStyle.TEAM_BLUE
	elif screen == Screen.LOBBY:
		status = "Sala de héroes"
		status_color = GameStyle.ACCENT
	elif game.winner != -1:
		if mode == GameMode.LOCAL_PVP:
			status = "¡Victoria de %s!" % TEAM_LABELS[game.winner]
		elif game.winner == TacticsGame.Team.BLUE:
			status = "¡Victoria de los héroes!"
		else:
			status = "Los héroes han caído"
		status_color = TEAM_COLORS[game.winner]
	elif mode != GameMode.LOCAL_PVP:
		var adventure := game as AdventureGame
		var active_unit: TacticsUnit = adventure.active_unit() if adventure != null else null
		if _adventure_paused:
			status = "Partida en pausa"
			status_color = GameStyle.ACCENT
		elif _adventure_busy or _adventure_enemy_running:
			if active_unit != null and active_unit.team == TacticsGame.Team.RED:
				status = "Turno enemigo..."
			elif active_unit != null and active_unit.owner_id == AdventureData.AI_OWNER_ID:
				status = "Turno del compañero..."
			else:
				status = "Turno de la IA..."
			status_color = GameStyle.ACCENT
		elif active_unit == null:
			status = "Sin unidades"
			status_color = GameStyle.ACCENT
		elif not _adventure_unit_controlled_locally(active_unit):
			status = "Turno de %s" % _adventure_unit_title(active_unit)
			status_color = TEAM_COLORS[active_unit.team]
		elif selected_unit != null and selected_unit.is_alive() and selected_unit.id == active_unit.id:
			if _action_focus == "move":
				status = "Elige casilla azul"
			elif _action_focus == "attack":
				status = "Elige casilla roja"
			elif _action_focus == "ability":
				var ability_kind := _selected_ability_target_kind()
				if ability_kind == "enemy":
					status = "Elige enemigo rojo"
				elif ability_kind == "tile":
					status = "Elige casilla violeta"
				else:
					status = "Habilidad"
			elif _ability_menu_open:
				status = "Elige habilidad"
			else:
				status = "Elige acción"
			status_color = GameStyle.ACCENT
		else:
			status = "Tu turno: %s" % _adventure_unit_title(active_unit)
			status_color = TEAM_COLORS[active_unit.team]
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
	elif screen == Screen.LOBBY:
		_mode_label.text = "SALA DE HÉROES"
	elif mode == GameMode.LOCAL_PVP:
		_mode_label.text = "PVP LOCAL · TURNO %d · %s" % [game.turn_number, REALM_NAMES[game.active_team].to_upper()]
	else:
		var adv := game as AdventureGame
		var round_no := adv.round_number() if adv != null else 1
		var scope := "EN LÍNEA" if mode == GameMode.ONLINE_ADVENTURE else "AVENTURA LOCAL"
		var active_now: TacticsUnit = adv.active_unit() if adv != null else null
		var turn_word := _adventure_unit_title(active_now).to_upper() if active_now != null else "SIN UNIDAD"
		_mode_label.text = "%s · RONDA %d · %s" % [scope, round_no, turn_word]

	if _tag_label != null:
		if screen == Screen.LOBBY:
			_tag_label.text = "SALA"
		elif mode == GameMode.LOCAL_PVP:
			_tag_label.text = "PVP"
		elif mode == GameMode.ONLINE_ADVENTURE:
			_tag_label.text = "EN LÍNEA"
		else:
			_tag_label.text = "AVENTURA"

	var active := screen == Screen.GAME and not _auto_end_pending
	if mode != GameMode.LOCAL_PVP and (_adventure_busy or _adventure_paused):
		active = false
	var can_end := active and game.winner == -1
	if mode != GameMode.LOCAL_PVP:
		var active_for_button: TacticsUnit = (game as AdventureGame).active_unit() if game is AdventureGame else null
		can_end = can_end and active_for_button != null and _adventure_unit_controlled_locally(active_for_button)
		_end_turn_button.text = "ESPERAR UNIDAD"
		_end_turn_button.tooltip_text = "Terminar el turno de la unidad activa (%s)" % _key_label(_settings_key(&"end_turn"))
	else:
		_end_turn_button.text = "FIN TURNO"
		_end_turn_button.tooltip_text = "Terminar el turno del equipo actual (%s)" % _key_label(_settings_key(&"end_turn"))
	_end_turn_button.disabled = not can_end
	_flip_button.disabled = not active
	_restart_button.disabled = not active or (mode == GameMode.ONLINE_ADVENTURE and not _online.is_host)
	_menu_button.disabled = not active

	_update_info_panel()
	_update_log_label()
	_update_action_menu()


func _update_info_panel() -> void:
	if mode != GameMode.LOCAL_PVP:
		_update_adventure_info_panel()
		return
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


func _update_adventure_info_panel() -> void:
	if selected_unit != null and selected_unit.is_alive():
		var role_text := "TÚ" if _adventure_unit_controlled_locally(selected_unit) else ("EQUIPO" if selected_unit.team == TacticsGame.Team.BLUE else "ENEMIGO")
		_info_title.text = "%s · %s" % [_adventure_unit_title(selected_unit), role_text]
		_info_title.add_theme_color_override("font_color", TEAM_COLORS[selected_unit.team])
		var lines: Array[String] = [
			"PV %d/%d · ATQ %d · DEF %d" % [selected_unit.hp, selected_unit.max_hp, selected_unit.atk, selected_unit.def],
			"INIC %d · MOV %d/%d · ALC %d" % [selected_unit.initiative, selected_unit.move_left, selected_unit.move_range, selected_unit.max_range],
		]
		var adv_info := game as AdventureGame
		if selected_unit.attacked:
			lines.append("Acción usada este turno%s." % ("; aún puede moverse" if selected_unit.move_left > 0 else ""))
		else:
			var ability_names: Array[String] = []
			if adv_info != null:
				for ability_variant in adv_info.abilities_for_unit(selected_unit):
					var ability: Dictionary = ability_variant
					ability_names.append(String(ability.get("name", "")))
			lines.append("Habilidad: %s." % (", ".join(ability_names) if not ability_names.is_empty() else "ninguna"))
		lines.append("")
		if _action_focus == "move":
			lines.append("Elige una casilla azul. Esc: volver.")
		elif _action_focus == "attack":
			lines.append("Elige una casilla roja al alcance (enemigo, aliado o vacía).")
			lines.append("Esc: volver.")
		elif _action_focus == "ability":
			lines.append("Habilidad: %s." % AdventureData.ability_name(selected_unit.unit_class, _selected_ability))
			lines.append("Elige el objetivo marcado. Esc: volver.")
		elif _ability_menu_open:
			lines.append("Elige una habilidad de la lista. Esc: volver.")
		else:
			lines.append("Elige una acción en el menú de la unidad.")
			lines.append("Esc: cerrar selección.")
		_info_body.text = "\n".join(lines)
		_info_body.add_theme_color_override("font_color", GameStyle.TEXT)
		return
	var notice := _adventure_notice
	_info_title.text = "AVISO" if notice != "" else "TU HÉROE"
	_info_title.add_theme_color_override("font_color", GameStyle.ACCENT if notice != "" else GameStyle.ACCENT_GOLD)
	var adv := game as AdventureGame
	var own_hero: TacticsUnit = null
	var companions: Array[String] = []
	if adv != null:
		for unit in adv.heroes():
			if _is_my_adventure_unit(unit) and own_hero == null:
				own_hero = unit
			if unit.owner_id == AdventureData.AI_OWNER_ID:
				companions.append(_adventure_unit_title(unit))
	var body_lines: Array[String] = []
	if notice != "":
		body_lines.append(notice)
		body_lines.append("")
	var active_unit := adv.active_unit() if adv != null else null
	var active_text := _adventure_unit_title(active_unit) if active_unit != null else "ninguna"
	if own_hero != null:
		body_lines.append(_adventure_unit_title(own_hero))
		body_lines.append("PV %d/%d · ATQ %d · DEF %d · INIC %d" % [
			own_hero.hp, own_hero.max_hp, own_hero.atk, own_hero.def, own_hero.initiative
		])
		body_lines.append("Unidad activa: %s" % active_text)
		body_lines.append("Tus unidades: %s" % _adventure_owned_summary(adv))
		if companions.size() == 1:
			body_lines.append("Compañero IA: %s" % companions[0])
		elif companions.size() > 1:
			body_lines.append("Bots aliados IA: %s" % ", ".join(companions))
		body_lines.append("")
		if notice != "":
			body_lines.append("Selecciona la unidad activa cuando sea tu turno.")
		elif _adventure_busy:
			if active_unit != null and active_unit.team == TacticsGame.Team.RED:
				body_lines.append("Los enemigos están actuando...")
			elif _adventure_ally_running:
				body_lines.append("Turno del compañero...")
			else:
				body_lines.append("Turno de la IA...")
		elif active_unit != null and not _adventure_unit_controlled_locally(active_unit):
			body_lines.append("Turno de %s." % active_text)
		else:
			body_lines.append("Selecciona la unidad activa para actuar.")
			body_lines.append("Objetivo: derrotar a todos los enemigos.")
	else:
		body_lines.append("Sin héroe bajo tu control.")
		body_lines.append("")
		body_lines.append("Selecciona una unidad propia para actuar.")
	_info_body.text = "\n".join(body_lines)
	_info_body.add_theme_color_override("font_color", GameStyle.TEXT_MUTED)


func _adventure_unit_title(unit: TacticsUnit) -> String:
	if unit == null:
		return "Unidad"
	if unit.label != "":
		return unit.label
	return "%s %s" % [TacticsGame.class_name_for(unit.unit_class), TEAM_LABELS[unit.team]]


func _adventure_spirit_count(owner_id: int) -> int:
	var total := 0
	for unit in game.units:
		if unit.is_alive() and unit.kind == TacticsUnit.Kind.SUMMON and unit.owner_id == owner_id:
			total += 1
	return total


func _adventure_owned_summary(adv: AdventureGame) -> String:
	if adv == null:
		return "-"
	var names: Array[String] = []
	for unit in adv.units:
		if unit.is_alive() and unit.team == TacticsGame.Team.BLUE and _is_my_adventure_unit(unit):
			names.append(_adventure_unit_title(unit))
	return ", ".join(names) if not names.is_empty() else "ninguna"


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
	if unit == null or not unit.is_alive():
		return
	if mode != GameMode.LOCAL_PVP and game is AdventureGame:
		if unit.done or unit.attacked:
			return
		for square in game.attack_range_tiles(unit):
			var target := game.unit_at_square(square)
			attack_targets_by_square[square] = target
			if target != null:
				attack_targets.append(target)
		return
	for target in game.attack_targets(unit):
		attack_targets_by_square[target.square_index()] = target
		attack_targets.append(target)


func _select_unit(unit: TacticsUnit) -> void:
	_adventure_notice = ""
	_action_focus = ""
	_selected_ability = ""
	_ability_menu_open = false
	_ability_menu_unit_id = -1
	selected_unit = unit
	phase = Phase.MOVING
	reachable_tiles = game.reachable_tiles(unit)
	_compute_attack_targets(unit)
	_compute_adventure_targets(unit)
	_play_sfx(_select_player, 0.025)
	_sync_board()
	_update_ui()


func _compute_adventure_targets(unit: TacticsUnit) -> void:
	summon_tiles.clear()
	if mode == GameMode.LOCAL_PVP or unit == null or not unit.is_alive() or unit.done:
		return
	var adv := game as AdventureGame
	if adv == null or not _is_my_adventure_unit(unit):
		return
	summon_tiles = adv.summon_tiles(unit)


func _is_my_adventure_unit(unit: TacticsUnit) -> bool:
	if unit == null or unit.team != TacticsGame.Team.BLUE or unit.kind == TacticsUnit.Kind.ENEMY:
		return false
	if mode == GameMode.LOCAL_ADVENTURE:
		# Local hotseat: both human heroes (owners 1 and 2) share the same PC.
		return unit.owner_id > 0
	return unit.owner_id == _my_player_id


func _adventure_unit_controlled_locally(unit: TacticsUnit) -> bool:
	if unit == null or not unit.is_alive():
		return false
	if mode == GameMode.LOCAL_PVP:
		return unit.team == game.active_team
	var adv := game as AdventureGame
	if adv == null or adv.is_ai_controlled(unit):
		return false
	return _is_my_adventure_unit(unit)


func _can_command(unit: TacticsUnit) -> bool:
	if unit == null or not unit.is_alive() or unit.done:
		return false
	if mode == GameMode.LOCAL_PVP:
		return unit.team == game.active_team
	if _adventure_busy or _adventure_enemy_running:
		return false
	var adv := game as AdventureGame
	if adv == null or not adv.is_active_unit(unit):
		return false
	return _adventure_unit_controlled_locally(unit)


func _adventure_unit_owned_by(unit: TacticsUnit, peer_id: int) -> bool:
	if unit == null or not unit.is_alive() or unit.done or peer_id <= 0:
		return false
	if unit.team != TacticsGame.Team.BLUE or unit.kind == TacticsUnit.Kind.ENEMY:
		return false
	if mode == GameMode.LOCAL_ADVENTURE:
		return unit.owner_id > 0
	return unit.owner_id == peer_id


func _is_attack_target(unit: TacticsUnit) -> bool:
	if unit == null or selected_unit == null:
		return false
	if attack_targets_by_square.get(unit.square_index(), null) != unit:
		return false
	return game.can_attack(selected_unit, unit)


func _on_board_square_clicked(square: int) -> void:
	if screen != Screen.GAME or _pause_layer.visible or _result_layer.visible or _auto_end_pending:
		return
	if _adventure_paused:
		return
	if game.winner != -1:
		return
	if mode != GameMode.LOCAL_PVP:
		if screen == Screen.GAME and not _pause_layer.visible and not _result_layer.visible:
			_on_adventure_square_clicked(square)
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
	if screen != Screen.GAME or _pause_layer.visible or _result_layer.visible or game.winner != -1 or _auto_end_pending or _adventure_paused:
		return
	if mode != GameMode.LOCAL_PVP:
		var adv := game as AdventureGame
		var active := adv.active_unit() if adv != null else null
		if _adventure_busy or _adventure_enemy_running or active == null or not _adventure_unit_controlled_locally(active):
			return
		_submit_adventure_action({"type": "wait", "unit_id": active.id})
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
	if screen != Screen.GAME or _auto_end_pending or _adventure_paused:
		return
	if mode == GameMode.LOCAL_ADVENTURE:
		if _adventure_busy or _adventure_enemy_running:
			return
		_play_sfx(_ui_click_player, 0.02)
		_start_local_adventure(_adventure_hero_specs.duplicate(true), _pick_adventure_seed(), _adventure_enemy_count)
		return
	if mode == GameMode.ONLINE_ADVENTURE:
		if not _online.is_host or _adventure_busy or _adventure_enemy_running:
			return
		_play_sfx(_ui_click_player, 0.02)
		_start_online_adventure_restart()
		return
	_play_sfx(_ui_click_player, 0.02)
	_start_game()


func _start_online_adventure_restart() -> void:
	if _adventure_hero_specs.is_empty():
		return
	_reset_disconnect_pause()
	var adv := AdventureGame.new()
	adv.reset_adventure(_pick_adventure_seed(), _adventure_hero_specs)
	log_lines = _initial_adventure_log(adv)
	var snapshot := _make_adventure_snapshot(adv, false, {})
	_online.start_match(snapshot)


func _on_flip_pressed() -> void:
	if screen != Screen.GAME or _auto_end_pending or _adventure_paused:
		return
	_play_sfx(_ui_click_player, 0.02)
	_flipped = not _flipped
	board_view.flipped = _flipped
	board_view.queue_redraw()


func _reset_disconnect_pause() -> void:
	var was_paused := _adventure_paused
	_adventure_paused = false
	_adventure_paused_owners.clear()
	_adventure_wait_confirmed = false
	_paused_display_names.clear()
	if _disconnect_layer != null:
		_disconnect_layer.visible = false
	if was_paused:
		_duck_music(false)


func _player_display_name(owner_id: int) -> String:
	if _online != null and _online.lobby_players.has(owner_id):
		var entry: Dictionary = _online.lobby_players[owner_id]
		var entry_name := String(entry.get("name", ""))
		if entry_name != "":
			return entry_name
	return "Jugador %d" % owner_id


func _paused_owner_names() -> Array[String]:
	var names: Array[String] = []
	for owner_id in _adventure_paused_owners:
		names.append(_player_display_name(owner_id))
	return names


func _load_pause_from_snapshot(snapshot: Dictionary) -> void:
	_adventure_paused = bool(snapshot.get("paused", false))
	_adventure_paused_owners.clear()
	for owner_variant in snapshot.get("paused_owners", []):
		_adventure_paused_owners.append(int(owner_variant))
	_paused_display_names.clear()
	for name_variant in snapshot.get("paused_names", []):
		_paused_display_names.append(String(name_variant))


func _refresh_disconnect_overlay() -> void:
	if _disconnect_layer == null:
		return
	var show_overlay := _adventure_paused and screen == Screen.GAME and mode == GameMode.ONLINE_ADVENTURE
	_disconnect_layer.visible = show_overlay
	if not show_overlay:
		return
	var names: Array[String] = _paused_owner_names() if _online.is_host else _paused_display_names.duplicate()
	if names.is_empty():
		names = _paused_owner_names()
	var joined := ", ".join(names) if not names.is_empty() else "Un jugador"
	if _online.is_host:
		if names.size() <= 1:
			_disconnect_subtitle.text = "%s se desconectó durante el combate.\nLa partida está en pausa hasta que decidas." % joined
		else:
			_disconnect_subtitle.text = "%s se desconectaron durante el combate.\nLa partida está en pausa hasta que decidas." % joined
		_disconnect_wait_button.visible = true
		_disconnect_continue_button.visible = true
		_disconnect_wait_button.disabled = _adventure_wait_confirmed
		_disconnect_wait_button.text = "ESPERANDO RECONEXIÓN..." if _adventure_wait_confirmed else "SEGUIR ESPERANDO"
		_disconnect_continue_button.disabled = false
	else:
		var verb := "se desconectó" if names.size() <= 1 else "se desconectaron"
		_disconnect_subtitle.text = "%s %s durante el combate.\nEsperando la decisión del anfitrión..." % [joined, verb]
		_disconnect_wait_button.visible = false
		_disconnect_continue_button.visible = false
	_disconnect_layer.move_to_front()


func _on_disconnect_wait_pressed() -> void:
	if not _adventure_paused or _online == null or not _online.is_host:
		return
	_play_sfx(_ui_click_player, 0.02)
	_adventure_wait_confirmed = true
	_refresh_disconnect_overlay()
	_update_ui()


func _on_disconnect_continue_pressed() -> void:
	if not _adventure_paused or _online == null or not _online.is_host:
		return
	var adv := game as AdventureGame
	if adv == null:
		return
	_play_sfx(_ui_click_player, 0.02)
	var owners: Array[int] = []
	for owner_variant in _adventure_paused_owners:
		owners.append(int(owner_variant))
	var names: Array[String] = []
	for owner_id in owners:
		names.append(_player_display_name(owner_id))
	var removal: Dictionary = adv.remove_owners_units(owners)
	_online.drop_disconnected_owners(owners)
	_adventure_paused = false
	_adventure_paused_owners.clear()
	_adventure_wait_confirmed = false
	_paused_display_names.clear()
	_duck_music(false)
	if not names.is_empty():
		var verb := "abandona" if names.size() <= 1 else "abandonan"
		_append_log("%s %s el combate; sus unidades se retiran." % [", ".join(names), verb])
	if bool(removal.get("new_round", false)):
		_append_log("Ronda %d · Por iniciativa" % adv.round_number())
		_play_sfx(_turn_player)
	_clear_selection()
	_sync_board()
	_update_ui()
	_refresh_disconnect_overlay()
	if adv.active_unit_id >= 0:
		_show_turn_banner_for_active()
	var event := {
		"kind": "remove_units", "owners": owners,
		"removed_ids": removal.get("removed_ids", []),
	}
	_begin_adventure_turn_flow(event)


func _show_result_overlay() -> void:
	if game.winner == -1:
		return
	var focus_target: Button = _result_new_button
	if mode == GameMode.LOCAL_PVP:
		_result_title.text = "¡VICTORIA DE %s!" % TEAM_LABELS[game.winner].to_upper()
		_result_title.add_theme_color_override("font_color", TEAM_COLORS[game.winner])
		_result_subtitle.text = "El %s conquista el campo de batalla en %d turnos." % [REALM_NAMES[game.winner], game.turn_number]
		_result_new_button.text = "NUEVA PARTIDA"
		_result_new_button.disabled = false
	else:
		var adv := game as AdventureGame
		var round_no := adv.round_number() if adv != null else 1
		if game.winner == TacticsGame.Team.BLUE:
			_result_title.text = "¡VICTORIA!"
			_result_title.add_theme_color_override("font_color", TEAM_COLORS[TacticsGame.Team.BLUE])
			_result_subtitle.text = "Los héroes limpian el campo en la ronda %d." % round_no
		else:
			_result_title.text = "DERROTA"
			_result_title.add_theme_color_override("font_color", TEAM_COLORS[TacticsGame.Team.RED])
			_result_subtitle.text = "Los héroes han caído en la ronda %d." % round_no
		if mode == GameMode.ONLINE_ADVENTURE:
			_result_new_button.text = "NUEVA PARTIDA" if _online.is_host else "ESPERANDO AL ANFITRIÓN"
			_result_new_button.disabled = not _online.is_host
			if not _online.is_host:
				focus_target = _result_menu_button
		else:
			_result_new_button.text = "NUEVA AVENTURA"
			_result_new_button.disabled = false
	_result_layer.visible = true
	focus_target.call_deferred("grab_focus")


func _open_pause() -> void:
	if screen != Screen.GAME or _result_layer.visible or _auto_end_pending or _adventure_paused:
		return
	if mode != GameMode.LOCAL_PVP:
		if _adventure_busy or _adventure_enemy_running:
			return
		_clear_selection()
		_pause_restart_button.disabled = mode == GameMode.ONLINE_ADVENTURE and not _online.is_host
	else:
		if phase == Phase.TARGETING:
			_finish_wait()
			if _auto_end_pending:
				return
		else:
			_clear_selection()
		_pause_restart_button.disabled = false
	_sync_board()
	_update_ui()
	_play_sfx(_ui_click_player, 0.02)
	_duck_music(true)
	_clear_turn_banner()
	_pause_layer.visible = true
	_pause_resume_button.call_deferred("grab_focus")


func _on_main_menu_pressed() -> void:
	_show_menu()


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

	if _update_layer != null and _update_layer.visible:
		if event.is_action_pressed("back") and not _update_busy:
			_on_update_close_pressed()
		return

	if _rooms_layer != null and _rooms_layer.visible:
		if event.is_action_pressed("back"):
			_close_saved_rooms()
		return

	if _settings_layer.visible:
		if event.is_action_pressed("back"):
			_close_settings()
		return

	if _adventure_paused:
		return

	if screen == Screen.MENU:
		if event.is_action_pressed("back"):
			_quit_game()
		return

	if screen == Screen.LOBBY:
		if event.is_action_pressed("back"):
			_on_lobby_leave_pressed()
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

	if mode != GameMode.LOCAL_PVP:
		if _adventure_busy:
			return
		if event.is_action_pressed("back"):
			if selected_unit != null and _action_focus != "":
				_cancel_action_focus()
			elif selected_unit != null and _ability_menu_open:
				_ability_menu_open = false
				_sync_board()
				_update_ui()
			elif selected_unit != null:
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
