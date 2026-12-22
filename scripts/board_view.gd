class_name ChessBoardView
extends Control

## Isometric 2:1 pixel-art diorama board with extruded slab sides,
## original pixel-art chess pieces, highlights and click picking.

signal square_clicked(square: int)

const ORIGIN := Vector2(640.0, 68.0)
const HALF_W := 58.0
const HALF_H := 33.0
const SLAB_THICKNESS := 32.0
const SPRITE_SCALE := 3.0
const SPRITE_SIZE := 72.0

const BACKDROP := Color("081018")
const BACKDROP_LINE := Color(0.07, 0.12, 0.16, 0.55)
const BACKDROP_GLOW_OUTER := Color("0c1922")
const BACKDROP_GLOW_INNER := Color("0f202b")
const LIGHT_TILE := Color("64927b")
const DARK_TILE := Color("426c5d")
const TILE_SEAM := Color(0.06, 0.13, 0.11, 0.55)
const TILE_LIGHT_EDGE := Color(0.64, 0.86, 0.72, 0.55)
const TILE_DARK_EDGE := Color(0.08, 0.17, 0.14, 0.42)
const MOSS_DARK := Color("29483d")
const MOSS_LIGHT := Color("86b795")
const PEBBLE := Color("9bb9a6")
const SLAB_LEFT := Color("43566a")
const SLAB_LEFT_ALT := Color("3b4d60")
const SLAB_RIGHT := Color("2b3a49")
const SLAB_RIGHT_ALT := Color("253341")
const SLAB_SEAM := Color("1a2732")
const SLAB_TRIM := Color("62788c")
const LEGAL_DOT := Color("d4f4e6")
const LEGAL_DOT_EDGE := Color("15302b")
const LEGAL_CAPTURE := Color("ff8a6b")
const LEGAL_CAPTURE_GLOW := Color(1.0, 0.54, 0.42, 0.28)
const HIGHLIGHT_LAST := Color(0.96, 0.76, 0.32, 0.28)
const OUTLINE_LAST := Color("e8b955")
const HIGHLIGHT_SELECTED := Color(0.99, 0.82, 0.38, 0.42)
const OUTLINE_SELECTED := Color("ffe08a")
const HIGHLIGHT_CHECK := Color(0.90, 0.22, 0.18, 0.48)
const OUTLINE_CHECK := Color("ff6b5c")
const HIGHLIGHT_HOVER := Color(0.45, 0.80, 0.90, 0.16)
const OUTLINE_HOVER := Color("7fd4e6")
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.30)

var engine: ChessEngine = null
var selected_square: int = -1
var legal_targets: Dictionary = {}
var last_move: ChessMove = null
var check_square: int = -1
var flipped: bool = false
var hover_square: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(_on_mouse_exited)


func _on_mouse_exited() -> void:
	if hover_square != -1:
		hover_square = -1
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var hovered := square_at(motion.position)
		if hovered != hover_square:
			hover_square = hovered
			queue_redraw()
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_LEFT:
			var square := square_at(mouse_button.position)
			if square >= 0:
				square_clicked.emit(square)
			accept_event()


func _display_row_col(square: int) -> Vector2i:
	var board_row := square >> 3
	var board_col := square & 7
	if flipped:
		board_row = 7 - board_row
		board_col = 7 - board_col
	return Vector2i(board_row, board_col)


func _square_from_display(display_row: int, display_col: int) -> int:
	var board_row := 7 - display_row if flipped else display_row
	var board_col := 7 - display_col if flipped else display_col
	return board_row * 8 + board_col


func _tile_center(display_row: int, display_col: int) -> Vector2:
	return ORIGIN + Vector2(
			(float(display_col) - float(display_row)) * HALF_W,
			float(display_row + display_col + 1) * HALF_H
	)


func square_center(square: int) -> Vector2:
	var coords := _display_row_col(square)
	return _tile_center(coords.x, coords.y)


func square_at(point: Vector2) -> int:
	var u := (point.x - ORIGIN.x) / HALF_W
	var v := (point.y - ORIGIN.y) / HALF_H
	var display_col := int(floor((u + v - 1.0) * 0.5))
	var display_row := int(floor((v - 1.0 - u) * 0.5))
	if display_row < 0 or display_row > 7 or display_col < 0 or display_col > 7:
		return -1
	return _square_from_display(display_row, display_col)


func _diamond(center: Vector2, half_width: float = HALF_W, half_height: float = HALF_H) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -half_height),
		center + Vector2(half_width, 0.0),
		center + Vector2(0.0, half_height),
		center + Vector2(-half_width, 0.0),
	])


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var closed := points.duplicate()
	closed.append(points[0])
	return closed


func _board_outline(offset: Vector2 = Vector2.ZERO, extra: float = 0.0) -> PackedVector2Array:
	var top := ORIGIN + offset + Vector2(0.0, -extra)
	var right := ORIGIN + offset + Vector2(8.0 * HALF_W + extra, 8.0 * HALF_H)
	var bottom := ORIGIN + offset + Vector2(0.0, 16.0 * HALF_H + extra)
	var left := ORIGIN + offset + Vector2(-8.0 * HALF_W - extra, 8.0 * HALF_H)
	return PackedVector2Array([top, right, bottom, left])


