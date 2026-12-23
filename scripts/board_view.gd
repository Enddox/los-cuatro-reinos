class_name TacticsBoardView
extends Control

## Isometric 2:1 pixel-art diorama map for Los Cuatro Reinos.

signal square_clicked(square: int)

const ORIGIN := Vector2(640.0, 68.0)
const HALF_W := 58.0
const HALF_H := 33.0
const SLAB_THICKNESS := 32.0
const SPRITE_SIZE := 72.0

const BACKDROP := Color("081018")
const BACKDROP_LINE := Color(0.07, 0.12, 0.16, 0.55)
const BACKDROP_GLOW_OUTER := Color("0c1922")
const BACKDROP_GLOW_INNER := Color("0f202b")

const GRASS_LIGHT := Color("64927b")
const GRASS_DARK := Color("426c5d")
const STONE_LIGHT := Color("747f84")
const STONE_DARK := Color("5c696f")
const WATER_LIGHT := Color("3e8ca3")
const WATER_DARK := Color("2c6d84")
const WATER_WAVE := Color("93d9e2")
const WATER_DEEP := Color("1d4d62")
const DIRT_LIGHT := Color("4e6155")
const DIRT_DARK := Color("405248")

const MOSS_DARK := Color("29483d")
const MOSS_LIGHT := Color("86b795")
const PEBBLE := Color("9bb9a6")

const TILE_SEAM := Color(0.06, 0.13, 0.11, 0.50)
const TILE_LIGHT_EDGE := Color(0.66, 0.88, 0.74, 0.50)
const TILE_DARK_EDGE := Color(0.08, 0.17, 0.14, 0.40)

const SLAB_LEFT := Color("43566a")
const SLAB_LEFT_ALT := Color("3b4d60")
const SLAB_RIGHT := Color("2b3a49")
const SLAB_RIGHT_ALT := Color("253341")
const SLAB_SEAM := Color("1a2732")
const SLAB_TRIM := Color("62788c")

const ROCK_OUTLINE := Color("151b20")
const ROCK_MID := Color("6c6458")
const ROCK_LIGHT := Color("978b78")
const ROCK_SHADE := Color("4a443c")
const ROCK_MOSS := Color("4f7c60")
const ROCK_MOSS_LIGHT := Color("76a27b")

const REACHABLE_FILL := Color(0.20, 0.62, 0.85, 0.30)
const REACHABLE_EDGE := Color("7ad7ee")
const ATTACK_FILL := Color(0.92, 0.28, 0.22, 0.38)
const ATTACK_EDGE := Color("ff8068")
const SELECTED_FILL := Color(0.99, 0.82, 0.38, 0.42)
const SELECTED_EDGE := Color("ffe08a")
const HOVER_FILL := Color(0.45, 0.80, 0.90, 0.12)
const HOVER_EDGE := Color("7fd4e6")

const TEAM_COLORS: Array[Color] = [Color("59b4e8"), Color("ee7966")]
const HEALTH_HIGH := Color("7fdc7a")
const HEALTH_MID := Color("f0c05a")
const HEALTH_LOW := Color("e06558")
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.30)
const MOVE_DURATION := 0.22
const HIT_FLASH_DURATION := 0.30
const SHAKE_DECAY := 1.9
const POPUP_DURATION := 0.85
const POPUP_RISE := 36.0

var game: TacticsGame = null
var selected_square: int = -1
var reachable_tiles: Array[int] = []
var attack_targets: Dictionary = {}
var hover_square: int = -1
var flipped: bool = false

var shake_strength: float = 1.0
var reduce_flash: bool = false
var _move_anims: Dictionary = {}
var _hit_square: int = -1
var _hit_timer: float = 0.0
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _popups: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _popup_font: Font = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(_on_mouse_exited)
	_rng.seed = 20261222
	_popup_font = GameStyle.bold_font(0.85)
	set_process(false)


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
	var display_col := floori((u + v) * 0.5)
	var display_row := floori((v - u) * 0.5)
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
	var shake_offset := Vector2.ZERO
	if _trauma > 0.0:
		var amount := _trauma * _trauma * 9.0
		shake_offset = Vector2(sin(_shake_time * 53.0), sin(_shake_time * 71.0)) * amount
		shake_offset = Vector2(roundf(shake_offset.x), roundf(shake_offset.y))
	draw_set_transform(shake_offset, 0.0, Vector2.ONE)
	_draw_board_shadow()
	_draw_slab_sides()
	_draw_tiles()
	_draw_highlights()
	_draw_props_and_units()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_feedback()


