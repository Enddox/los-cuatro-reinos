extends SceneTree

## Headless checks for rules, SAN, draws, AI, perft and UI flow.

const EPSILON := 0.0001
const KIWIPETE_FEN := "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"

var _checks := 0
var _failures := 0


func _init() -> void:
	_run_tests()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FAIL: ", message)


func _run_tests() -> void:
	_test_start_position_and_history()
	_test_castling()
	_test_en_passant()
	_test_promotion()
	_test_checkmate_and_stalemate()
	_test_draw_rules()
	_test_fen_and_perft()
	_test_ai()
	await _test_scene_flow()
	print("TESTS: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_start_position_and_history() -> void:
	var engine := ChessEngine.new()
	_check(engine.to_fen() == ChessEngine.START_FEN, "new engine starts at initial FEN")
	_check(engine.generate_legal_moves().size() == 20, "initial position has 20 legal moves")
	_check(not engine.push_uci("e2e5"), "illegal pawn jump is rejected")
	_check(engine.push_uci("e2e4"), "1. e4 accepted")
	_check(engine.history_san.size() == 1 and engine.history_san[0] == "e4", "1. e4 SAN")
	_check(engine.side_to_move == ChessEngine.BLACK, "black moves after e4")
	_check(engine.push_uci("e7e5"), "1... e5 accepted")
	_check(engine.push_uci("g1f3"), "2. Nf3 accepted")
	_check(engine.history_san[2] == "Nf3", "knight SAN")
	_check(engine.push_uci("b8c6"), "2... Nc6 accepted")
	_check(engine.history_san[3] == "Nc6", "knight b8 to c6 SAN")
	var fen_before := engine.to_fen()
	var undo := engine.undo_move()
	_check(undo != null and ChessEngine.move_to_uci(undo) == "b8c6", "undo returns last move")
	_check(engine.side_to_move == ChessEngine.BLACK, "undo restores side to move")
	_check(engine.history_san.size() == 3, "undo trims SAN history")
	_check(engine.find_legal_move(ChessEngine.parse_square("b8"), ChessEngine.parse_square("c6")) != null, "undone move is legal again")
	_check(engine.push_uci("b8c6") and engine.to_fen() == fen_before, "replaying restores FEN")
	engine.reset()
	_check(engine.to_fen() == ChessEngine.START_FEN and engine.history.is_empty(), "reset restores initial state")


func _test_castling() -> void:
	var castle_fen := "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"
	var engine := ChessEngine.new(castle_fen)
	_check(engine.find_legal_move(60, 62) != null, "white kingside castling generated")
	_check(engine.find_legal_move(60, 58) != null, "white queenside castling generated")
	var san := engine.push_move(engine.find_legal_move(60, 62))
	_check(san == "O-O", "kingside castling SAN is O-O")
	_check(engine.board[62] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.KING), "king lands on g1")
	_check(engine.board[61] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.ROOK), "rook lands on f1")
	_check(engine.board[63] == ChessEngine.EMPTY and engine.board[60] == ChessEngine.EMPTY, "e1 and h1 empty after castling")
	_check(engine.castling == (ChessEngine.CASTLE_BK | ChessEngine.CASTLE_BQ), "white rights cleared after castling")
	_check(engine.to_fen().split(" ")[2] == "kq", "FEN reports black castling rights only")
	engine.undo_move()
	_check(engine.to_fen() == castle_fen, "undo restores castling position")

	engine = ChessEngine.new("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
	var queenside_san := engine.push_move(engine.find_legal_move(60, 58))
	_check(queenside_san == "O-O-O", "queenside castling SAN is O-O-O")
	_check(engine.board[58] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.KING), "king lands on c1")
	_check(engine.board[59] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.ROOK), "rook lands on d1")

	engine = ChessEngine.new("r3k2r/8/8/8/8/8/8/R3K2R b KQkq - 0 1")
	var black_san := engine.push_move(engine.find_legal_move(4, 6))
	_check(black_san == "O-O", "black kingside castling SAN")
	_check(engine.board[6] == ChessEngine.make_piece(ChessEngine.BLACK, ChessEngine.KING), "black king lands on g8")
	_check(engine.board[5] == ChessEngine.make_piece(ChessEngine.BLACK, ChessEngine.ROOK), "black rook lands on f8")
	_check(engine.to_fen().split(" ")[2] == "KQ", "black rights cleared after castling")

	engine = ChessEngine.new("4k3/8/8/8/8/8/5r2/R3K2R w KQ - 0 1")
	_check(engine.find_legal_move(60, 62) == null, "cannot castle through attacked f1")
	_check(engine.find_legal_move(60, 58) != null, "queenside castle still legal when only f1 is attacked")

	engine = ChessEngine.new("4k3/8/8/8/8/8/4r3/R3K2R w KQ - 0 1")
	_check(engine.is_in_check(ChessEngine.WHITE), "king is in check from rook on e2")
	_check(engine.find_legal_move(60, 62) == null and engine.find_legal_move(60, 58) == null, "cannot castle out of check")

	engine = ChessEngine.new("1r2k3/8/8/8/8/8/8/R3K2R w KQ - 0 1")
	_check(engine.find_legal_move(60, 58) != null, "attacked b1 does not prevent queenside castling")

	engine = ChessEngine.new(castle_fen)
	_check(engine.push_uci("h1h2"), "white rook h1 can move")
	_check(engine.to_fen().split(" ")[2] == "Qkq", "moving h1 rook loses white kingside right")
	engine.undo_move()
	_check(engine.push_uci("a1a8"), "white rook captures a8 rook")
	_check(engine.to_fen().split(" ")[2] == "Kk", "capturing a8 rook clears queenside rights for both")
	_check(engine.history_san[0] == "Rxa8+", "rook capture with check SAN")


