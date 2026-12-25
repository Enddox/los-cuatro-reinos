class_name MenuBackdrop
extends Control

## Static Dark Gothic backdrop for the main menu and the lobby.
## Drawn only when the gameplay board is hidden.

const BASE_SIZE := Vector2(1280.0, 720.0)
const BACKDROP_TOP := Color("08070c")
const BACKDROP_BOTTOM := Color("170d12")
const TRACERY := Color(0.72, 0.58, 0.36, 0.28)
const GLASS_BLUE := Color(0.22, 0.31, 0.50, 0.62)
const GLASS_CRIMSON := Color(0.50, 0.16, 0.18, 0.62)
const GLASS_AMBER := Color(0.52, 0.38, 0.18, 0.58)
const HALO_WARM := Color(0.48, 0.24, 0.14, 0.16)
const HALO_DEEP := Color(0.28, 0.12, 0.14, 0.20)
const EMBER := Color(0.92, 0.55, 0.30, 0.42)
const ASH := Color(0.72, 0.66, 0.60, 0.24)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]),
			PackedColorArray([BACKDROP_TOP, BACKDROP_TOP, BACKDROP_BOTTOM, BACKDROP_BOTTOM])
	)
	var sx := size.x / BASE_SIZE.x
	var sy := size.y / BASE_SIZE.y
	# Warm candle halo behind the left and right lancet windows.
	draw_circle(Vector2(150.0 * sx, 380.0 * sy), 190.0 * minf(sx, sy), HALO_DEEP)
	draw_circle(Vector2(1130.0 * sx, 380.0 * sy), 190.0 * minf(sx, sy), HALO_DEEP)
	draw_circle(Vector2(150.0 * sx, 250.0 * sy), 120.0 * minf(sx, sy), HALO_WARM)
	draw_circle(Vector2(1130.0 * sx, 250.0 * sy), 120.0 * minf(sx, sy), HALO_WARM)
	_draw_lancet(Rect2(86.0 * sx, 128.0 * sy, 112.0 * sx, 236.0 * sy), GLASS_BLUE, sx, sy)
	_draw_lancet(Rect2(86.0 * sx, 422.0 * sy, 112.0 * sx, 230.0 * sy), GLASS_CRIMSON, sx, sy)
	_draw_lancet(Rect2(1082.0 * sx, 128.0 * sy, 112.0 * sx, 236.0 * sy), GLASS_CRIMSON, sx, sy)
	_draw_lancet(Rect2(1082.0 * sx, 422.0 * sy, 112.0 * sx, 230.0 * sy), GLASS_AMBER, sx, sy)
	# Faint floor shadow line and floating embers/ash instead of any gameplay board.
	draw_rect(Rect2(0.0, 690.0 * sy, size.x, 30.0 * sy), Color(0.02, 0.015, 0.025, 0.55), true)
	for index in 72:
		var hash_value := (index * 7919 + 104729) & 0x7fffffff
		var px := float(40 + (hash_value % maxi(1, int(size.x) - 80)))
		var py := float(30 + ((hash_value >> 11) % maxi(1, int(size.y) - 60)))
		var is_ember := index % 4 == 0
		var color := EMBER if is_ember else ASH
		var side := 3.0 if is_ember and index % 8 == 0 else 2.0
		draw_rect(Rect2(roundf(px), roundf(py), side, side), color)


func _draw_lancet(rect: Rect2, glass: Color, sx: float, sy: float) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var outline := PackedVector2Array([
		Vector2(x, y + h), Vector2(x, y + h * 0.40),
		Vector2(x + w * 0.10, y + h * 0.24), Vector2(x + w * 0.30, y + h * 0.09),
		Vector2(x + w * 0.50, y), Vector2(x + w * 0.70, y + h * 0.09),
		Vector2(x + w * 0.90, y + h * 0.24), Vector2(x + w, y + h * 0.40),
		Vector2(x + w, y + h),
	])
	draw_colored_polygon(outline, glass)
	draw_polyline(_closed(outline), TRACERY, 2.0, false)
	draw_line(Vector2(x + w * 0.5, y + h * 0.1), Vector2(x + w * 0.5, y + h), TRACERY, 2.0, false)
	draw_line(Vector2(x + 2.0, y + h * 0.58), Vector2(x + w - 2.0, y + h * 0.58), TRACERY, 1.0, false)
	draw_line(Vector2(x + 2.0, y + h * 0.80), Vector2(x + w - 2.0, y + h * 0.80), TRACERY, 1.0, false)
	draw_arc(Vector2(x + w * 0.5, y + h * 0.36), w * 0.2, 0.0, TAU, 14, TRACERY, 2.0, false)
	var sill := 4.0 * minf(sx, sy)
	draw_line(Vector2(x - sill, y + h + 2.0 * sy), Vector2(x + w + sill, y + h + 2.0 * sy), TRACERY, 3.0, false)


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var closed := points.duplicate()
	closed.append(points[0])
	return closed