func _process(delta: float) -> void:
	var active := false
	var animating := not _move_anims.is_empty()
	if animating:
		for unit_id in _move_anims.keys():
			var anim: Dictionary = _move_anims[unit_id]
			anim["elapsed"] = float(anim["elapsed"]) + delta
			if float(anim["elapsed"]) >= float(anim["duration"]):
				_move_anims.erase(unit_id)
			else:
				active = true
	if _hit_timer > 0.0:
		_hit_timer = maxf(0.0, _hit_timer - delta)
		active = true
	if _trauma > 0.0:
		_shake_time += delta
		_trauma = maxf(0.0, _trauma - delta * SHAKE_DECAY)
		active = true
	for index in range(_popups.size() - 1, -1, -1):
		var popup: Dictionary = _popups[index]
		popup["elapsed"] = float(popup["elapsed"]) + delta
		popup["pos"] = (popup["pos"] as Vector2) + Vector2(0.0, -POPUP_RISE * delta)
		if float(popup["elapsed"]) >= float(popup["duration"]):
			_popups.remove_at(index)
		else:
			active = true
	for index in range(_particles.size() - 1, -1, -1):
		var particle: Dictionary = _particles[index]
		particle["life"] = float(particle["life"]) - delta
		if float(particle["life"]) <= 0.0:
			_particles.remove_at(index)
			continue
		var velocity: Vector2 = particle["vel"]
		velocity.y += 170.0 * delta
		particle["vel"] = velocity
		particle["pos"] = (particle["pos"] as Vector2) + velocity * delta
		active = true
	if active or animating or _trauma > 0.0:
		queue_redraw()
	set_process(active)


func play_move_animation(unit: TacticsUnit, from_row: int, from_col: int, to_row: int, to_col: int) -> void:
	if unit == null:
		return
	var from_center := square_center(from_row * 8 + from_col)
	var to_center := square_center(to_row * 8 + to_col)
	_move_anims[unit.id] = {
		"from": from_center,
		"to": to_center,
		"elapsed": 0.0,
		"duration": MOVE_DURATION,
	}
	set_process(true)


func play_attack_feedback(square: int, damage: int, defeated: bool) -> void:
	_hit_square = square
	_hit_timer = HIT_FLASH_DURATION
	_trauma = (0.78 if defeated else 0.48) * shake_strength
	var center := square_center(square)
	_popups.append({
		"text": "-%d" % damage,
		"pos": center + Vector2(0.0, -34.0),
		"elapsed": 0.0,
		"duration": POPUP_DURATION,
		"color": Color("ff8b70") if defeated else Color("ffd36b"),
	})
	var count := 16 if defeated else 9
	for index in count:
		var angle := _rng.randf_range(-PI, 0.0)
		var speed := _rng.randf_range(45.0, 125.0)
		_particles.append({
			"pos": center + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-22.0, -4.0)),
			"vel": Vector2(cos(angle) * speed, sin(angle) * speed),
			"life": _rng.randf_range(0.32, 0.58),
			"max_life": 0.58,
			"color": Color("ffd36b") if index % 3 == 0 else Color("ff8b70"),
		})
	set_process(true)
	queue_redraw()


func clear_effects() -> void:
	_move_anims.clear()
	_hit_square = -1
	_hit_timer = 0.0
	_trauma = 0.0
	_popups.clear()
	_particles.clear()
	set_process(false)
	queue_redraw()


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
				var face := PackedVector2Array([left_corner, bottom_corner, bottom_corner + thickness, left_corner + thickness])
				draw_colored_polygon(face, SLAB_LEFT if ((display_row + display_col) & 1) == 0 else SLAB_LEFT_ALT)
				draw_polyline(PackedVector2Array([left_corner + Vector2(0.0, 3.0), bottom_corner + Vector2(0.0, 3.0)]), SLAB_TRIM, 2.0, false)
				draw_line(left_corner + thickness * 0.5, bottom_corner + thickness * 0.5, SLAB_SEAM, 1.0)
				draw_polyline(_closed(face), SLAB_SEAM, 2.0, false)
			if display_col == 7:
				var right_corner := center + Vector2(HALF_W, 0.0)
				var bottom_corner := center + Vector2(0.0, HALF_H)
				var face := PackedVector2Array([right_corner, bottom_corner, bottom_corner + thickness, right_corner + thickness])
				draw_colored_polygon(face, SLAB_RIGHT if ((display_row + display_col) & 1) == 1 else SLAB_RIGHT_ALT)
				draw_polyline(PackedVector2Array([right_corner + Vector2(0.0, 3.0), bottom_corner + Vector2(0.0, 3.0)]), Color(0.29, 0.39, 0.47, 0.9), 2.0, false)
				draw_line(right_corner + thickness * 0.5, bottom_corner + thickness * 0.5, SLAB_SEAM, 1.0)
				draw_polyline(_closed(face), SLAB_SEAM, 2.0, false)