func _test_en_passant() -> void:
	var engine := ChessEngine.new()
	for uci in ["e2e4", "a7a6", "e4e5", "d7d5"]:
		_check(engine.push_uci(uci), "setup move %s accepted" % uci)
	_check(engine.en_passant == ChessEngine.parse_square("d6"), "en passant target is d6")
	var ep_move := engine.find_legal_move(ChessEngine.parse_square("e5"), ChessEngine.parse_square("d6"))
	_check(ep_move != null, "en passant move generated")
	_check(ep_move != null and (ep_move.flags & ChessMove.FLAG_EN_PASSANT) != 0, "en passant flag set")
	var fen_before := engine.to_fen()
	var san := engine.push_move(ep_move)
	_check(san == "exd6", "en passant SAN is exd6")
	_check(engine.board[ChessEngine.parse_square("d5")] == ChessEngine.EMPTY, "captured pawn removed from d5")
	_check(engine.board[ChessEngine.parse_square("d6")] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.PAWN), "white pawn lands on d6")
	_check(engine.halfmove_clock == 0, "en passant resets halfmove clock")
	engine.undo_move()
	_check(engine.to_fen() == fen_before, "undo restores en passant position")
	engine.undo_move()
	engine.undo_move()
	engine.undo_move()
	engine.undo_move()
	_check(engine.to_fen() == ChessEngine.START_FEN and engine.history.is_empty(), "unwinding all moves returns to start")

	engine = ChessEngine.new()
	for uci in ["e2e4", "a7a6", "e4e5", "d7d5", "a2a3", "h7h6"]:
		engine.push_uci(uci)
	_check(engine.find_legal_move(ChessEngine.parse_square("e5"), ChessEngine.parse_square("d6")) == null, "en passant expires after one move")

	# Capturing en passant would expose the black king along rank 4 to the h4 rook.
	engine = ChessEngine.new("8/8/8/8/k2pP2R/8/8/4K3 b - e3 0 1")
	_check(engine.find_legal_move(ChessEngine.parse_square("d4"), ChessEngine.parse_square("e3")) == null, "pinned en passant capture is illegal")
	_check(engine.find_legal_move(ChessEngine.parse_square("d4"), ChessEngine.parse_square("d3")) != null, "normal pawn push remains legal")


