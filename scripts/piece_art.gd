class_name PieceArt
extends RefCounted

## Procedural vector chess pieces drawn by BoardView.

const WHITE_FILL := Color("f8f1e2")
const WHITE_SHADE := Color("d6c7ae")
const WHITE_OUTLINE := Color("3e2d1f")
const BLACK_FILL := Color("20252d")
const BLACK_SHADE := Color("343c47")
const BLACK_OUTLINE := Color("090b0f")
const BLACK_DETAIL := Color("8d99a8")
const WHITE_DETAIL := Color("7d6a54")

const PAWN_BODY: Array[Vector2] = [
	Vector2(-0.16, 0.34), Vector2(-0.10, 0.23), Vector2(-0.07, 0.12),
	Vector2(-0.12, 0.07), Vector2(0.12, 0.07), Vector2(0.07, 0.12),
	Vector2(0.10, 0.23), Vector2(0.16, 0.34), Vector2(0.21, 0.39),
	Vector2(0.17, 0.43), Vector2(-0.17, 0.43), Vector2(-0.21, 0.39),
]

const ROOK_SHAPE: Array[Vector2] = [
	Vector2(-0.22, 0.34), Vector2(-0.17, 0.16), Vector2(-0.17, -0.13),
	Vector2(-0.23, -0.13), Vector2(-0.23, -0.33), Vector2(-0.12, -0.33),
	Vector2(-0.12, -0.24), Vector2(-0.04, -0.24), Vector2(-0.04, -0.33),
	Vector2(0.04, -0.33), Vector2(0.04, -0.24), Vector2(0.12, -0.24),
	Vector2(0.12, -0.33), Vector2(0.23, -0.33), Vector2(0.23, -0.13),
	Vector2(0.17, -0.13), Vector2(0.17, 0.16), Vector2(0.22, 0.34),
	Vector2(0.27, 0.39), Vector2(0.23, 0.43), Vector2(-0.23, 0.43),
	Vector2(-0.27, 0.39),
]

const KNIGHT_SHAPE: Array[Vector2] = [
	Vector2(-0.17, 0.34), Vector2(-0.23, 0.24), Vector2(-0.25, 0.10),
	Vector2(-0.20, -0.03), Vector2(-0.25, -0.13), Vector2(-0.14, -0.10),
	Vector2(-0.19, -0.23), Vector2(-0.07, -0.17), Vector2(-0.05, -0.30),
	Vector2(0.06, -0.22), Vector2(0.15, -0.33), Vector2(0.19, -0.18),
	Vector2(0.31, -0.07), Vector2(0.35, 0.04), Vector2(0.26, 0.09),
	Vector2(0.14, 0.05), Vector2(0.08, 0.16), Vector2(0.10, 0.27),
	Vector2(0.22, 0.34), Vector2(0.27, 0.39), Vector2(0.23, 0.43),
	Vector2(-0.23, 0.43), Vector2(-0.27, 0.39),
]

const BISHOP_SHAPE: Array[Vector2] = [
	Vector2(-0.19, 0.34), Vector2(-0.13, 0.22), Vector2(-0.10, 0.08),
	Vector2(-0.17, 0.03), Vector2(-0.13, -0.08), Vector2(-0.09, -0.22),
	Vector2(0.0, -0.34), Vector2(0.09, -0.22), Vector2(0.13, -0.08),
	Vector2(0.17, 0.03), Vector2(0.10, 0.08), Vector2(0.13, 0.22),
	Vector2(0.19, 0.34), Vector2(0.24, 0.39), Vector2(0.20, 0.43),
	Vector2(-0.20, 0.43), Vector2(-0.24, 0.39),
]

const QUEEN_SHAPE: Array[Vector2] = [
	Vector2(-0.24, 0.34), Vector2(-0.17, 0.22), Vector2(-0.12, 0.08),
	Vector2(-0.20, 0.03), Vector2(-0.26, -0.12), Vector2(-0.15, -0.03),
	Vector2(-0.14, -0.25), Vector2(-0.05, -0.10), Vector2(0.0, -0.31),
	Vector2(0.05, -0.10), Vector2(0.14, -0.25), Vector2(0.15, -0.03),
	Vector2(0.26, -0.12), Vector2(0.20, 0.03), Vector2(0.12, 0.08),
	Vector2(0.17, 0.22), Vector2(0.24, 0.34), Vector2(0.28, 0.39),
	Vector2(0.24, 0.43), Vector2(-0.24, 0.43), Vector2(-0.28, 0.39),
]