func _terrain_at_display(display_row: int, display_col: int) -> int:
	if game == null:
		return TacticsGame.Terrain.GRASS
	return game.terrain_at_square(_square_from_display(display_row, display_col))


func _draw_tiles() -> void:
	for display_row in 8:
		for display_col in 8:
			var square := _square_from_display(display_row, display_col)
			var center := _tile_center(display_row, display_col)
			var terrain := _terrain_at_display(display_row, display_col)
			var board_row := square >> 3
			var board_col := square & 7
			var is_light := ((board_row + board_col) & 1) == 0
			var tile_color: Color
			match terrain:
				TacticsGame.Terrain.STONE:
					tile_color = STONE_LIGHT if is_light else STONE_DARK
				TacticsGame.Terrain.WATER:
					tile_color = WATER_LIGHT if is_light else WATER_DARK
				TacticsGame.Terrain.ROCK:
					tile_color = DIRT_LIGHT if is_light else DIRT_DARK
				_:
					tile_color = GRASS_LIGHT if is_light else GRASS_DARK
			var points := _diamond(center)
			draw_colored_polygon(points, tile_color)
			_draw_tile_detail(center, square, terrain, tile_color, is_light)
			var light_edge := TILE_LIGHT_EDGE if terrain != TacticsGame.Terrain.WATER else Color(0.72, 0.92, 0.96, 0.55)
			var dark_edge := TILE_DARK_EDGE if terrain != TacticsGame.Terrain.WATER else Color(0.07, 0.18, 0.23, 0.55)
			draw_polyline(
					PackedVector2Array([center + Vector2(1.0, -HALF_H + 2.0), center + Vector2(-HALF_W + 2.0, 0.0)]),
					light_edge, 1.0, false
			)
			draw_polyline(
					PackedVector2Array([center + Vector2(0.0, HALF_H - 1.0), center + Vector2(HALF_W - 2.0, 0.0)]),
					dark_edge, 2.0, false
			)
			draw_polyline(_closed(points), TILE_SEAM, 1.0, false)


func _draw_tile_detail(center: Vector2, square: int, terrain: int, tile_color: Color, is_light: bool) -> void:
	var state := (square * 7919 + 104729) & 0x7fffffff
	match terrain:
		TacticsGame.Terrain.WATER:
			for index in 3:
				state = (state * 1103515245 + 12345) & 0x7fffffff
				var fx := float((state >> 8) % 1000) / 1000.0
				state = (state * 1103515245 + 12345) & 0x7fffffff
				var fy := float((state >> 8) % 1000) / 1000.0
				var dx := (fx - 0.5) * HALF_W * 1.0
				var dy := (fy - 0.5) * HALF_H * 0.9
				if absf(dx) / HALF_W + absf(dy) / HALF_H > 0.62:
					continue
				var px := roundf(center.x + dx)
				var py := roundf(center.y + dy)
				draw_rect(Rect2(px, py, 8.0, 2.0), WATER_WAVE, true)
				if index == 0:
					draw_rect(Rect2(px + 10.0, py + 4.0, 5.0, 2.0), WATER_WAVE, true)
					draw_rect(Rect2(px - 2.0, py + 6.0, 6.0, 2.0), WATER_DEEP, true)
			return
		TacticsGame.Terrain.STONE:
			for index in 2:
				state = (state * 1103515245 + 12345) & 0x7fffffff
				var px := roundf(center.x + (float((state >> 8) % 100) / 100.0 - 0.5) * HALF_W * 1.0)
				var py := roundf(center.y + (float((state >> 16) % 100) / 100.0 - 0.5) * HALF_H * 0.9)
				draw_rect(Rect2(px, py, 8.0, 2.0), tile_color.lightened(0.16), true)
				draw_rect(Rect2(px + 8.0, py + 2.0, 2.0, 3.0), tile_color.darkened(0.22), true)
			return
		TacticsGame.Terrain.ROCK:
			for index in 2:
				state = (state * 1103515245 + 12345) & 0x7fffffff
				var px := roundf(center.x + (float((state >> 8) % 100) / 100.0 - 0.5) * HALF_W * 0.9)
				var py := roundf(center.y + (float((state >> 16) % 100) / 100.0 - 0.5) * HALF_H * 0.8)
				draw_rect(Rect2(px, py, 3.0, 2.0), tile_color.lightened(0.14), true)
			return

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
			draw_rect(Rect2(px, py, 2.0, 5.0), MOSS_DARK, true)
			draw_rect(Rect2(px - 4.0, py + 2.0, 2.0, 4.0), MOSS_DARK, true)
			draw_rect(Rect2(px + 4.0, py + 1.0, 2.0, 4.0), MOSS_LIGHT if is_light else MOSS_DARK, true)
		else:
			draw_rect(Rect2(px, py, 3.0, 2.0), darker, true)
			draw_rect(Rect2(px + 3.0, py + 2.0, 2.0, 2.0), lighter, true)