func _test_promotion() -> void:
	var engine := ChessEngine.new("8/P6k/8/8/8/8/8/7K w - - 0 1")
	var promotions: Array[int] = []
	for move in engine.generate_legal_moves():
		if move.from == ChessEngine.parse_square("a7") and move.to == ChessEngine.parse_square("a8"):
			promotions.append(move.promotion)
	_check(promotions.size() == 4, "promotion offers four choices")
	for piece_type in [ChessEngine.QUEEN, ChessEngine.ROOK, ChessEngine.BISHOP, ChessEngine.KNIGHT]:
		_check(promotions.has(piece_type), "promotion includes type %d" % piece_type)

	var fen_before := engine.to_fen()
	_check(engine.push_uci("a7a8n"), "knight underpromotion accepted")
	_check(engine.history_san[0] == "a8=N", "underpromotion SAN is a8=N")
	_check(engine.board[0] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.KNIGHT), "a8 holds promoted knight")
	_check(not engine.push_uci("a7a8q"), "promotion move cannot repeat")
	engine.undo_move()
	_check(engine.to_fen() == fen_before, "undo restores pawn before promotion")
	_check(engine.push_uci("a7a8q"), "queen promotion accepted")
	_check(engine.board[0] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.QUEEN), "a8 holds promoted queen")

	engine = ChessEngine.new("1r5k/P7/8/8/8/8/8/7K w - - 0 1")
	_check(engine.push_uci("a7b8q"), "capture promotion accepted")
	_check(engine.history_san[0] == "axb8=Q+", "capture promotion SAN includes capture and check")
	_check(engine.board[1] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.QUEEN), "captured b8 now holds queen")
	_check(engine.is_in_check(ChessEngine.BLACK), "new queen gives check")
	engine.undo_move()
	_check(engine.board[1] == ChessEngine.make_piece(ChessEngine.BLACK, ChessEngine.ROOK), "undo restores captured rook")
	_check(engine.board[8] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.PAWN), "undo restores pawn")


