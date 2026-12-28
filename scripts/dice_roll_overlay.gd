class_name DiceRollOverlay
extends Control

## Full-screen gothic d20 presentation for Destreza order rolls.
## Headless tests and "reducir destellos" skip the moving animation.

signal finished

const GOLD := Color("e7c268")
const GOLD_DIM := Color(0.72, 0.55, 0.30, 0.55)
const BONE := Color("e8d9be")
const BLOOD := Color("963c2e")
const CRIMSON := Color("d85a48")
const DEEP := Color(0.02, 0.012, 0.018, 0.9)
const STONE := Color("17131b")
const STONE_LIGHT := Color("2b2534")
const TEAM_COLORS: Array[Color] = [GameStyle.TEAM_BLUE, GameStyle.TEAM_RED]

var _active: bool = false
var _elapsed: float = 0.0
var _duration: float = 3.0
var _static_mode: bool = false
var _rolls: Array[Dictionary] = []
var _order_ids: Array[int] = []
var _unit_info: Dictionary = {}
var _title: String = "TIRADA DE DESTREZA"
var _finished_frame: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_process(false)
	z_index = 90


func present(roll_log: Array, order: Array, units: Array, options: Dictionary = {}) -> void:
	_rolls.clear()
	for entry in roll_log:
		if entry is Dictionary:
			_rolls.append((entry as Dictionary).duplicate(true))
	_order_ids.clear()
	for id_variant in order:
		_order_ids.append(int(id_variant))
	_unit_info.clear()
	for unit_variant in units:
		var unit := unit_variant as TacticsUnit
		if unit != null:
			_unit_info[unit.id] = {
				"label": unit.label if unit.label != "" else "%s %s" % [
					TacticsGame.class_name_for(unit.unit_class), TacticsGame.team_name(unit.team)
				],
				"team": unit.team,
				"dexterity": unit.dexterity,
			}
	_static_mode = bool(options.get("reduce_motion", false))
	_title = String(options.get("title", "TIRADA DE DESTREZA"))
	var auto_complete := bool(options.get("auto_complete", false))
	if auto_complete or (_rolls.is_empty() and _order_ids.is_empty()):
		_finished_frame = Engine.get_process_frames()
		visible = false
		_active = false
		set_process(false)
		emit_signal("finished")
		return
	visible = true
	_active = true
	_elapsed = 0.0
	var steps := float(_rolls.size()) + float(_order_ids.size()) * 0.35
	_duration = 1.4 if _static_mode else clampf(1.2 + steps * 0.42, 2.0, 5.2)
	if get_parent() != null:
		get_parent().move_child(self, get_parent().get_child_count() - 1)
		if get_parent() is Control:
			var parent_control := get_parent() as Control
			position = Vector2.ZERO
			size = parent_control.size
		elif get_viewport() != null:
			size = get_viewport().get_visible_rect().size
	grab_focus()
	set_process(true)
	queue_redraw()


func skip() -> void:
	_finish()


func _finish() -> void:
	if not _active:
		return
	_active = false
	visible = false
	set_process(false)
	_finished_frame = Engine.get_process_frames()
	emit_signal("finished")


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _elapsed >= _duration:
		_finish()
		return
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _active or _elapsed < 0.35:
		return
	var skip_pressed := false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		skip_pressed = mouse_event.pressed
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		skip_pressed = key_event.pressed and not key_event.echo and (
			key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER
			or key_event.keycode == KEY_KP_ENTER or key_event.keycode == KEY_ESCAPE
		)
	if skip_pressed:
		get_viewport().set_input_as_handled()
		_finish()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), DEEP, true)
	_draw_table()
	var progress := clampf(_elapsed / maxf(0.01, _duration), 0.0, 1.0)
	var current_index := 0
	if not _rolls.is_empty():
		current_index = clampi(int(progress * 1.35 * float(_rolls.size())), 0, _rolls.size() - 1)
	var current_entry: Dictionary = _rolls[current_index] if not _rolls.is_empty() else {}
	var settled := _static_mode or progress >= float(current_index + 1) / maxf(1.0, float(_rolls.size())) * 0.74
	var die_value := 20 if _static_mode else 1 + int(_elapsed * 17.0 + float(current_index) * 7.0) % 20
	if settled and not current_entry.is_empty():
		die_value = int(current_entry.get("die", die_value))
	_draw_die(die_value, progress, current_entry)
	_draw_header(progress)
	_draw_current_roll(current_entry, die_value, settled, progress)
	_draw_order(progress)