func _draw_highlights() -> void:
	if hover_square >= 0 and hover_square != selected_square:
		var hover_center := square_center(hover_square)
		draw_colored_polygon(_diamond(hover_center), HOVER_FILL)
		draw_polyline(_closed(_diamond(hover_center, HALF_W - 2.0, HALF_H - 1.0)), HOVER_EDGE, 2.0, false)

	for square in reachable_tiles:
		var reach_center := square_center(square)
		draw_colored_polygon(_diamond(reach_center), REACHABLE_FILL)
		draw_polyline(_closed(_diamond(reach_center, HALF_W - 2.0, HALF_H - 1.0)), REACHABLE_EDGE, 2.0, false)

	for square_variant in attack_targets.keys():
		var attack_square := int(square_variant)
		var attack_center := square_center(attack_square)
		draw_colored_polygon(_diamond(attack_center), ATTACK_FILL)
		draw_polyline(_closed(_diamond(attack_center, HALF_W - 2.0, HALF_H - 1.0)), ATTACK_EDGE, 3.0, false)

	if selected_square >= 0:
		var selected_center := square_center(selected_square)
		draw_colored_polygon(_diamond(selected_center), SELECTED_FILL)
		draw_polyline(_closed(_diamond(selected_center, HALF_W - 2.0, HALF_H - 1.0)), SELECTED_EDGE, 3.0, false)

	if _hit_timer > 0.0 and _hit_square >= 0:
		var hit_center := square_center(_hit_square)
		var flash_alpha := clampf(_hit_timer / HIT_FLASH_DURATION, 0.0, 1.0)
		var flash_scale := 0.35 if reduce_flash else 1.0
		draw_colored_polygon(_diamond(hit_center), Color(1.0, 0.86, 0.62, (0.20 + 0.35 * flash_alpha) * flash_scale))
		draw_polyline(_closed(_diamond(hit_center, HALF_W - 2.0, HALF_H - 1.0)), Color(1.0, 0.92, 0.78, (0.35 + 0.65 * flash_alpha) * flash_scale), 3.0, false)


func _draw_props_and_units() -> void:
	if game == null:
		return
	for depth_sum in range(0, 15):
		for display_row in 8:
			var display_col := depth_sum - display_row
			if display_col < 0 or display_col > 7:
				continue
			var square := _square_from_display(display_row, display_col)
			var row := square >> 3
			var col := square & 7
			var center := _tile_center(display_row, display_col)
			if game.terrain_at(row, col) == TacticsGame.Terrain.ROCK:
				_draw_rock(center, square)
			var unit := game.unit_at(row, col)
			if unit != null:
				var ground_center := center
				var hop := Vector2.ZERO
				if _move_anims.has(unit.id):
					var anim: Dictionary = _move_anims[unit.id]
					var progress := clampf(float(anim["elapsed"]) / float(anim["duration"]), 0.0, 1.0)
					var eased := progress * progress * (3.0 - 2.0 * progress)
					ground_center = (anim["from"] as Vector2).lerp(anim["to"] as Vector2, eased)
					hop = Vector2(0.0, -sin(PI * progress) * 10.0)
				_draw_unit(unit, ground_center, hop)


