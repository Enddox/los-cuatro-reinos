class_name ChessMain
extends Control

## Game flow, input, AI turns, side panel and overlays for complete chess.

enum Mode { TWO_PLAYERS, VS_CPU }
enum Difficulty { EASY, NORMAL, HARD }
enum Screen { MENU, GAME }

const AI_DELAY_SECONDS := 0.32

@onready var board_view: ChessBoardView = $BoardView

var engine := ChessEngine.new()
var screen: Screen = Screen.MENU
var mode: Mode = Mode.TWO_PLAYERS
var difficulty: Difficulty = Difficulty.NORMAL
var human_color: int = ChessEngine.WHITE
var game_result: Dictionary = {}
var _board_orientation_flipped: bool = false
var _selected_square: int = -1
var _legal_targets: Dictionary = {}
var _selected_moves: Array[ChessMove] = []
var _pending_promotion_moves: Array[ChessMove] = []
var _ai_thinking: bool = false
var _ai_serial: int = 0
var _ai_thread: Thread = null

var _status_label: Label
var _mode_label: Label
var _moves_scroll: ScrollContainer
var _moves_grid: GridContainer
var _undo_button: Button
var _flip_button: Button
var _new_button: Button
var _menu_button: Button

var _menu_layer: ColorRect
var _menu_buttons: Array[Button] = []
var _difficulty_buttons: Array[Button] = []

var _pause_layer: ColorRect
var _pause_resume_button: Button

var _result_layer: ColorRect
var _result_title: Label
var _result_subtitle: Label
var _result_new_button: Button

var _promotion_layer: ColorRect
var _promotion_queen_button: Button
var _promotion_buttons: Dictionary = {}


func _ready() -> void:
	_build_hud()
	_build_menu_overlay()
	_build_pause_overlay()
	_build_result_overlay()
	_build_promotion_overlay()
	board_view.square_clicked.connect(_on_board_square_clicked)
	_show_menu()