func _draw_table() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.52)
	draw_circle(center + Vector2(0.0, 44.0), 230.0, Color(0.36, 0.20, 0.11, 0.25))
	var table_rect := Rect2(center.x - 300.0, center.y - 225.0, 600.0, 465.0)
	draw_rect(table_rect, Color(0.075, 0.055, 0.085, 0.96), true)
	# Subtle inner stone lip and corner studs.
	draw_rect(Rect2(table_rect.position + Vector2(8.0, 8.0), table_rect.size - Vector2(16.0, 16.0)), Color(0.16, 0.12, 0.17, 0.55), false, 1.0)
	draw_rect(table_rect, GOLD_DIM, false, 3.0)
	draw_line(Vector2(table_rect.position.x + 14.0, table_rect.position.y + 14.0), Vector2(table_rect.end.x - 14.0, table_rect.position.y + 14.0), GOLD_DIM, 1.0)
	for corner in [table_rect.position, Vector2(table_rect.end.x, table_rect.position.y), Vector2(table_rect.position.x, table_rect.end.y), table_rect.end]:
		draw_circle(corner, 4.0, GOLD_DIM)
	for index in 26:
		var hash_value := (index * 7919 + 104729) & 0x7fffffff
		var px := float(20 + (hash_value % maxi(1, int(size.x) - 40)))
		var py := float(20 + ((hash_value >> 11) % maxi(1, int(size.y) - 40)))
		var ember := index % 5 == 0
		draw_rect(Rect2(px, py, 3.0 if ember else 2.0, 3.0 if ember else 2.0), Color(0.92, 0.55, 0.30, 0.35) if ember else Color(0.72, 0.66, 0.60, 0.18))


func _draw_die(die_value: int, progress: float, entry: Dictionary) -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.50)
	if _static_mode:
		center = Vector2(size.x * 0.5, size.y * 0.40)
	else:
		var settle := clampf(progress * 1.15, 0.0, 1.0)
		var bounce := absf(sin(_elapsed * 11.0)) * 36.0 * (1.0 - settle)
		center.y -= bounce
		center.x += sin(_elapsed * 5.3) * 22.0 * (1.0 - settle)
	var radius := 108.0
	var rotation := 0.0 if _static_mode else _elapsed * (6.5 * (1.0 - clampf(progress, 0.0, 0.9)) + 0.8)
	var natural_20 := int(entry.get("die", 0)) == DiceRoll.SIDES and _static_mode or (int(entry.get("die", 0)) == DiceRoll.SIDES and progress > 0.65)
	var natural_1 := int(entry.get("die", 0)) == 1 and (progress > 0.65 or _static_mode)
	if natural_20:
		draw_circle(center, radius * 1.45, Color(0.95, 0.72, 0.28, 0.22))
	if natural_1:
		draw_circle(center, radius * 1.35, Color(0.75, 0.18, 0.16, 0.25))
	# Stylized d20 gem: hexagonal profile, inner triangle and facet lines.
	var points := PackedVector2Array()
	for index in 6:
		var angle := rotation + TAU * float(index) / 6.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	var fill := Color("1d1825")
	if natural_20:
		fill = Color("6d4b1e")
	elif natural_1:
		fill = Color("4a1114")
	draw_colored_polygon(points, fill)
	# Shaded triangular facets.
	for index in 3:
		var a := points[index * 2]
		var b := points[index * 2 + 1]
		var c := points[(index * 2 + 2) % 6]
		draw_colored_polygon(PackedVector2Array([a, b, center]), Color(0.28, 0.22, 0.30, 0.55))
		draw_colored_polygon(PackedVector2Array([b, c, center]), Color(0.12, 0.09, 0.14, 0.5))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, GOLD if not natural_1 else CRIMSON, 4.0, true)
	var inner := PackedVector2Array()
	for index in 3:
		var angle := -rotation * 0.6 + TAU * float(index) / 3.0 + PI / 6.0
		inner.append(center + Vector2(cos(angle), sin(angle)) * radius * 0.58)
	var inner_closed := inner.duplicate()
	inner_closed.append(inner[0])
	draw_polyline(inner_closed, GOLD_DIM, 2.0, true)
	for index in 6:
		draw_line(center, points[index], GOLD_DIM, 1.0, true)
	draw_circle(center, radius * 0.42, Color(0.03, 0.02, 0.035, 0.72))
	draw_arc(center, radius * 0.42, 0.0, TAU, 24, GOLD_DIM, 2.0, true)
	var number_color := BONE
	if natural_20:
		number_color = GOLD
	elif natural_1:
		number_color = CRIMSON
	_draw_centered(str(die_value), center + Vector2(0.0, 34.0), 92, number_color)