func _draw_rock(center: Vector2, square: int) -> void:
	var x := roundf(center.x)
	var y := roundf(center.y)
	var flip_x := -1.0 if (square & 1) == 1 else 1.0

	# Ground shadow.
	draw_rect(Rect2(x - 23.0, y + 9.0, 46.0, 8.0), Color(0.0, 0.0, 0.0, 0.26), true)
	draw_rect(Rect2(x - 16.0, y + 5.0, 32.0, 14.0), Color(0.0, 0.0, 0.0, 0.22), true)

	var outer := PackedVector2Array([
		Vector2(x - 24.0 * flip_x, y + 14.0), Vector2(x - 22.0 * flip_x, y + 3.0),
		Vector2(x - 17.0 * flip_x, y - 3.0), Vector2(x - 14.0 * flip_x, y - 16.0),
		Vector2(x - 8.0 * flip_x, y - 33.0), Vector2(x - 2.0 * flip_x, y - 41.0),
		Vector2(x + 4.0 * flip_x, y - 31.0), Vector2(x + 9.0 * flip_x, y - 35.0),
		Vector2(x + 14.0 * flip_x, y - 20.0), Vector2(x + 20.0 * flip_x, y - 10.0),
		Vector2(x + 23.0 * flip_x, y + 3.0), Vector2(x + 22.0 * flip_x, y + 14.0),
	])
	draw_colored_polygon(outer, ROCK_OUTLINE)
	var inner := PackedVector2Array([
		Vector2(x - 20.0 * flip_x, y + 12.0), Vector2(x - 18.0 * flip_x, y + 3.0),
		Vector2(x - 13.0 * flip_x, y - 3.0), Vector2(x - 10.0 * flip_x, y - 15.0),
		Vector2(x - 6.0 * flip_x, y - 29.0), Vector2(x - 2.0 * flip_x, y - 35.0),
		Vector2(x + 2.0 * flip_x, y - 27.0), Vector2(x + 8.0 * flip_x, y - 30.0),
		Vector2(x + 12.0 * flip_x, y - 17.0), Vector2(x + 17.0 * flip_x, y - 8.0),
		Vector2(x + 19.0 * flip_x, y + 3.0), Vector2(x + 18.0 * flip_x, y + 12.0),
	])
	draw_colored_polygon(inner, ROCK_MID)
	var left_face := PackedVector2Array([
		Vector2(x - 18.0 * flip_x, y + 3.0), Vector2(x - 13.0 * flip_x, y - 3.0),
		Vector2(x - 10.0 * flip_x, y - 15.0), Vector2(x - 6.0 * flip_x, y - 29.0),
		Vector2(x - 2.0 * flip_x, y - 35.0), Vector2(x - 1.0 * flip_x, y - 17.0),
		Vector2(x - 5.0 * flip_x, y - 2.0), Vector2(x - 9.0 * flip_x, y + 11.0),
		Vector2(x - 13.0 * flip_x, y + 11.0),
	])
	draw_colored_polygon(left_face, ROCK_LIGHT)
	var right_face := PackedVector2Array([
		Vector2(x + 4.0 * flip_x, y - 25.0), Vector2(x + 8.0 * flip_x, y - 30.0),
		Vector2(x + 12.0 * flip_x, y - 17.0), Vector2(x + 17.0 * flip_x, y - 8.0),
		Vector2(x + 19.0 * flip_x, y + 3.0), Vector2(x + 18.0 * flip_x, y + 12.0),
		Vector2(x + 10.0 * flip_x, y + 12.0), Vector2(x + 8.0 * flip_x, y - 5.0),
	])
	draw_colored_polygon(right_face, ROCK_SHADE)
	var moss_cap := PackedVector2Array([
		Vector2(x - 9.0 * flip_x, y - 19.0), Vector2(x - 6.0 * flip_x, y - 29.0),
		Vector2(x - 2.0 * flip_x, y - 34.0), Vector2(x + 1.0 * flip_x, y - 28.0),
		Vector2(x - 3.0 * flip_x, y - 24.0),
	])
	draw_colored_polygon(moss_cap, ROCK_MOSS)
	draw_rect(Rect2(x - 6.0 * flip_x - 2.0, y - 28.0, 4.0, 3.0), ROCK_MOSS_LIGHT, true)
	draw_rect(Rect2(x + 7.0 * flip_x - 1.0, y - 27.0, 3.0, 3.0), ROCK_MOSS, true)