func _make_hud_panel(panel_position: Vector2, panel_size: Vector2, margin_h: int = 12, margin_v: int = 10) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = panel_position
	panel.size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", ChessStyle.flat(ChessStyle.PANEL, 3, ChessStyle.BORDER, 2, 0))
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
	var brand := ChessStyle.make_label("CHESS", 20, ChessStyle.ACCENT_CYAN)
	brand.add_theme_font_override("font", ChessStyle.bold_font(0.8))
	header_row.add_child(brand)
	var brand_spacer := Control.new()
	brand_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(brand_spacer)
	var tag := ChessStyle.make_label("COMPLETE RULES", 10, ChessStyle.TEXT_MUTED)
	tag.add_theme_font_override("font", ChessStyle.bold_font(0.35))
	header_row.add_child(tag)

	_status_label = ChessStyle.make_label("White to move", 25, ChessStyle.TEXT)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size = Vector2(0, 30)
	_status_label.add_theme_font_override("font", ChessStyle.bold_font(0.55))
	status_box.add_child(_status_label)

	_mode_label = ChessStyle.make_label("", 12, ChessStyle.TEXT_MUTED)
	_mode_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_box.add_child(_mode_label)

	# Action bar.
	var action_box := _make_hud_panel(Vector2(16, 140), Vector2(360, 56), 8, 8)
	action_box.add_theme_constant_override("separation", 0)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	action_box.add_child(action_row)

	_undo_button = ChessStyle.make_button("UNDO", false, 0.0, 12, 36.0)
	_undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_button.tooltip_text = "Undo (U)"
	_undo_button.pressed.connect(_on_undo_pressed)
	action_row.add_child(_undo_button)

	_flip_button = ChessStyle.make_button("FLIP", false, 0.0, 12, 36.0)
	_flip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flip_button.tooltip_text = "Flip board (F)"
	_flip_button.pressed.connect(_on_flip_pressed)
	action_row.add_child(_flip_button)

	_new_button = ChessStyle.make_button("NEW", true, 0.0, 12, 36.0)
	_new_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_button.tooltip_text = "New game (N)"
	_new_button.pressed.connect(_on_new_game_pressed)
	action_row.add_child(_new_button)

	_menu_button = ChessStyle.make_button("MENU", false, 0.0, 12, 36.0)
	_menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_button.tooltip_text = "Pause (Esc)"
	_menu_button.pressed.connect(_open_pause)
	action_row.add_child(_menu_button)

	# Top-right rules card.
	var rules_box := _make_hud_panel(Vector2(1004, 16), Vector2(260, 208), 14, 12)
	rules_box.add_theme_constant_override("separation", 5)
	var rules_title := ChessStyle.make_label("RULES ACTIVE", 12, ChessStyle.ACCENT_CYAN)
	rules_title.add_theme_font_override("font", ChessStyle.bold_font(0.5))
	rules_box.add_child(rules_title)
	var rules: Array[String] = [
		"•  Castling & en passant",
		"•  Promotion  Q / R / B / N",
		"•  Check, mate & stalemate",
		"•  50-move rule",
		"•  Threefold repetition",
		"•  Insufficient material",
	]
	for rule_text in rules:
		var rule_label := ChessStyle.make_label(rule_text, 12, Color("9bd4ac"))
		rules_box.add_child(rule_label)
	var rules_spacer := Control.new()
	rules_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rules_box.add_child(rules_spacer)
	var rules_footer := ChessStyle.make_label("8 x 8  ·  DIORAMA BOARD", 10, ChessStyle.TEXT_DIM)
	rules_box.add_child(rules_footer)

	# Bottom-right move log.
	var moves_box := _make_hud_panel(Vector2(1004, 432), Vector2(260, 262), 10, 10)
	moves_box.add_theme_constant_override("separation", 6)
	var moves_title := ChessStyle.make_label("MOVE LOG", 12, ChessStyle.ACCENT_CYAN)
	moves_title.add_theme_font_override("font", ChessStyle.bold_font(0.5))
	moves_box.add_child(moves_title)

	var moves_panel := PanelContainer.new()
	moves_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	moves_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	moves_panel.add_theme_stylebox_override("panel", ChessStyle.flat(ChessStyle.BG_SOFT, 2, ChessStyle.BORDER, 1, 8))
	moves_box.add_child(moves_panel)

	_moves_scroll = ScrollContainer.new()
	_moves_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_moves_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	moves_panel.add_child(_moves_scroll)

	_moves_grid = GridContainer.new()
	_moves_grid.columns = 3
	_moves_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_moves_grid.add_theme_constant_override("h_separation", 5)
	_moves_grid.add_theme_constant_override("v_separation", 3)
	_moves_scroll.add_child(_moves_grid)

	# Bottom-left controls reminder.
	var hint_box := _make_hud_panel(Vector2(16, 634), Vector2(360, 70), 12, 8)
	hint_box.add_theme_constant_override("separation", 2)
	var hint_primary := ChessStyle.make_label("CLICK a piece, then a highlighted tile", 12, ChessStyle.TEXT_MUTED)
	hint_box.add_child(hint_primary)
	var hint_secondary := ChessStyle.make_label("U Undo  ·  F Flip  ·  N New  ·  Esc Pause  ·  F11 Fullscreen", 11, ChessStyle.TEXT_DIM)
	hint_box.add_child(hint_secondary)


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
	panel.add_theme_stylebox_override("panel", ChessStyle.flat(ChessStyle.PANEL, 4, ChessStyle.BORDER_STRONG, 2, 0))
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
	var built := _create_overlay(640.0)
	_menu_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	var title := ChessStyle.make_label("CHESS", 58, ChessStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", ChessStyle.bold_font(0.95))
	vbox.add_child(title)

	var subtitle := ChessStyle.make_label(
			"COMPLETE RULES  ·  LOCAL PLAY  ·  CPU OPPONENT",
			13,
			ChessStyle.ACCENT,
			HORIZONTAL_ALIGNMENT_CENTER
	)
	subtitle.add_theme_font_override("font", ChessStyle.bold_font(0.4))
	vbox.add_child(subtitle)

	var top_spacer := Control.new()
	top_spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(top_spacer)

	var choose_label := ChessStyle.make_label("CHOOSE A GAME", 12, ChessStyle.TEXT_MUTED)
	choose_label.add_theme_font_override("font", ChessStyle.bold_font(0.4))
	vbox.add_child(choose_label)

	var two_players_button := ChessStyle.make_button("2 PLAYERS", true, 0.0, 18, 48.0)
	two_players_button.pressed.connect(_on_menu_two_players_pressed)
	vbox.add_child(two_players_button)
	_menu_buttons.append(two_players_button)

	var white_button := ChessStyle.make_button("PLAY AS WHITE  ·  VS CPU", false, 0.0, 18, 48.0)
	white_button.pressed.connect(_on_menu_white_pressed)
	vbox.add_child(white_button)
	_menu_buttons.append(white_button)

	var black_button := ChessStyle.make_button("PLAY AS BLACK  ·  VS CPU", false, 0.0, 18, 48.0)
	black_button.pressed.connect(_on_menu_black_pressed)
	vbox.add_child(black_button)
	_menu_buttons.append(black_button)

	var difficulty_label := ChessStyle.make_label("CPU DIFFICULTY", 12, ChessStyle.TEXT_MUTED)
	difficulty_label.add_theme_font_override("font", ChessStyle.bold_font(0.4))
	vbox.add_child(difficulty_label)

	var difficulty_row := HBoxContainer.new()
	difficulty_row.add_theme_constant_override("separation", 8)
	vbox.add_child(difficulty_row)
	var difficulty_names: Array[String] = ["EASY", "NORMAL", "HARD"]
	for index in 3:
		var difficulty_button := ChessStyle.make_toggle_button(difficulty_names[index], 14)
		difficulty_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		difficulty_button.pressed.connect(_on_difficulty_button_pressed.bind(index))
		difficulty_row.add_child(difficulty_button)
		_difficulty_buttons.append(difficulty_button)

	var hint := ChessStyle.make_label(
			"Click a piece, then click a highlighted square.\nN New game   ·   U Undo   ·   F Flip board   ·   F11 Fullscreen\nEsc quits from this menu.",
			13,
			ChessStyle.TEXT_MUTED,
			HORIZONTAL_ALIGNMENT_CENTER
	)
	vbox.add_child(hint)
	_refresh_difficulty_buttons()


func _build_pause_overlay() -> void:
	var built := _create_overlay(430.0)
	_pause_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	var title := ChessStyle.make_label("PAUSED", 40, ChessStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", ChessStyle.bold_font(0.8))
	vbox.add_child(title)

	var subtitle := ChessStyle.make_label(
			"The game is waiting for you.",
			14,
			ChessStyle.TEXT_MUTED,
			HORIZONTAL_ALIGNMENT_CENTER
	)
	vbox.add_child(subtitle)

	_pause_resume_button = ChessStyle.make_button("RESUME", true, 0.0, 17, 46.0)
	_pause_resume_button.pressed.connect(_close_pause)
	vbox.add_child(_pause_resume_button)

	var new_game_button := ChessStyle.make_button("NEW GAME", false, 0.0, 17, 46.0)
	new_game_button.pressed.connect(_on_new_game_pressed)
	vbox.add_child(new_game_button)

	var main_menu_button := ChessStyle.make_button("MAIN MENU", false, 0.0, 17, 46.0)
	main_menu_button.pressed.connect(_show_menu)
	vbox.add_child(main_menu_button)


func _build_result_overlay() -> void:
	var built := _create_overlay(500.0)
	_result_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	_result_title = ChessStyle.make_label("CHECKMATE", 42, ChessStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_result_title.add_theme_font_override("font", ChessStyle.bold_font(0.85))
	vbox.add_child(_result_title)

	_result_subtitle = ChessStyle.make_label("", 16, ChessStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_result_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_result_subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	_result_new_button = ChessStyle.make_button("NEW GAME", true, 0.0, 17, 46.0)
	_result_new_button.pressed.connect(_on_new_game_pressed)
	vbox.add_child(_result_new_button)

	var main_menu_button := ChessStyle.make_button("MAIN MENU", false, 0.0, 17, 46.0)
	main_menu_button.pressed.connect(_show_menu)
	vbox.add_child(main_menu_button)


func _build_promotion_overlay() -> void:
	var built := _create_overlay(600.0)
	_promotion_layer = built["layer"] as ColorRect
	var vbox := built["vbox"] as VBoxContainer

	var title := ChessStyle.make_label("PAWN PROMOTION", 13, ChessStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", ChessStyle.bold_font(0.45))
	vbox.add_child(title)

	var prompt := ChessStyle.make_label("Choose the piece for your pawn", 24, ChessStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	prompt.add_theme_font_override("font", ChessStyle.bold_font(0.55))
	vbox.add_child(prompt)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	var choices: Array[Array] = [
		["QUEEN", ChessEngine.QUEEN],
		["ROOK", ChessEngine.ROOK],
		["BISHOP", ChessEngine.BISHOP],
		["KNIGHT", ChessEngine.KNIGHT],
	]
	for entry in choices:
		var label: String = entry[0]
		var piece_type: int = entry[1]
		var choice_button := ChessStyle.make_button(label, piece_type == ChessEngine.QUEEN, 0.0, 15, 56.0)
		choice_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice_button.pressed.connect(_on_promotion_pressed.bind(piece_type))
		row.add_child(choice_button)
		_promotion_buttons[piece_type] = choice_button
		if piece_type == ChessEngine.QUEEN:
			_promotion_queen_button = choice_button

	var cancel_button := ChessStyle.make_button("CANCEL  ·  ESC", false, 0.0, 13, 38.0)
	cancel_button.pressed.connect(_cancel_promotion)
	vbox.add_child(cancel_button)


func _show_menu() -> void:
	screen = Screen.MENU
	_cancel_ai()
	_cancel_promotion()
	_pause_layer.visible = false
	_result_layer.visible = false
	_menu_layer.visible = true
	engine = ChessEngine.new()
	game_result = engine.get_game_result()
	_board_orientation_flipped = false
	_clear_selection()
	_sync_board()
	_update_side_panel()
	_refresh_difficulty_buttons()
	_menu_buttons[0].call_deferred("grab_focus")


func _start_game(new_mode: Mode, new_difficulty: Difficulty, new_human_color: int) -> void:
	_menu_layer.visible = false
	_pause_layer.visible = false
	_result_layer.visible = false
	_cancel_promotion()
	screen = Screen.GAME
	mode = new_mode
	difficulty = new_difficulty
	human_color = new_human_color
	_cancel_ai()
	engine = ChessEngine.new()
	game_result = engine.get_game_result()
	_board_orientation_flipped = mode == Mode.VS_CPU and human_color == ChessEngine.BLACK
	_clear_selection()
	_sync_board()
	_update_side_panel()
	if _needs_ai_turn():
		_schedule_ai()


func _clear_selection() -> void:
	_selected_square = -1
	_legal_targets.clear()
	_selected_moves.clear()
	if board_view != null:
		board_view.selected_square = -1
		board_view.legal_targets = _legal_targets


func _sync_board() -> void:
	board_view.engine = engine
	board_view.flipped = _board_orientation_flipped
	board_view.selected_square = _selected_square
	board_view.legal_targets = _legal_targets
	var last_move: ChessMove = null
	if not engine.history.is_empty():
		last_move = engine.history[engine.history.size() - 1]
	board_view.last_move = last_move
	board_view.check_square = engine.king_square[engine.side_to_move] if engine.is_in_check(engine.side_to_move) else -1
	board_view.queue_redraw()


func _update_side_panel() -> void:
	_mode_label.text = _mode_text()

	var status := "White to move"
	var status_color := ChessStyle.TEXT
	if screen == Screen.MENU:
		status = "White to move"
	elif bool(game_result.get("over", false)):
		status = _result_short_text()
		status_color = ChessStyle.ACCENT
	elif _ai_thinking:
		status = "CPU is thinking..."
		status_color = ChessStyle.ACCENT
	else:
		var side_name := "White" if engine.side_to_move == ChessEngine.WHITE else "Black"
		if engine.is_in_check(engine.side_to_move):
			status = "%s is in check" % side_name
			status_color = ChessStyle.DANGER
		else:
			status = "%s to move" % side_name
	_status_label.text = status
	_status_label.add_theme_color_override("font_color", status_color)
	_update_moves_view()
	_update_button_states()


func _mode_text() -> String:
	if mode == Mode.TWO_PLAYERS:
		return "2 PLAYERS  ·  LOCAL"
	if screen == Screen.MENU:
		return "VS CPU"
	var color_text := "WHITE" if human_color == ChessEngine.WHITE else "BLACK"
	return "VS CPU  ·  YOU PLAY %s  ·  %s" % [color_text, _difficulty_name()]


func _difficulty_name() -> String:
	match difficulty:
		Difficulty.EASY: return "EASY"
		Difficulty.HARD: return "HARD"
		_: return "NORMAL"


func _result_short_text() -> String:
	match str(game_result.get("reason", "")):
		"checkmate": return "Checkmate"
		"stalemate": return "Draw  ·  Stalemate"
		"fifty_move": return "Draw  ·  50-move rule"
		"threefold": return "Draw  ·  Repetition"
		"insufficient_material": return "Draw  ·  Material"
	return "Game over"


func _update_moves_view() -> void:
	for child in _moves_grid.get_children():
		_moves_grid.remove_child(child)
		child.queue_free()

	var sans := engine.history_san
	var total_plies := sans.size()
	if total_plies == 0:
		var blank_left := ChessStyle.make_label("", 14, ChessStyle.TEXT_MUTED)
		blank_left.custom_minimum_size.x = 24
		_moves_grid.add_child(blank_left)
		var placeholder := ChessStyle.make_label("No moves yet", 14, ChessStyle.TEXT_MUTED)
		placeholder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		placeholder.custom_minimum_size.x = 160
		_moves_grid.add_child(placeholder)
		var blank_right := ChessStyle.make_label("", 14, ChessStyle.TEXT_MUTED)
		_moves_grid.add_child(blank_right)
		return

	for index in range(0, total_plies, 2):
		var move_number := (index >> 1) + 1
		var number_label := ChessStyle.make_label("%d." % move_number, 13, ChessStyle.TEXT_MUTED)
		number_label.custom_minimum_size.x = 26
		_moves_grid.add_child(number_label)

		var white_label := ChessStyle.make_label(sans[index], 15, ChessStyle.ACCENT if index == total_plies - 1 else ChessStyle.TEXT)
		white_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		white_label.custom_minimum_size.x = 84
		_moves_grid.add_child(white_label)

		if index + 1 < total_plies:
			var black_label := ChessStyle.make_label(sans[index + 1], 15, ChessStyle.ACCENT if index + 1 == total_plies - 1 else ChessStyle.TEXT)
			black_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			black_label.custom_minimum_size.x = 84
			_moves_grid.add_child(black_label)
		else:
			var empty_label := ChessStyle.make_label("", 15, ChessStyle.TEXT)
			empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_label.custom_minimum_size.x = 84
			_moves_grid.add_child(empty_label)

	_moves_scroll.set_deferred("scroll_vertical", 100000)


func _update_button_states() -> void:
	if _undo_button == null:
		return
	_undo_button.disabled = not _can_undo()
	_flip_button.disabled = screen != Screen.GAME
	_new_button.disabled = screen != Screen.GAME
	_menu_button.disabled = screen != Screen.GAME


func _can_undo() -> bool:
	if screen != Screen.GAME or engine.history.is_empty() or bool(game_result.get("over", false)):
		return false
	if mode == Mode.TWO_PLAYERS:
		return true
	return _human_moves_played() > 0


func _human_moves_played() -> int:
	var count := 0
	for index in engine.history.size():
		var mover := ChessEngine.WHITE if (index & 1) == 0 else ChessEngine.BLACK
		if mover == human_color:
			count += 1
	return count


func _refresh_difficulty_buttons() -> void:
	for index in _difficulty_buttons.size():
		_difficulty_buttons[index].button_pressed = index == int(difficulty)


func _needs_ai_turn() -> bool:
	return screen == Screen.GAME \
			and mode == Mode.VS_CPU \
			and not bool(game_result.get("over", false)) \
			and engine.side_to_move != human_color


func _ai_settings() -> Dictionary:
	match difficulty:
		Difficulty.EASY:
			return {"depth": 1, "budget": 300}
		Difficulty.HARD:
			return {"depth": 3, "budget": 2200}
		_:
			return {"depth": 2, "budget": 800}


func _schedule_ai() -> void:
	if not _needs_ai_turn():
		return
	_ai_serial += 1
	var serial := _ai_serial
	_ai_thinking = true
	_update_side_panel()
	await get_tree().create_timer(AI_DELAY_SECONDS).timeout
	if serial != _ai_serial or screen != Screen.GAME or not _needs_ai_turn():
		if serial == _ai_serial:
			_ai_thinking = false
			_update_side_panel()
		return
	_finish_ai_thread()
	var settings := _ai_settings()
	var search_engine := ChessEngine.new(engine.to_fen())
	_ai_thread = Thread.new()
	var start_error := _ai_thread.start(
			_ai_worker.bind(search_engine, int(settings["depth"]), int(settings["budget"]), serial)
	)
	if start_error != OK:
		_ai_thread = null
		_ai_thinking = false
		_update_side_panel()


func _ai_worker(search_engine: ChessEngine, depth: int, budget_ms: int, serial: int) -> Dictionary:
	var worker_ai := ChessAi.new()
	var chosen := worker_ai.choose_move(search_engine, depth, budget_ms)
	return {"serial": serial, "move": chosen}


func _process(_delta: float) -> void:
	if _ai_thread != null and not _ai_thread.is_alive():
		_finish_ai_thread()


func _finish_ai_thread() -> void:
	if _ai_thread == null:
		return
	var result: Variant = _ai_thread.wait_to_finish()
	_ai_thread = null
	if not _ai_thinking or screen != Screen.GAME:
		return
	var payload := result as Dictionary
	if payload == null or int(payload.get("serial", -1)) != _ai_serial:
		return
	_ai_thinking = false
	var chosen := payload.get("move", null) as ChessMove
	if chosen != null:
		_apply_engine_move(chosen)
	else:
		_update_side_panel()


func _cancel_ai() -> void:
	_ai_serial += 1
	_ai_thinking = false
	_finish_ai_thread()


func _exit_tree() -> void:
	_ai_serial += 1
	_ai_thinking = false
	_finish_ai_thread()


func _apply_engine_move(move: ChessMove) -> void:
	engine.push_move(move)
	_clear_selection()
	game_result = engine.get_game_result()
	_sync_board()
	_update_side_panel()
	if bool(game_result.get("over", false)):
		_show_result_overlay()
	elif _needs_ai_turn():
		_schedule_ai()


func _show_result_overlay() -> void:
	var reason := str(game_result.get("reason", ""))
	var result := int(game_result.get("result", -1))
	var subtitle := ""
	match reason:
		"checkmate":
			_result_title.text = "CHECKMATE"
			subtitle = "White wins" if result == ChessEngine.WHITE else "Black wins"
			if mode == Mode.VS_CPU:
				subtitle += "  ·  " + ("You win!" if result == human_color else "CPU wins")
		"stalemate":
			_result_title.text = "STALEMATE"
			subtitle = "Draw  ·  The side to move has no legal moves."
		"fifty_move":
			_result_title.text = "DRAW"
			subtitle = "Draw  ·  Fifty moves without a pawn move or capture."
		"threefold":
			_result_title.text = "DRAW"
			subtitle = "Draw  ·  The same position appeared three times."
		"insufficient_material":
			_result_title.text = "DRAW"
			subtitle = "Draw  ·  Neither side has enough material to checkmate."
		_:
			_result_title.text = "GAME OVER"
			subtitle = ""
	_result_subtitle.text = subtitle
	_result_layer.visible = true
	_result_new_button.call_deferred("grab_focus")


func _on_board_square_clicked(square: int) -> void:
	if screen != Screen.GAME or _promotion_layer.visible or _pause_layer.visible or _result_layer.visible:
		return
	if bool(game_result.get("over", false)) or _ai_thinking:
		return
	if mode == Mode.VS_CPU and engine.side_to_move != human_color:
		return

	if _selected_square >= 0 and _legal_targets.has(square):
		_attempt_human_move(square)
		return

	var piece := engine.board[square]
	if piece != ChessEngine.EMPTY and ChessEngine.piece_color(piece) == engine.side_to_move:
		_select_square(square)
	else:
		_clear_selection()
		_sync_board()


func _select_square(square: int) -> void:
	_selected_square = square
	_legal_targets.clear()
	_selected_moves.clear()
	for move in engine.generate_legal_moves():
		if move.from == square:
			_selected_moves.append(move)
			if not _legal_targets.has(move.to):
				_legal_targets[move.to] = move
	_sync_board()


func _attempt_human_move(target_square: int) -> void:
	var candidates: Array[ChessMove] = []
	for move in _selected_moves:
		if move.to == target_square:
			candidates.append(move)
	if candidates.is_empty():
		return
	if candidates.size() > 1 and candidates[0].promotion != 0:
		_open_promotion(candidates)
		return
	_apply_engine_move(candidates[0])


func _open_promotion(candidates: Array[ChessMove]) -> void:
	_pending_promotion_moves = candidates.duplicate()
	_promotion_layer.visible = true
	_promotion_queen_button.call_deferred("grab_focus")


func _on_promotion_pressed(promotion: int) -> void:
	if not _promotion_layer.visible:
		return
	var chosen: ChessMove = null
	for move in _pending_promotion_moves:
		if move.promotion == promotion:
			chosen = move
			break
	_cancel_promotion()
	if chosen != null:
		_apply_engine_move(chosen)


func _cancel_promotion() -> void:
	if _promotion_layer != null:
		_promotion_layer.visible = false
	_pending_promotion_moves.clear()


func _on_undo_pressed() -> void:
	if not _can_undo():
		return
	_cancel_ai()
	_cancel_promotion()
	_clear_selection()
	if mode == Mode.TWO_PLAYERS:
		engine.undo_move()
	else:
		if engine.side_to_move == human_color and not engine.history.is_empty():
			engine.undo_move()
		if not engine.history.is_empty():
			engine.undo_move()
	game_result = engine.get_game_result()
	_result_layer.visible = false
	_sync_board()
	_update_side_panel()
	if _needs_ai_turn():
		_schedule_ai()


func _on_flip_pressed() -> void:
	if screen != Screen.GAME:
		return
	_board_orientation_flipped = not _board_orientation_flipped
	board_view.flipped = _board_orientation_flipped
	board_view.queue_redraw()


func _on_new_game_pressed() -> void:
	if screen != Screen.GAME:
		return
	_start_game(mode, difficulty, human_color)


func _open_pause() -> void:
	if screen != Screen.GAME or _result_layer.visible or _promotion_layer.visible:
		return
	_cancel_ai()
	_pause_layer.visible = true
	_update_side_panel()
	_pause_resume_button.call_deferred("grab_focus")


func _close_pause() -> void:
	_pause_layer.visible = false
	_update_side_panel()
	if _needs_ai_turn():
		_schedule_ai()


func _on_menu_two_players_pressed() -> void:
	_start_game(Mode.TWO_PLAYERS, difficulty, ChessEngine.WHITE)


func _on_menu_white_pressed() -> void:
	_start_game(Mode.VS_CPU, difficulty, ChessEngine.WHITE)


func _on_menu_black_pressed() -> void:
	_start_game(Mode.VS_CPU, difficulty, ChessEngine.BLACK)


func _on_difficulty_button_pressed(index: int) -> void:
	match index:
		0: difficulty = Difficulty.EASY
		1: difficulty = Difficulty.NORMAL
		_: difficulty = Difficulty.HARD
	_refresh_difficulty_buttons()


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		_toggle_fullscreen()
		return

	if screen == Screen.MENU:
		if event.is_action_pressed("back"):
			get_tree().quit()
		return

	if _promotion_layer.visible:
		if event.is_action_pressed("back"):
			_cancel_promotion()
		return

	if _result_layer.visible:
		if event.is_action_pressed("new_game") or event.is_action_pressed("confirm"):
			_on_new_game_pressed()
		elif event.is_action_pressed("back"):
			_show_menu()
		return

	if _pause_layer.visible:
		if event.is_action_pressed("back"):
			_close_pause()
		elif event.is_action_pressed("new_game"):
			_on_new_game_pressed()
		return

	if event.is_action_pressed("back"):
		_open_pause()
	elif event.is_action_pressed("undo"):
		_on_undo_pressed()
	elif event.is_action_pressed("new_game"):
		_on_new_game_pressed()
	elif event.is_action_pressed("flip"):
		_on_flip_pressed()
