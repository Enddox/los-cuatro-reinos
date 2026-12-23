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

@onready var board_view: TacticsBoardView = $BoardView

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
var _pause_layer: ColorRect
var _pause_resume_button: Button
var _result_layer: ColorRect
var _result_title: Label
var _result_subtitle: Label
var _result_new_button: Button

var _hint_tertiary: Label
var _turn_banner: Label
var _banner_tween: Tween = null
var _audio_muted: bool = false
var _quitting: bool = false
var _sfx_rng := RandomNumberGenerator.new()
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
	_build_hud()
	_build_turn_banner()
	_setup_audio()
	_build_menu_overlay()
	_build_pause_overlay()
	_build_result_overlay()
	board_view.square_clicked.connect(_on_board_square_clicked)
	_show_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_game()


func _quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	_clear_turn_banner()
	for player in _audio_players:
		if player != null:
			player.stop()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()


func _exit_tree() -> void:
	for player in _audio_players:
		if player != null:
			player.stop()
			player.stream = null
	_audio_players.clear()


func _make_hud_panel(panel_position: Vector2, panel_size: Vector2, margin_h: int = 12, margin_v: int = 10) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = panel_position
	panel.size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", GameStyle.flat(GameStyle.PANEL, 3, GameStyle.BORDER, 2, 0))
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
	var brand := GameStyle.make_label("LOS CUATRO REINOS", 18, GameStyle.ACCENT_CYAN)
	brand.add_theme_font_override("font", GameStyle.bold_font(0.8))
	header_row.add_child(brand)
	var brand_spacer := Control.new()
	brand_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(brand_spacer)
	var tag := GameStyle.make_label("PVP", 10, GameStyle.TEXT_MUTED)
	tag.add_theme_font_override("font", GameStyle.bold_font(0.35))
	header_row.add_child(tag)

	_status_label = GameStyle.make_label("Turno de Azul", 24, GameStyle.TEXT)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size = Vector2(0, 30)
	_status_label.add_theme_font_override("font", GameStyle.bold_font(0.55))
	status_box.add_child(_status_label)

	_mode_label = GameStyle.make_label("PVP LOCAL · TURNO 1", 12, GameStyle.TEXT_MUTED)
	_mode_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_mode_label)

	# Action bar.
	var action_box := _make_hud_panel(Vector2(16, 140), Vector2(360, 56), 8, 8)
	action_box.add_theme_constant_override("separation", 0)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	action_box.add_child(action_row)

	_end_turn_button = GameStyle.make_button("FIN TURNO", true, 0.0, 11, 36.0)
	_end_turn_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_turn_button.size_flags_stretch_ratio = 1.5
	_end_turn_button.tooltip_text = "Terminar el turno del equipo actual (E)"
	_end_turn_button.pressed.connect(_on_end_turn_pressed)
	action_row.add_child(_end_turn_button)

	_flip_button = GameStyle.make_button("GIRAR", false, 0.0, 11, 36.0)
	_flip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flip_button.tooltip_text = "Girar la vista del tablero (F)"
	_flip_button.pressed.connect(_on_flip_pressed)
	action_row.add_child(_flip_button)

	_restart_button = GameStyle.make_button("REINICIAR", false, 0.0, 11, 36.0)
	_restart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restart_button.tooltip_text = "Reiniciar la partida (N)"
	_restart_button.pressed.connect(_on_restart_pressed)
	action_row.add_child(_restart_button)

	_menu_button = GameStyle.make_button("MENÚ", false, 0.0, 11, 36.0)
	_menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_button.tooltip_text = "Pausa (Esc)"
	_menu_button.pressed.connect(_open_pause)
	action_row.add_child(_menu_button)

	# Top-right info card (classes or selected unit).
	var info_box := _make_hud_panel(Vector2(1004, 16), Vector2(260, 224), 14, 12)
	info_box.add_theme_constant_override("separation", 6)
	_info_title = GameStyle.make_label("CLASES", 12, GameStyle.ACCENT_CYAN)
	_info_title.add_theme_font_override("font", GameStyle.bold_font(0.5))
	info_box.add_child(_info_title)
	_info_body = GameStyle.make_label("", 12, GameStyle.TEXT)
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_box.add_child(_info_body)

	# Bottom-right battle log.
	var log_box := _make_hud_panel(Vector2(1004, 426), Vector2(260, 268), 12, 10)
	log_box.add_theme_constant_override("separation", 6)
	var log_title := GameStyle.make_label("REGISTRO", 12, GameStyle.ACCENT_CYAN)
	log_title.add_theme_font_override("font", GameStyle.bold_font(0.5))
	log_box.add_child(log_title)
	var log_panel := PanelContainer.new()
	log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.add_theme_stylebox_override("panel", GameStyle.flat(GameStyle.BG_SOFT, 2, GameStyle.BORDER, 1, 8))
	log_box.add_child(log_panel)
	_log_label = GameStyle.make_label("", 12, GameStyle.TEXT_MUTED)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.add_child(_log_label)

	# Bottom-left controls reminder.
	var hint_box := _make_hud_panel(Vector2(16, 620), Vector2(360, 84), 12, 8)
	hint_box.add_theme_constant_override("separation", 2)
	var hint_primary := GameStyle.make_label("CLIC: elige unidad y casilla azul o enemigo rojo", 11, GameStyle.TEXT_MUTED)
	hint_box.add_child(hint_primary)
	var hint_secondary := GameStyle.make_label("Esc: esperar / cancelar / pausa  ·  E: fin del turno", 11, GameStyle.TEXT_DIM)
	hint_box.add_child(hint_secondary)
	_hint_tertiary = GameStyle.make_label("N: reiniciar  ·  F: girar  ·  M: sonido  ·  F11: pantalla completa", 11, GameStyle.TEXT_DIM)
	hint_box.add_child(_hint_tertiary)