func _draw_header(_progress: float) -> void:
	_draw_centered(_title, Vector2(size.x * 0.5, 72.0), 44, GOLD)
	_draw_centered("d20 + DESTREZA · tope 20", Vector2(size.x * 0.5, 108.0), 18, Color(0.76, 0.69, 0.60, 0.85))


func _draw_current_roll(entry: Dictionary, die_value: int, settled: bool, progress: float) -> void:
	if entry.is_empty():
		return
	var unit_id := int(entry.get("unit_id", -1))
	var info: Dictionary = _unit_info.get(unit_id, {})
	var label := String(info.get("label", "Unidad"))
	var modifier := int(entry.get("modifier", 0))
	var total := int(entry.get("total", die_value + modifier))
	var tie_round := int(entry.get("tie_round", 0))
	var bottom := Vector2(size.x * 0.5, size.y - 104.0)
	if tie_round > 0:
		_draw_centered("¡EMPATE! · OTRA TIRADA", bottom + Vector2(0.0, -44.0), 26, CRIMSON)
	_draw_centered(label, bottom + Vector2(0.0, -6.0), 22, BONE)
	var breakdown := "%d + DES %d = %d" % [die_value, modifier, DiceRoll.total_with_attribute(die_value, modifier)]
	if settled:
		breakdown = "%d + DES %d = %d" % [int(entry.get("die", die_value)), modifier, total]
	_draw_centered(breakdown, bottom + Vector2(0.0, 30.0), 28, GOLD)
	var natural_die := int(entry.get("die", 0))
	if settled and natural_die == DiceRoll.SIDES:
		_draw_centered("¡20 NATURAL!", bottom + Vector2(0.0, 68.0), 24, GOLD)
	elif settled and natural_die == 1:
		_draw_centered("1 NATURAL", bottom + Vector2(0.0, 68.0), 24, CRIMSON)
	if not _static_mode and progress > 0.90:
		_draw_centered("Clic o Espacio para continuar", Vector2(size.x * 0.5, size.y - 26.0), 15, Color(0.68, 0.62, 0.56, 0.8))


func _draw_order(progress: float) -> void:
	if _order_ids.is_empty():
		return
	var reveal_ratio := 0.0 if _static_mode else clampf((progress - 0.68) / 0.30, 0.0, 1.0)
	if not _static_mode and reveal_ratio <= 0.0:
		return
	var shown := _order_ids.size() if _static_mode else maxi(1, int(ceil(reveal_ratio * float(_order_ids.size()))))
	var panel_width := 300.0
	var x := size.x - panel_width - 24.0
	var y := 160.0
	draw_rect(Rect2(x, y - 34.0, panel_width, 58.0 + float(shown) * 38.0), Color(0.035, 0.025, 0.04, 0.95), true)
	draw_rect(Rect2(x, y - 34.0, panel_width, 58.0 + float(shown) * 38.0), GOLD_DIM, false, 2.0)
	var font := GameStyle.heading_font()
	draw_string(font, Vector2(x + 14.0, y + 2.0), "ORDEN DE TURNO", HORIZONTAL_ALIGNMENT_LEFT, panel_width - 28.0, 18, GOLD)
	for index in shown:
		var unit_id := _order_ids[index]
		var info: Dictionary = _unit_info.get(unit_id, {})
		var label := String(info.get("label", "Unidad"))
		var team := int(info.get("team", 0))
		var color := TEAM_COLORS[clampi(team, 0, 1)]
		var row_y := y + 38.0 + float(index) * 38.0
		draw_string(GameStyle.body_font(), Vector2(x + 12.0, row_y), "%d." % (index + 1), HORIZONTAL_ALIGNMENT_LEFT, 30.0, 17, GOLD)
		draw_string(GameStyle.body_font(), Vector2(x + 48.0, row_y), label, HORIZONTAL_ALIGNMENT_LEFT, panel_width - 112.0, 17, color.lightened(0.15))
		var unit_id_for_roll := unit_id
		var total_text := ""
		for roll_variant in _rolls:
			var roll: Dictionary = roll_variant
			if int(roll.get("unit_id", -1)) == unit_id_for_roll:
				total_text = str(int(roll.get("total", 0)))
		draw_string(GameStyle.heading_font(), Vector2(x + panel_width - 52.0, row_y), total_text, HORIZONTAL_ALIGNMENT_RIGHT, 40.0, 19, BONE)


func _draw_centered(text: String, baseline: Vector2, font_size: int, color: Color) -> void:
	var font := GameStyle.title_font() if font_size >= 40 else GameStyle.heading_font()
	draw_string(font, Vector2(0.0, baseline.y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