func _draw_unit(unit: TacticsUnit, center: Vector2, hop: Vector2 = Vector2.ZERO) -> void:
	_draw_unit_shadow(center)
	var visual_center := center + hop
	var texture := UnitArt.get_texture(unit.team, unit.unit_class)
	if texture != null:
		var top_left := Vector2(roundf(visual_center.x - SPRITE_SIZE * 0.5), roundf(visual_center.y + 20.0 - SPRITE_SIZE))
		var modulate := Color(1.0, 1.0, 1.0, 1.0) if not unit.done else Color(0.52, 0.58, 0.64, 0.92)
		if _hit_timer > 0.0 and _hit_square == unit.square_index():
			var flash := clampf(_hit_timer / HIT_FLASH_DURATION, 0.0, 1.0)
			flash *= 0.35 if reduce_flash else 1.0
			modulate = modulate.lerp(Color(2.1, 1.55, 1.35, 1.0), flash)
		draw_texture_rect(texture, Rect2(top_left, Vector2(SPRITE_SIZE, SPRITE_SIZE)), false, modulate)
	_draw_health_bar(unit, visual_center)


func _draw_unit_shadow(center: Vector2) -> void:
	var x := roundf(center.x)
	var y := roundf(center.y + 18.0)
	draw_rect(Rect2(x - 22.0, y - 3.0, 44.0, 6.0), SHADOW_COLOR, true)
	draw_rect(Rect2(x - 15.0, y - 6.0, 30.0, 12.0), Color(0.0, 0.0, 0.0, 0.24), true)


func _draw_health_bar(unit: TacticsUnit, center: Vector2) -> void:
	var bx := roundf(center.x - 21.0)
	var by := roundf(center.y - 66.0)
	draw_rect(Rect2(bx, by, 42.0, 8.0), Color(0.03, 0.06, 0.09, 0.96), true)
	draw_rect(Rect2(bx + 1.0, by + 1.0, 40.0, 6.0), Color(0.10, 0.16, 0.21, 1.0), true)
	draw_rect(Rect2(bx + 2.0, by + 2.0, 5.0, 4.0), TEAM_COLORS[unit.team], true)
	var ratio := float(unit.hp) / float(unit.max_hp)
	var fill_color := HEALTH_HIGH
	if ratio <= 0.25:
		fill_color = HEALTH_LOW
	elif ratio <= 0.50:
		fill_color = HEALTH_MID
	var fill_width := maxi(1, int(roundf(29.0 * ratio)))
	draw_rect(Rect2(bx + 9.0, by + 2.0, float(fill_width), 4.0), fill_color, true)
	draw_rect(Rect2(bx + 9.0, by + 2.0, float(fill_width), 1.0), fill_color.lightened(0.28), true)


func _draw_feedback() -> void:
	for popup in _popups:
		var elapsed := float(popup["elapsed"])
		var duration := float(popup["duration"])
		var alpha := clampf(1.0 - (elapsed - duration * 0.45) / (duration * 0.55), 0.0, 1.0)
		var position: Vector2 = popup["pos"]
		var text: String = popup["text"]
		var color: Color = popup["color"]
		var origin := Vector2(roundf(position.x - 60.0), roundf(position.y))
		draw_string(_popup_font, origin + Vector2(2.0, 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 22, Color(0.03, 0.05, 0.08, alpha * 0.9))
		draw_string(_popup_font, origin, text, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 22, Color(color.r, color.g, color.b, alpha))
	for particle in _particles:
		var life := float(particle["life"])
		var max_life := float(particle["max_life"])
		var alpha := clampf(life / max_life, 0.0, 1.0)
		var color: Color = particle["color"]
		var p: Vector2 = particle["pos"]
		var size := 4.0 if alpha > 0.45 else 2.0
		draw_rect(Rect2(roundf(p.x - size * 0.5), roundf(p.y - size * 0.5), size, size), Color(color.r, color.g, color.b, alpha))