func _draw() -> void:
	_draw_backdrop()
	_draw_board_shadow()
	_draw_slab_sides()
	_draw_tiles()
	_draw_highlights()
	_draw_pieces()


func _draw_backdrop() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	var grid_x := 0.0
	while grid_x <= size.x:
		draw_line(Vector2(grid_x, 0.0), Vector2(grid_x, size.y), BACKDROP_LINE, 1.0, false)
		grid_x += 48.0
	var grid_y := 0.0
	while grid_y <= size.y:
		draw_line(Vector2(0.0, grid_y), Vector2(size.x, grid_y), BACKDROP_LINE, 1.0, false)
		grid_y += 48.0

	draw_colored_polygon(_board_outline(Vector2(0.0, 14.0), 74.0), BACKDROP_GLOW_OUTER)
	draw_colored_polygon(_board_outline(Vector2(0.0, 10.0), 34.0), BACKDROP_GLOW_INNER)

	# Sparse pixel dust outside the diorama.
	for index in 34:
		var hash_value := (index * 7919 + 104729) & 0x7fffffff
		var px := float(48 + (hash_value % (int(size.x) - 96)))
		var py := float(36 + ((hash_value >> 11) % (int(size.y) - 72)))
		var color := Color(0.18, 0.31, 0.38, 0.35) if index % 3 == 0 else Color(0.10, 0.19, 0.25, 0.45)
		draw_rect(Rect2(roundf(px), roundf(py), 2.0, 2.0), color)


func _draw_board_shadow() -> void:
	draw_colored_polygon(_board_outline(Vector2(22.0, 34.0), 20.0), Color(0.0, 0.0, 0.0, 0.16))
	draw_colored_polygon(_board_outline(Vector2(12.0, 22.0), 6.0), Color(0.0, 0.0, 0.0, 0.30))


func _draw_slab_sides() -> void:
	var thickness := Vector2(0.0, SLAB_THICKNESS)
	for display_row in 8:
		for display_col in 8:
			var center := _tile_center(display_row, display_col)
			if display_row == 7:
				var left_corner := center + Vector2(-HALF_W, 0.0)
				var bottom_corner := center + Vector2(0.0, HALF_H)
				var face := PackedVector2Array([
					left_corner,
					bottom_corner,
					bottom_corner + thickness,
					left_corner + thickness,
				])
				var base_color := SLAB_LEFT if ((display_row + display_col) & 1) == 0 else SLAB_LEFT_ALT
				draw_colored_polygon(face, base_color)
				draw_polyline(
						PackedVector2Array([left_corner + Vector2(0.0, 3.0), bottom_corner + Vector2(0.0, 3.0)]),
						SLAB_TRIM, 2.0, false
				)
				draw_line(left_corner + thickness * 0.5, bottom_corner + thickness * 0.5, SLAB_SEAM, 1.0)
				draw_polyline(_closed(face), SLAB_SEAM, 2.0, false)
			if display_col == 7:
				var right_corner := center + Vector2(HALF_W, 0.0)
				var bottom_corner := center + Vector2(0.0, HALF_H)
				var face := PackedVector2Array([
					right_corner,
					bottom_corner,
					bottom_corner + thickness,
					right_corner + thickness,
				])
				var base_color := SLAB_RIGHT if ((display_row + display_col) & 1) == 1 else SLAB_RIGHT_ALT
				draw_colored_polygon(face, base_color)
				draw_polyline(
						PackedVector2Array([right_corner + Vector2(0.0, 3.0), bottom_corner + Vector2(0.0, 3.0)]),
						Color(0.29, 0.39, 0.47, 0.9), 2.0, false
				)
				draw_line(right_corner + thickness * 0.5, bottom_corner + thickness * 0.5, SLAB_SEAM, 1.0)
				draw_polyline(_closed(face), SLAB_SEAM, 2.0, false)


func _draw_tiles() -> void:
	for display_row in 8:
		for display_col in 8:
			var square := _square_from_display(display_row, display_col)
			var center := _tile_center(display_row, display_col)
			var is_light := (((square >> 3) + (square & 7)) & 1) == 0
			var tile_color := LIGHT_TILE if is_light else DARK_TILE
			var points := _diamond(center)
			draw_colored_polygon(points, tile_color)
			_draw_tile_detail(center, square, tile_color, is_light)
			draw_polyline(
					PackedVector2Array([
						center + Vector2(1.0, -HALF_H + 2.0),
						center + Vector2(-HALF_W + 2.0, 0.0),
					]),
					TILE_LIGHT_EDGE, 1.0, false
			)
			draw_polyline(
					PackedVector2Array([
						center + Vector2(0.0, HALF_H - 1.0),
						center + Vector2(HALF_W - 2.0, 0.0),
					]),
					TILE_DARK_EDGE, 2.0, false
			)
			draw_polyline(_closed(points), TILE_SEAM, 1.0, false)


