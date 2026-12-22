class_name ChessBoardView
extends Control

## Draws the board, highlights and pieces. Emits the clicked board square.

signal square_clicked(square: int)

const LIGHT_SQUARE := Color("f0d9b5")
const DARK_SQUARE := Color("b58863")
const LAST_MOVE_TINT := Color(0.98, 0.82, 0.25, 0.34)
const SELECTED_TINT := Color(0.98, 0.82, 0.25, 0.55)
const CHECK_TINT := Color(0.86, 0.18, 0.16, 0.55)
const LEGAL_DOT := Color(0.08, 0.10, 0.10, 0.30)
const LEGAL_CAPTURE_RING := Color(0.08, 0.10, 0.10, 0.38)
const LIGHT_LABEL := Color(0.40, 0.28, 0.18, 0.85)
const DARK_LABEL := Color(0.97, 0.90, 0.78, 0.90)
const FRAME_COLOR := Color("2b1c10")

var engine: ChessEngine = null
var selected_square: int = -1
var legal_targets: Dictionary = {}
var last_move: ChessMove = null
var check_square: int = -1
var flipped: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_LEFT:
			var square := square_at(mouse_button.position)
			if square >= 0:
				square_clicked.emit(square)
			accept_event()


func square_at(point: Vector2) -> int:
	var cell := minf(size.x, size.y) / 8.0
	if cell <= 0.0:
		return -1
	var display_col := int(point.x / cell)
	var display_row := int(point.y / cell)
	if display_col < 0 or display_col > 7 or display_row < 0 or display_row > 7:
		return -1
	if flipped:
		display_col = 7 - display_col
		display_row = 7 - display_row
	return display_row * 8 + display_col


func _display_coords(square: int) -> Vector2i:
	var board_row := square >> 3
	var board_col := square & 7
	if flipped:
		board_row = 7 - board_row
		board_col = 7 - board_col
	return Vector2i(board_col, board_row)


func _draw() -> void:
	var cell := minf(size.x, size.y) / 8.0
	if cell <= 0.0:
		return
	var board_extent := cell * 8.0

	# Drop shadow and frame.
	draw_rect(Rect2(7.0, 9.0, board_extent, board_extent), Color(0.0, 0.0, 0.0, 0.30))
	draw_rect(Rect2(-3.0, -3.0, board_extent + 6.0, board_extent + 6.0), FRAME_COLOR)

	for display_row in 8:
		for display_col in 8:
			var board_row := 7 - display_row if flipped else display_row
			var board_col := 7 - display_col if flipped else display_col
			var square := board_row * 8 + board_col
			var rect := Rect2(display_col * cell, display_row * cell, cell, cell)
			var is_light := ((board_row + board_col) & 1) == 0
			draw_rect(rect, LIGHT_SQUARE if is_light else DARK_SQUARE)

			if last_move != null and (square == last_move.from or square == last_move.to):
				draw_rect(rect, LAST_MOVE_TINT)
			if square == check_square:
				draw_rect(rect, CHECK_TINT)
			if square == selected_square:
				draw_rect(rect, SELECTED_TINT)

	if engine != null:
		for target_variant in legal_targets.keys():
			var target := int(target_variant)
			var move_data: ChessMove = legal_targets[target_variant]
			var coords := _display_coords(target)
			var center := Vector2((coords.x + 0.5) * cell, (coords.y + 0.5) * cell)
			if move_data != null and move_data.is_capture():
				draw_arc(center, cell * 0.43, 0.0, TAU, 40, LEGAL_CAPTURE_RING, cell * 0.085, true)
			else:
				draw_circle(center, cell * 0.155, LEGAL_DOT)

		for square in 64:
			var piece := engine.board[square]
			if piece == ChessEngine.EMPTY:
				continue
			var coords := _display_coords(square)
			var center := Vector2((coords.x + 0.5) * cell, (coords.y + 0.5) * cell)
			PieceArt.draw_piece(self, center, cell, piece)

	_draw_coordinates(cell)


func _draw_coordinates(cell: float) -> void:
	var font := ThemeDB.fallback_font
	var font_size := 13
	for display_row in 8:
		for display_col in 8:
			var board_row := 7 - display_row if flipped else display_row
			var board_col := 7 - display_col if flipped else display_col
			var is_light := ((board_row + board_col) & 1) == 0
			var label_color := LIGHT_LABEL if is_light else DARK_LABEL
			if display_col == 0:
				var rank_text := str(8 - board_row)
				draw_string(
						font,
						Vector2(display_col * cell + 6.0, display_row * cell + 17.0),
						rank_text,
						HORIZONTAL_ALIGNMENT_LEFT,
						-1.0,
						font_size,
						label_color
				)
			if display_row == 7:
				var file_text := ChessEngine.FILE_CHARS[board_col]
				draw_string(
						font,
						Vector2(display_col * cell + cell - 15.0, display_row * cell + cell - 6.0),
						file_text,
						HORIZONTAL_ALIGNMENT_LEFT,
						-1.0,
						font_size,
						label_color
				)
