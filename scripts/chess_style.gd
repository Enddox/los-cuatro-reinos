class_name ChessStyle
extends RefCounted

## Shared palette and Control styling helpers for the Chess UI.

const BG := Color("0c131b")
const BG_SOFT := Color("101b26")
const PANEL := Color("15212e")
const PANEL_ALT := Color("1e2e3e")
const PANEL_HOVER := Color("27415a")
const PANEL_PRESSED := Color("0f1923")
const BORDER := Color("2c4054")
const BORDER_STRONG := Color("456380")
const TEXT := Color("edf0ee")
const TEXT_MUTED := Color("94a6b8")
const TEXT_DIM := Color("5f7183")
const ACCENT := Color("e3b35f")
const ACCENT_HOVER := Color("f2c877")
const ACCENT_PRESSED := Color("c29343")
const ACCENT_INK := Color("1c1508")
const DANGER := Color("e06c5b")
const SUCCESS := Color("7fca8e")


static func bold_font(embolden: float = 0.55) -> Font:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = embolden
	return font


static func flat(
		color: Color,
		radius: int = 10,
		border_color: Color = Color.TRANSPARENT,
		border_width: int = 0,
		padding: int = 12
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.border_color = border_color
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	box.anti_aliasing = true
	return box


static func make_label(
		text: String,
		font_size: int,
		color: Color = TEXT,
		alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func make_button(
		text: String,
		primary: bool = false,
		min_width: float = 0.0,
		font_size: int = 16,
		min_height: float = 44.0
) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(min_width, min_height)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_font_override("font", bold_font(0.35))
	_apply_button_styles(button, primary)
	return button


static func make_toggle_button(text: String, font_size: int = 14) -> Button:
	var button := make_button(text, false, 0.0, font_size, 40.0)
	button.toggle_mode = true
	button.add_theme_stylebox_override("pressed", flat(ACCENT, 8, ACCENT_HOVER, 1, 8))
	button.add_theme_stylebox_override("hover_pressed", flat(ACCENT_HOVER, 8, ACCENT_HOVER, 1, 8))
	button.add_theme_stylebox_override("pressed_focus", flat(ACCENT, 8, ACCENT_HOVER, 2, 8))
	button.add_theme_color_override("font_pressed_color", ACCENT_INK)
	button.add_theme_color_override("font_hover_pressed_color", ACCENT_INK)
	button.add_theme_color_override("font_pressed_focus_color", ACCENT_INK)
	return button


static func _apply_button_styles(button: Button, primary: bool) -> void:
	var normal_bg := ACCENT if primary else PANEL_ALT
	var hover_bg := ACCENT_HOVER if primary else PANEL_HOVER
	var pressed_bg := ACCENT_PRESSED if primary else PANEL_PRESSED
	var normal_border := Color.TRANSPARENT if primary else BORDER
	var hover_border := ACCENT_HOVER if primary else BORDER_STRONG
	var normal_text := ACCENT_INK if primary else TEXT
	var hover_text := ACCENT_INK if primary else Color.WHITE
	var pressed_text := ACCENT_INK if primary else TEXT

	button.add_theme_stylebox_override("normal", flat(normal_bg, 8, normal_border, 1, 8))
	button.add_theme_stylebox_override("hover", flat(hover_bg, 8, hover_border, 1, 8))
	button.add_theme_stylebox_override("pressed", flat(pressed_bg, 8, normal_border, 1, 8))
	button.add_theme_stylebox_override("disabled", flat(BG_SOFT, 8, BORDER, 1, 8))
	button.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, 8, ACCENT, 2, 8))
	button.add_theme_color_override("font_color", normal_text)
	button.add_theme_color_override("font_hover_color", hover_text)
	button.add_theme_color_override("font_pressed_color", pressed_text)
	button.add_theme_color_override("font_hover_pressed_color", pressed_text)
	button.add_theme_color_override("font_focus_color", normal_text)
	button.add_theme_color_override("font_disabled_color", TEXT_DIM)