func _build_turn_banner() -> void:
	_turn_banner = GameStyle.make_label("", 46, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_turn_banner.position = Vector2(140, 270)
	_turn_banner.size = Vector2(1000, 72)
	_turn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_banner.add_theme_font_override("font", GameStyle.bold_font(0.95))
	_turn_banner.add_theme_constant_override("outline_size", 10)
	_turn_banner.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.06, 0.95))
	_turn_banner.modulate.a = 0.0
	add_child(_turn_banner)


func _show_turn_banner(team: int) -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_turn_banner.text = "TURNO DEL ALBA" if team == TacticsGame.Team.BLUE else "TURNO DEL OCASO"
	_turn_banner.add_theme_color_override("font_color", TEAM_COLORS[team])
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
	_update_audio_hint()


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
	var index := AudioServer.get_bus_index(MUSIC_BUS)
	if index == -1:
		return
	AudioServer.set_bus_volume_linear(index, MUSIC_BUS_DUCKED_LINEAR if ducked else MUSIC_BUS_LINEAR)


func _toggle_audio_muted() -> void:
	_audio_muted = not _audio_muted
	for bus in [MUSIC_BUS, SFX_BUS]:
		var index := AudioServer.get_bus_index(bus)
		if index != -1:
			AudioServer.set_bus_mute(index, _audio_muted)
	_update_audio_hint()
	if not _audio_muted:
		_play_sfx(_ui_click_player, 0.02)


func _update_audio_hint() -> void:
	if _hint_tertiary == null:
		return
	if _audio_muted:
		_hint_tertiary.text = "N: reiniciar  ·  F: girar  ·  M: activar sonido  ·  F11"
	else:
		_hint_tertiary.text = "N: reiniciar  ·  F: girar  ·  M: silenciar  ·  F11: pantalla completa"