func _test_checkmate_and_stalemate() -> void:
	var engine := ChessEngine.new()
	for uci in ["f2f3", "e7e5", "g2g4"]:
		engine.push_uci(uci)
	_check(engine.push_uci("d8h4"), "fool's mate final move accepted")
	_check(engine.history_san[3] == "Qh4#", "fool's mate SAN has hash")
	_check(engine.is_in_check(ChessEngine.WHITE), "white is in check after fool's mate")
	var result := engine.get_game_result()
	_check(bool(result["over"]), "fool's mate ends game")
	_check(int(result["result"]) == ChessEngine.BLACK, "black wins fool's mate")
	_check(str(result["reason"]) == "checkmate", "fool's mate reason is checkmate")
	_check(engine.generate_legal_moves().is_empty(), "no legal moves in checkmate")
	engine.undo_move()
	_check(not bool(engine.get_game_result()["over"]), "undo revives game after checkmate")

	engine = ChessEngine.new()
	for uci in ["e2e4", "e7e5", "f1c4", "b8c6", "d1h5", "g8f6", "h5f7"]:
		_check(engine.push_uci(uci), "scholar's mate move %s" % uci)
	_check(engine.history_san[6] == "Qxf7#", "scholar's mate SAN")
	result = engine.get_game_result()
	_check(bool(result["over"]) and int(result["result"]) == ChessEngine.WHITE and str(result["reason"]) == "checkmate", "scholar's mate is checkmate for white")

	engine = ChessEngine.new("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
	_check(not engine.is_in_check(ChessEngine.BLACK), "stalemate side is not in check")
	_check(engine.generate_legal_moves().is_empty(), "stalemate has no legal moves")
	result = engine.get_game_result()
	_check(bool(result["over"]) and int(result["result"]) == -1 and str(result["reason"]) == "stalemate", "stalemate is a draw")

	engine = ChessEngine.new("4k3/8/8/8/8/8/4R3/4K3 b - - 0 1")
	_check(engine.is_in_check(ChessEngine.BLACK), "rook on e2 checks king on e8")
	_check(not bool(engine.get_game_result()["over"]), "check with escapes is not game over")
	_check(engine.generate_legal_moves().size() > 0, "king in check has legal moves")


func _test_draw_rules() -> void:
	var engine := ChessEngine.new("7k/8/8/8/8/8/8/R6K w - - 99 80")
	_check(engine.push_uci("h1g1"), "quiet king move at halfmove 99")
	_check(engine.halfmove_clock == 100, "halfmove clock reaches 100")
	var result := engine.get_game_result()
	_check(bool(result["over"]) and int(result["result"]) == -1 and str(result["reason"]) == "fifty_move", "fifty-move rule draws")
	engine.undo_move()
	_check(not bool(engine.get_game_result()["over"]), "undo removes fifty-move draw")

	engine = ChessEngine.new("7k/8/8/8/8/8/r7/R6K w - - 99 80")
	_check(engine.push_uci("a1a2"), "rook captures on a2")
	_check(engine.halfmove_clock == 0, "capture resets halfmove clock")
	_check(engine.history_san[0] == "Rxa2", "rook capture SAN")
	_check(not bool(engine.get_game_result()["over"]), "capture avoids fifty-move draw")

	engine = ChessEngine.new()
	var repetition_moves := ["g1f3", "g8f6", "f3g1", "f6g8"]
	for _cycle in 2:
		for uci in repetition_moves:
			_check(engine.push_uci(uci), "repetition move %s accepted" % uci)
	_check(str(engine.get_game_result()["reason"]) == "threefold", "threefold repetition draws")
	_check(bool(engine.get_game_result()["over"]), "threefold repetition ends game")
	engine.undo_move()
	_check(not bool(engine.get_game_result()["over"]), "undo removes threefold repetition")
	_check(engine.push_uci("f6g8"), "restore repetition")
	_check(str(engine.get_game_result()["reason"]) == "threefold", "threefold returns after replay")

	var draws := [
		["7k/8/8/8/8/8/8/K7 w - - 0 1", true, "king vs king"],
		["7k/8/8/8/8/8/8/KB6 w - - 0 1", true, "king and bishop vs king"],
		["7k/8/8/8/8/8/8/KN6 w - - 0 1", true, "king and knight vs king"],
		["7k/8/8/8/8/8/4b3/KB6 w - - 0 1", true, "same-colored bishops"],
		["7k/8/8/8/8/8/8/KB1B4 w - - 0 1", true, "two same-colored bishops"],
		["7k/8/8/8/8/8/5b2/KB6 w - - 0 1", false, "opposite-colored bishops not dead"],
		["7k/8/8/8/8/8/8/KBN5 w - - 0 1", false, "bishop and knight can mate"],
		["7k/8/8/8/8/8/8/KNN5 w - - 0 1", false, "two knights not automatic draw"],
		["7k/8/8/8/8/8/8/KR6 w - - 0 1", false, "rook can mate"],
	]
	for entry in draws:
		var test_engine := ChessEngine.new(entry[0])
		var over := bool(test_engine.get_game_result()["over"])
		var reason := str(test_engine.get_game_result()["reason"])
		_check(over == bool(entry[1]), "%s draw status" % str(entry[2]))
		if bool(entry[1]):
			_check(reason == "insufficient_material", "%s reports insufficient material" % str(entry[2]))


func _test_fen_and_perft() -> void:
	var start := ChessEngine.new()
	_check(start.to_fen() == ChessEngine.START_FEN, "start FEN roundtrip")
	_check(start.perft(3) == 8902, "perft start depth 3 = 8902")
	var kiwi := ChessEngine.new(KIWIPETE_FEN)
	_check(kiwi.to_fen() == KIWIPETE_FEN, "Kiwipete FEN roundtrip")
	_check(kiwi.perft(2) == 2039, "perft Kiwipete depth 2 = 2039")
	_check(not start.load_fen("not a fen"), "invalid FEN rejected")
	_check(start.to_fen() == ChessEngine.START_FEN, "invalid FEN leaves engine untouched")
	_check(not start.load_fen("8/8/8/8/8/8/8/8 w - - 0 1"), "FEN without kings rejected")
	_check(ChessEngine.parse_square("e4") == 36 and ChessEngine.square_name(36) == "e4", "square name parsing")


func _test_ai() -> void:
	var engine := ChessEngine.new()
	var ai := ChessAi.new(11)
	var find_one := [
		["6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1", "a1a8", "AI finds back-rank mate in one"],
		["4k3/8/8/8/8/8/7q/4K2R w - - 0 1", "h1h2", "AI captures an undefended queen"],
	]
	for entry in find_one:
		var test_engine := ChessEngine.new(entry[0])
		var fen_before := test_engine.to_fen()
		var move := ai.choose_move(test_engine, 2, 800)
		_check(move != null, "%s returns a move" % str(entry[2]))
		if move != null:
			_check(ChessEngine.move_to_uci(move) == str(entry[1]), str(entry[2]))
		_check(test_engine.to_fen() == fen_before, "%s leaves engine unchanged" % str(entry[2]))
		_check(test_engine.history.is_empty(), "%s leaves history unchanged" % str(entry[2]))

	for depth in [1, 2, 3]:
		var test_engine := ChessEngine.new()
		var move := ai.choose_move(test_engine, depth, 1000)
		_check(move != null, "AI depth %d returns a move" % depth)
		var legal := false
		if move != null:
			for legal_move in test_engine.generate_legal_moves():
				if legal_move.same_as(move):
					legal = true
					break
		_check(legal, "AI depth %d move is legal" % depth)

	var mate_engine := ChessEngine.new("6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
	var mate_move := ai.choose_move(mate_engine, 2, 800)
	_check(mate_move != null and mate_engine.push_move(mate_move) == "Ra8#", "AI mate SAN is Ra8#")
	_check(bool(mate_engine.get_game_result()["over"]) and str(mate_engine.get_game_result()["reason"]) == "checkmate", "AI delivers checkmate")


func _send_action(action_name: String) -> void:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	var release := InputEventAction.new()
	release.action = action_name
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _wait_for_history(main: ChessMain, target: int, timeout: float = 4.0) -> void:
	var waited := 0.0
	while main.engine.history.size() < target and waited < timeout:
		await create_timer(0.05).timeout
		waited += 0.05


func _click_square(main: ChessMain, square_name: String) -> void:
	main._on_board_square_clicked(ChessEngine.parse_square(square_name))


func _click_board_view(main: ChessMain, square_name: String) -> void:
	var square := ChessEngine.parse_square(square_name)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = main.board_view.square_center(square)
	main.board_view._gui_input(event)
	await process_frame


func _test_scene_flow() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_check(scene != null, "main scene loads")
	if scene == null:
		return
	var main: ChessMain = scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	_check(main.screen == ChessMain.Screen.MENU, "scene starts in menu")
	_check(main._menu_layer.visible, "menu overlay visible")
	_check(not main._pause_layer.visible and not main._result_layer.visible and not main._promotion_layer.visible, "other overlays hidden in menu")
	_check(main.board_view.engine != null and main.board_view.engine.to_fen() == ChessEngine.START_FEN, "menu shows starting position behind overlay")
	_check(main._menu_buttons.size() == 3 and main._difficulty_buttons.size() == 3, "menu has three modes and three difficulty buttons")
	_check(main.difficulty == ChessMain.Difficulty.NORMAL and main._difficulty_buttons[1].button_pressed, "normal difficulty selected by default")
	_check(main.board_view.size.x > 0.0, "board view fills the window")
	for sample_square in [0, 7, 27, 36, 56, 63]:
		var center_point: Vector2 = main.board_view.square_center(sample_square)
		_check(main.board_view.square_at(center_point) == sample_square, "isometric picking round-trips square %d" % sample_square)
	main.board_view.flipped = true
	var flipped_center: Vector2 = main.board_view.square_center(0)
	_check(main.board_view.square_at(flipped_center) == 0, "flipped isometric board picks square 0 at its center")
	main.board_view.flipped = false

	main._difficulty_buttons[0].pressed.emit()
	_check(main.difficulty == ChessMain.Difficulty.EASY and main._difficulty_buttons[0].button_pressed and not main._difficulty_buttons[1].button_pressed, "difficulty button selects easy")

	# One player as white against the CPU.
	main._menu_buttons[1].pressed.emit()
	await process_frame
	_check(main.screen == ChessMain.Screen.GAME, "CPU white mode starts game")
	_check(main.mode == ChessMain.Mode.VS_CPU and main.human_color == ChessEngine.WHITE, "human plays white against CPU")
	_check(not main._menu_layer.visible and main.board_view.flipped == false, "game screen visible and unflipped")
	_check(main._mode_label.text.contains("WHITE") and main._mode_label.text.contains("EASY"), "mode label shows color and difficulty")
	_check(main._status_label.text == "White to move", "status prompts white first")

	_click_square(main, "e2")
	_check(main._selected_square == ChessEngine.parse_square("e2"), "clicking own pawn selects it")
	_check(main.board_view.legal_targets.has(ChessEngine.parse_square("e4")) and main.board_view.legal_targets.has(ChessEngine.parse_square("e3")), "selected pawn shows legal targets")
	_click_square(main, "e4")
	_check(main.engine.history_san == ["e4"], "clicking target plays e4")
	_check(main.engine.side_to_move == ChessEngine.BLACK and main._ai_thinking, "CPU scheduled after human move")
	_check(main._status_label.text == "CPU is thinking...", "status shows CPU thinking")
	await _wait_for_history(main, 2, 4.0)
	_check(main.engine.history.size() == 2, "CPU replies with a move")
	_check(main.engine.side_to_move == ChessEngine.WHITE and not main._ai_thinking, "turn returns to human after CPU move")
	_check(main.engine.history_san[1] != "", "CPU move recorded in SAN")
	_check(main._status_label.text == "White to move", "status returns to white")
	_check(not main.game_result.get("over", false), "game continues after CPU reply")

	main._undo_button.pressed.emit()
	_check(main.engine.history.is_empty() and main.engine.to_fen() == ChessEngine.START_FEN, "undo in CPU mode restores the start position")
	_check(main.engine.side_to_move == ChessEngine.WHITE, "undo in CPU mode leaves human to move")
	_check(main._undo_button.disabled, "undo disabled at start")

	var flipped_before := main.board_view.flipped
	main._flip_button.pressed.emit()
	_check(main.board_view.flipped != flipped_before, "flip button toggles board orientation")
	main._flip_button.pressed.emit()
	_check(main.board_view.flipped == flipped_before, "flip toggles back")

	await _send_action("back")
	_check(main._pause_layer.visible and main._status_label.text == "White to move", "Escape opens pause overlay")
	await _send_action("back")
	_check(not main._pause_layer.visible, "Escape resumes game")

	_click_square(main, "d2")
	_click_square(main, "d4")
	_check(main.engine.history.size() == 1 and main._ai_thinking, "human move schedules delayed CPU reply")
	await _send_action("undo")
	_check(main.engine.history.is_empty() and not main._ai_thinking and main.engine.side_to_move == ChessEngine.WHITE, "undo action cancels pending CPU move")

	# Human plays black against the CPU.
	main._show_menu()
	await process_frame
	main._menu_buttons[2].pressed.emit()
	await process_frame
	_check(main.mode == ChessMain.Mode.VS_CPU and main.human_color == ChessEngine.BLACK, "human plays black against CPU")
	_check(main.board_view.flipped, "board flips automatically when playing black")
	_check(main._ai_thinking, "CPU moves first when human plays black")
	await _wait_for_history(main, 1, 4.0)
	_check(main.engine.history.size() == 1 and main.engine.side_to_move == ChessEngine.BLACK and not main._ai_thinking, "CPU opening move completed")
	_check(main._undo_button.disabled, "undo disabled before human has moved as black")

	_click_square(main, "e7")
	_click_square(main, "e5")
	_check(main.engine.history_san[1] == "e5" and main._ai_thinking, "black human move accepted and CPU scheduled")
	_check(not main._undo_button.disabled, "undo enabled after human move as black")
	await _wait_for_history(main, 3, 4.0)
	_check(main.engine.history.size() == 3 and main.engine.side_to_move == ChessEngine.BLACK, "CPU replies to black human move")
	main._undo_button.pressed.emit()
	_check(main.engine.history.size() == 1 and main.engine.side_to_move == ChessEngine.BLACK and main._undo_button.disabled, "undo in black CPU game removes both plies")
	_check(not main._ai_thinking, "undo in black CPU game waits for human")

	# Two-player mode, keyboard shortcuts, promotion, stalemate and checkmate overlays.
	main._show_menu()
	await process_frame
	main._menu_buttons[0].pressed.emit()
	await process_frame
	_check(main.mode == ChessMain.Mode.TWO_PLAYERS and main.screen == ChessMain.Screen.GAME, "2 players mode starts")
	_check(main._mode_label.text.contains("2 PLAYERS"), "mode label names two players")
	_check(not main._ai_thinking, "no CPU turn in two-player mode")

	await _click_board_view(main, "e2")
	_check(main._selected_square == ChessEngine.parse_square("e2"), "isometric board click selects the pawn")
	await _click_board_view(main, "e4")
	_check(main.engine.history_san == ["e4"] and main.engine.side_to_move == ChessEngine.BLACK, "2P white move switches turn")
	_click_square(main, "e7")
	_click_square(main, "e5")
	_check(main.engine.history_san == ["e4", "e5"] and main.engine.side_to_move == ChessEngine.WHITE, "2P black move switches turn back")
	main._undo_button.pressed.emit()
	_check(main.engine.history_san == ["e4"] and main.engine.side_to_move == ChessEngine.BLACK, "2P undo removes one ply")
	main._new_button.pressed.emit()
	await process_frame
	_check(main.engine.history.is_empty() and main.engine.to_fen() == ChessEngine.START_FEN and main.engine.side_to_move == ChessEngine.WHITE, "new game resets two-player match")

	_click_square(main, "a2")
	_click_square(main, "a3")
	await _send_action("new_game")
	_check(main.engine.history.is_empty() and main.engine.to_fen() == ChessEngine.START_FEN, "N action starts a new game")

	# Promotion overlay.
	main.engine = ChessEngine.new("4k3/P6p/8/8/8/8/8/4K3 w - - 0 1")
	main.game_result = main.engine.get_game_result()
	main._clear_selection()
	main._sync_board()
	main._update_side_panel()
	_click_square(main, "a7")
	_click_square(main, "a8")
	_check(main._promotion_layer.visible, "promotion overlay opens")
	_check(main._promotion_buttons.size() == 4, "promotion overlay has four choices")
	main._promotion_buttons[ChessEngine.KNIGHT].pressed.emit()
	_check(not main._promotion_layer.visible, "promotion overlay closes after choice")
	_check(main.engine.history_san == ["a8=N"], "promotion UI plays chosen underpromotion")
	_check(main.engine.board[0] == ChessEngine.make_piece(ChessEngine.WHITE, ChessEngine.KNIGHT), "promotion UI places the knight")

	main._new_button.pressed.emit()
	main.engine = ChessEngine.new("4k3/P6p/8/8/8/8/8/4K3 w - - 0 1")
	main.game_result = main.engine.get_game_result()
	main._clear_selection()
	main._sync_board()
	main._update_side_panel()
	_click_square(main, "a7")
	_click_square(main, "a8")
	_check(main._promotion_layer.visible, "promotion overlay reopens for cancel test")
	await _send_action("back")
	_check(not main._promotion_layer.visible and main.engine.history.is_empty(), "Escape cancels promotion without moving")
	_check(main._selected_square == ChessEngine.parse_square("a7") and main._legal_targets.has(0), "cancel keeps pawn selected with targets")

	# Checkmate overlay.
	main._new_button.pressed.emit()
	main.engine = ChessEngine.new("6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
	main.game_result = main.engine.get_game_result()
	main._clear_selection()
	main._sync_board()
	main._update_side_panel()
	var mate := main.engine.find_legal_move(ChessEngine.parse_square("a1"), ChessEngine.parse_square("a8"))
	main._apply_engine_move(mate)
	_check(main._result_layer.visible, "checkmate opens result overlay")
	_check(main._result_title.text == "CHECKMATE" and main._result_subtitle.text.contains("White wins"), "result overlay shows checkmate and winner")
	_check(main._status_label.text == "Checkmate", "status label shows checkmate")
	_check(main.board_view.check_square == ChessEngine.parse_square("g8"), "mated king square highlighted")
	_check(main.engine.history_san == ["Ra8#"], "checkmate move recorded in SAN and moves list")
	_check(main._moves_grid.get_child_count() == 3, "move list renders one move pair")
	_check(main._undo_button.disabled, "undo disabled while result overlay is open")
	main._result_new_button.pressed.emit()
	await process_frame
	_check(not main._result_layer.visible and main.engine.to_fen() == ChessEngine.START_FEN, "result new game resets board and hides overlay")

	# Stalemate overlay uses the same modal with draw text.
	main.engine = ChessEngine.new("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
	main.game_result = main.engine.get_game_result()
	main._clear_selection()
	main._sync_board()
	main._update_side_panel()
	main._show_result_overlay()
	_check(main._result_title.text == "STALEMATE", "stalemate overlay title")
	_check(main._result_subtitle.text.contains("Draw"), "stalemate overlay subtitle says draw")
	_check(main._status_label.text.contains("Stalemate"), "status label shows stalemate draw")

	# Pause overlay offers resume, new game and main menu.
	main._show_menu()
	await process_frame
	main._menu_buttons[0].pressed.emit()
	await process_frame
	_click_square(main, "e2")
	_click_square(main, "e4")
	await _send_action("back")
	_check(main._pause_layer.visible and main.engine.history_san == ["e4"], "pause overlay keeps the game intact")
	main._pause_resume_button.pressed.emit()
	_check(not main._pause_layer.visible and main.engine.history_san == ["e4"], "resume hides pause overlay and keeps move")

	main.queue_free()
	await process_frame
	await process_frame