const KING_SHAPE: Array[Vector2] = [
	Vector2(-0.24, 0.34), Vector2(-0.17, 0.22), Vector2(-0.12, 0.08),
	Vector2(-0.19, 0.03), Vector2(-0.24, -0.10), Vector2(-0.15, -0.06),
	Vector2(-0.10, -0.20), Vector2(-0.045, -0.12), Vector2(-0.045, -0.22),
	Vector2(-0.14, -0.22), Vector2(-0.14, -0.29), Vector2(-0.045, -0.29),
	Vector2(-0.045, -0.40), Vector2(0.045, -0.40), Vector2(0.045, -0.29),
	Vector2(0.14, -0.29), Vector2(0.14, -0.22), Vector2(0.045, -0.22),
	Vector2(0.045, -0.12), Vector2(0.10, -0.20), Vector2(0.15, -0.06),
	Vector2(0.24, -0.10), Vector2(0.19, 0.03), Vector2(0.12, 0.08),
	Vector2(0.17, 0.22), Vector2(0.24, 0.34), Vector2(0.28, 0.39),
	Vector2(0.24, 0.43), Vector2(-0.24, 0.43), Vector2(-0.28, 0.39),
]


static func draw_piece(canvas: CanvasItem, center: Vector2, cell_size: float, piece: int) -> void:
	if piece == ChessEngine.EMPTY:
		return
	var scale := cell_size * 0.9
	var is_white := ChessEngine.piece_color(piece) == ChessEngine.WHITE
	var fill := WHITE_FILL if is_white else BLACK_FILL
	var shade := WHITE_SHADE if is_white else BLACK_SHADE
	var outline := WHITE_OUTLINE if is_white else BLACK_OUTLINE
	var detail := WHITE_DETAIL if is_white else BLACK_DETAIL
	var stroke := maxf(1.4, cell_size * 0.028)

	# Soft ground shadow.
	_draw_ellipse(canvas, center + Vector2(0.02, 0.425) * scale, 0.23 * scale, 0.045 * scale, Color(0.0, 0.0, 0.0, 0.22))

	match ChessEngine.piece_type(piece):
		ChessEngine.PAWN:
			_draw_silhouette(canvas, center, scale, PAWN_BODY, fill, outline, stroke)
			_draw_circle(canvas, center + Vector2(0.0, -0.09) * scale, 0.145 * scale, fill, outline, stroke)
			canvas.draw_line(
					center + Vector2(-0.11, 0.075) * scale,
					center + Vector2(0.11, 0.075) * scale,
					detail, stroke * 0.9, true
			)
		ChessEngine.ROOK:
			_draw_silhouette(canvas, center, scale, ROOK_SHAPE, fill, outline, stroke)
			canvas.draw_line(center + Vector2(-0.16, 0.155) * scale, center + Vector2(0.16, 0.155) * scale, detail, stroke * 0.85, true)
			canvas.draw_line(center + Vector2(-0.16, -0.135) * scale, center + Vector2(0.16, -0.135) * scale, detail, stroke * 0.85, true)
			canvas.draw_line(center + Vector2(-0.15, 0.31) * scale, center + Vector2(0.15, 0.31) * scale, shade, stroke * 0.8, true)
		ChessEngine.KNIGHT:
			_draw_silhouette(canvas, center, scale, KNIGHT_SHAPE, fill, outline, stroke)
			_draw_circle(canvas, center + Vector2(0.105, -0.095) * scale, 0.032 * scale, detail)
			canvas.draw_line(center + Vector2(0.26, 0.02) * scale, center + Vector2(0.31, 0.01) * scale, detail, stroke * 0.8, true)
			canvas.draw_line(center + Vector2(-0.17, -0.04) * scale, center + Vector2(-0.08, 0.10) * scale, shade, stroke * 0.85, true)
			canvas.draw_line(center + Vector2(0.12, -0.05) * scale, center + Vector2(0.15, 0.14) * scale, shade, stroke * 0.8, true)
			canvas.draw_line(center + Vector2(-0.16, 0.33) * scale, center + Vector2(0.16, 0.33) * scale, detail, stroke * 0.8, true)
		ChessEngine.BISHOP:
			_draw_silhouette(canvas, center, scale, BISHOP_SHAPE, fill, outline, stroke)
			_draw_circle(canvas, center + Vector2(0.0, -0.355) * scale, 0.052 * scale, fill, outline, stroke)
			canvas.draw_line(center + Vector2(0.065, -0.155) * scale, center + Vector2(-0.035, -0.005) * scale, outline, stroke * 1.05, true)
			canvas.draw_line(center + Vector2(-0.12, 0.17) * scale, center + Vector2(0.12, 0.17) * scale, detail, stroke * 0.8, true)
		ChessEngine.QUEEN:
			_draw_silhouette(canvas, center, scale, QUEEN_SHAPE, fill, outline, stroke)
			for point in [
				Vector2(-0.26, -0.145), Vector2(-0.14, -0.275), Vector2(0.0, -0.335),
				Vector2(0.14, -0.275), Vector2(0.26, -0.145),
			]:
				_draw_circle(canvas, center + point * scale, 0.052 * scale, fill, outline, stroke * 0.9)
			canvas.draw_line(center + Vector2(-0.14, 0.15) * scale, center + Vector2(0.14, 0.15) * scale, detail, stroke * 0.8, true)
			canvas.draw_line(center + Vector2(-0.17, -0.025) * scale, center + Vector2(0.17, -0.025) * scale, shade, stroke * 0.85, true)
		ChessEngine.KING:
			_draw_silhouette(canvas, center, scale, KING_SHAPE, fill, outline, stroke)
			canvas.draw_line(center + Vector2(-0.14, 0.15) * scale, center + Vector2(0.14, 0.15) * scale, detail, stroke * 0.8, true)
			canvas.draw_line(center + Vector2(-0.17, -0.015) * scale, center + Vector2(0.17, -0.015) * scale, shade, stroke * 0.85, true)
			canvas.draw_line(center + Vector2(0.0, -0.37) * scale, center + Vector2(0.0, -0.23) * scale, detail, stroke * 0.75, true)
			canvas.draw_line(center + Vector2(-0.085, -0.255) * scale, center + Vector2(0.085, -0.255) * scale, detail, stroke * 0.75, true)