func _create_overlay(panel_width: float) -> Dictionary:
	var layer := ColorRect.new()
	layer.color = Color(0.012, 0.028, 0.042, 0.86)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.visible = false
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_width, 0)
	panel.add_theme_stylebox_override("panel", GameStyle.flat(GameStyle.PANEL, 4, GameStyle.BORDER_STRONG, 2, 0))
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

	var title := GameStyle.make_label("LOS CUATRO REINOS", 44, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", GameStyle.bold_font(0.95))
	vbox.add_child(title)

	var subtitle := GameStyle.make_label(
			"EL ALBA CONTRA EL OCASO  ·  TÁCTICO PVP  ·  2 JUGADORES",
			13,
			GameStyle.ACCENT,
			HORIZONTAL_ALIGNMENT_CENTER
	)
	subtitle.add_theme_font_override("font", GameStyle.bold_font(0.4))
	vbox.add_child(subtitle)

	var top_spacer := Control.new()
	top_spacer.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(top_spacer)

	_menu_play_button = GameStyle.make_button("2 JUGADORES  ·  PVP", true, 0.0, 19, 50.0)
	_menu_play_button.pressed.connect(_on_menu_play_pressed)
	vbox.add_child(_menu_play_button)

	var rules_title := GameStyle.make_label("CÓMO SE JUEGA", 12, GameStyle.ACCENT_CYAN)
	rules_title.add_theme_font_override("font", GameStyle.bold_font(0.45))
	vbox.add_child(rules_title)

	var rules := GameStyle.make_label(
			"•  Dos equipos: Azul y Rojo. Los turnos se alternan en el mismo equipo.\n" +
			"•  Cada unidad puede moverse y luego atacar, o atacar sin moverse, una vez por turno.\n" +
			"•  Guerrero: cuerpo a cuerpo (alcance 1). Arquero: a distancia (alcance 2).\n" +
			"•  Solo ataque básico: sin armas, habilidades ni objetos. No hay IA.\n" +
			"•  Gana el primer reino que derrote a todas las unidades enemigas.",
			13,
			GameStyle.TEXT_MUTED
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(rules)

	var bottom_spacer := Control.new()
	bottom_spacer.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(bottom_spacer)

	var hint := GameStyle.make_label(
			"Clic para mover y atacar  ·  Esc pausa/cancelar  ·  E fin del turno\nN reiniciar  ·  F girar  ·  M sonido  ·  F11 pantalla completa\nEsc en este menú cierra el juego",
			12,
			GameStyle.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER
	)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(hint)


func _build_pause_overlay() -> void:
	var built := _create_overlay(430.0)
	_pause_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	var title := GameStyle.make_label("PAUSA", 40, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", GameStyle.bold_font(0.8))
	vbox.add_child(title)

	var subtitle := GameStyle.make_label("La batalla espera.", 14, GameStyle.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(subtitle)

	_pause_resume_button = GameStyle.make_button("CONTINUAR", true, 0.0, 17, 46.0)
	_pause_resume_button.pressed.connect(_close_pause)
	vbox.add_child(_pause_resume_button)

	var restart_button := GameStyle.make_button("REINICIAR PARTIDA", false, 0.0, 17, 46.0)
	restart_button.pressed.connect(_on_restart_pressed)
	vbox.add_child(restart_button)

	var main_menu_button := GameStyle.make_button("MENÚ PRINCIPAL", false, 0.0, 17, 46.0)
	main_menu_button.pressed.connect(_show_menu)
	vbox.add_child(main_menu_button)


func _build_result_overlay() -> void:
	var built := _create_overlay(520.0)
	_result_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	_result_title = GameStyle.make_label("¡VICTORIA AZUL!", 40, GameStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_result_title.add_theme_font_override("font", GameStyle.bold_font(0.85))
	vbox.add_child(_result_title)

	_result_subtitle = GameStyle.make_label("", 16, GameStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_result_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_result_subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	_result_new_button = GameStyle.make_button("NUEVA PARTIDA", true, 0.0, 17, 46.0)
	_result_new_button.pressed.connect(_on_restart_pressed)
	vbox.add_child(_result_new_button)

	var main_menu_button := GameStyle.make_button("MENÚ PRINCIPAL", false, 0.0, 17, 46.0)
	main_menu_button.pressed.connect(_show_menu)
	vbox.add_child(main_menu_button)


func _show_menu() -> void:
	screen = Screen.MENU
	game.reset()
	_flipped = false
	_clear_selection()
	board_view.clear_effects()
	_clear_turn_banner()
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
	_menu_layer.visible = false
	_pause_layer.visible = false
	_result_layer.visible = false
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
	elif phase == Phase.MOVING:
		status = "Mueve o ataca"
		status_color = GameStyle.ACCENT
	elif phase == Phase.TARGETING:
		status = "Ataca o espera"
		status_color = GameStyle.ACCENT
	elif game.all_team_done(game.active_team):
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

	var active := screen == Screen.GAME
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
	_info_title.add_theme_color_override("font_color", GameStyle.ACCENT_CYAN)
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
	if screen != Screen.GAME or _pause_layer.visible or _result_layer.visible:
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


func _finish_wait() -> void:
	if selected_unit == null:
		return
	var waiting := selected_unit
	_append_log("%s espera" % _piece_label(waiting))
	game.finish_unit(waiting)
	_clear_selection()
	_sync_board()
	_update_ui()


func _on_end_turn_pressed() -> void:
	if screen != Screen.GAME or _pause_layer.visible or _result_layer.visible or game.winner != -1:
		return
	_clear_selection()
	if game.end_turn():
		_append_log("Turno %d · %s" % [game.turn_number, TEAM_LABELS[game.active_team]])
		_play_sfx(_turn_player)
		_sync_board()
		_update_ui()
		_show_turn_banner(game.active_team)
		return
	_sync_board()
	_update_ui()


func _on_restart_pressed() -> void:
	if screen != Screen.GAME:
		return
	_play_sfx(_ui_click_player, 0.02)
	_start_game()


func _on_flip_pressed() -> void:
	if screen != Screen.GAME:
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
	if screen != Screen.GAME or _result_layer.visible:
		return
	if phase == Phase.TARGETING:
		_finish_wait()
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


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		_toggle_fullscreen()
		return

	if event.is_action_pressed("mute"):
		_toggle_audio_muted()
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