func _draw_tile_detail(center: Vector2, square: int, tile_color: Color, is_light: bool) -> void:
	var state := (square * 7919 + 104729) & 0x7fffffff
	var count := 2 + state % 3
	var lighter := tile_color.lightened(0.16)
	var darker := tile_color.darkened(0.20)
	for index in count:
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var fx := float((state >> 8) % 1000) / 1000.0
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var fy := float((state >> 8) % 1000) / 1000.0
		var dx := (fx - 0.5) * HALF_W * 1.15
		var dy := (fy - 0.5) * HALF_H * 1.15
		if absf(dx) / HALF_W + absf(dy) / HALF_H > 0.68:
			continue
		var px := roundf(center.x + dx)
		var py := roundf(center.y + dy)
		var kind := (state + index * 3 + square) % 6
		if kind <= 1:
			draw_rect(Rect2(px, py, 2.0, 2.0), PEBBLE if is_light else MOSS_LIGHT, true)
		elif kind <= 3:
			# Small grass tuft.
			draw_rect(Rect2(px, py, 2.0, 5.0), MOSS_DARK, true)
			draw_rect(Rect2(px - 4.0, py + 2.0, 2.0, 4.0), MOSS_DARK, true)
			draw_rect(Rect2(px + 4.0, py + 1.0, 2.0, 4.0), MOSS_LIGHT if is_light else MOSS_DARK, true)
		else:
			draw_rect(Rect2(px, py, 3.0, 2.0), darker, true)
			draw_rect(Rect2(px + 3.0, py + 2.0, 2.0, 2.0), lighter, true)


func _draw_highlights() -> void:
	if engine == null:
		return

	if last_move != null:
		for square in [last_move.from, last_move.to]:
			var center := square_center(square)
			draw_colored_polygon(_diamond(center), HIGHLIGHT_LAST)
			draw_polyline(_closed(_diamond(center, HALF_W - 2.0, HALF_H - 1.0)), OUTLINE_LAST, 2.0, false)

	if hover_square >= 0 and hover_square != selected_square:
		var center := square_center(hover_square)
		draw_colored_polygon(_diamond(center), HIGHLIGHT_HOVER)
		draw_polyline(_closed(_diamond(center, HALF_W - 2.0, HALF_H - 1.0)), OUTLINE_HOVER, 2.0, false)

	if check_square >= 0:
		var center := square_center(check_square)
		draw_colored_polygon(_diamond(center), HIGHLIGHT_CHECK)
		draw_polyline(_closed(_diamond(center, HALF_W - 2.0, HALF_H - 1.0)), OUTLINE_CHECK, 3.0, false)

	if selected_square >= 0:
		var center := square_center(selected_square)
		draw_colored_polygon(_diamond(center), HIGHLIGHT_SELECTED)
		draw_polyline(_closed(_diamond(center, HALF_W - 2.0, HALF_H - 1.0)), OUTLINE_SELECTED, 3.0, false)

	for target_variant in legal_targets.keys():
		var target := int(target_variant)
		var move_data: ChessMove = legal_targets[target_variant]
		var center := square_center(target)
		if move_data != null and move_data.is_capture():
			draw_colored_polygon(_diamond(center, HALF_W - 6.0, HALF_H - 3.0), LEGAL_CAPTURE_GLOW)
			draw_polyline(_closed(_diamond(center, HALF_W - 8.0, HALF_H - 4.0)), LEGAL_CAPTURE, 3.0, false)
		else:
			draw_colored_polygon(_diamond(center, 13.0, 7.0), LEGAL_DOT_EDGE)
			draw_colored_polygon(_diamond(center, 10.0, 5.0), LEGAL_DOT)
			draw_rect(Rect2(roundf(center.x - 2.0), roundf(center.y - 2.0), 4.0, 2.0), Color(1.0, 1.0, 1.0, 0.75), true)


func _draw_pieces() -> void:
	if engine == null:
		return
	for depth_sum in range(0, 15):
		for display_row in 8:
			var display_col := depth_sum - display_row
			if display_col < 0 or display_col > 7:
				continue
			var square := _square_from_display(display_row, display_col)
			var piece := engine.board[square]
			if piece == ChessEngine.EMPTY:
				continue
			var center := _tile_center(display_row, display_col)
			_draw_piece_shadow(center)
			var texture := PieceArt.get_texture(piece)
			if texture == null:
				continue
			var top_left := Vector2(
					roundf(center.x - SPRITE_SIZE * 0.5),
					roundf(center.y + 20.0 - SPRITE_SIZE)
			)
			draw_texture_rect(texture, Rect2(top_left, Vector2(SPRITE_SIZE, SPRITE_SIZE)), false)


func _draw_piece_shadow(center: Vector2) -> void:
	var x := roundf(center.x)
	var y := roundf(center.y + 18.0)
	draw_rect(Rect2(x - 22.0, y - 3.0, 44.0, 6.0), SHADOW_COLOR, true)
	draw_rect(Rect2(x - 15.0, y - 6.0, 30.0, 12.0), Color(0.0, 0.0, 0.0, 0.24), true)