static func _draw_silhouette(
		canvas: CanvasItem,
		center: Vector2,
		scale: float,
		shape: Array[Vector2],
		fill: Color,
		outline: Color,
		stroke: float
) -> void:
	var points := PackedVector2Array()
	for point in shape:
		points.append(center + point * scale)
	var triangles := Geometry2D.triangulate_polygon(points)
	if triangles.size() >= 3:
		for index in range(0, triangles.size(), 3):
			canvas.draw_colored_polygon(
					PackedVector2Array([
						points[triangles[index]],
						points[triangles[index + 1]],
						points[triangles[index + 2]],
					]),
					fill
			)
	else:
		canvas.draw_colored_polygon(points, fill)
	var closed := points.duplicate()
	closed.append(points[0])
	canvas.draw_polyline(closed, outline, stroke, true)


static func _draw_circle(
		canvas: CanvasItem,
		position: Vector2,
		radius: float,
		fill: Color,
		outline: Color = Color.TRANSPARENT,
		stroke: float = 0.0
) -> void:
	canvas.draw_circle(position, radius, fill)
	if stroke > 0.0:
		canvas.draw_arc(position, radius, 0.0, TAU, 32, outline, stroke, true)


static func _draw_ellipse(
		canvas: CanvasItem,
		center: Vector2,
		radius_x: float,
		radius_y: float,
		color: Color
) -> void:
	var points := PackedVector2Array()
	for index in 24:
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	canvas.draw_colored_polygon(points, color)
