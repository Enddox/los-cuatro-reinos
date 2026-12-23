class_name GameStyle
extends RefCounted

## Shared pixel-diorama palette and Control styling helpers for Los Cuatro Reinos.

const BG := Color("081018")
const BG_SOFT := Color(0.030, 0.070, 0.100, 0.92)
const PANEL := Color(0.040, 0.095, 0.135, 0.96)
const PANEL_ALT := Color(0.070, 0.145, 0.200, 0.98)
const PANEL_HOVER := Color(0.105, 0.215, 0.290, 1.0)
const PANEL_PRESSED := Color(0.045, 0.085, 0.120, 1.0)
const BORDER := Color("365a70")
const BORDER_STRONG := Color("6fa9c0")
const TEXT := Color("e9f2f4")
const TEXT_MUTED := Color("8fb0bf")
const TEXT_DIM := Color("526f80")
const ACCENT := Color("f0a94e")
const ACCENT_HOVER := Color("ffc06e")
const ACCENT_PRESSED := Color("c88634")
const ACCENT_INK := Color("1a1206")
const ACCENT_CYAN := Color("63c6dc")
const TEAM_BLUE := Color("66c2f0")
const TEAM_RED := Color("f08470")
const DANGER := Color("e06558")
const SUCCESS := Color("86d897")


static func bold_font(embolden: float = 0.55) -> Font:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = embolden
	return font


static func flat(
		color: Color,
		radius: int = 3,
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
		min_height: float = 42.0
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
	var button := make_button(text, false, 0.0, font_size, 38.0)
	button.toggle_mode = true
	button.add_theme_stylebox_override("pressed", flat(ACCENT, 3, ACCENT_HOVER, 2, 6))
	button.add_theme_stylebox_override("hover_pressed", flat(ACCENT_HOVER, 3, ACCENT_HOVER, 2, 6))
	button.add_theme_stylebox_override("pressed_focus", flat(ACCENT, 3, ACCENT_HOVER, 2, 6))
	button.add_theme_color_override("font_pressed_color", ACCENT_INK)
	button.add_theme_color_override("font_hover_pressed_color", ACCENT_INK)
	button.add_theme_color_override("font_pressed_focus_color", ACCENT_INK)
	return button


static func _apply_button_styles(button: Button, primary: bool) -> void:
	var normal_bg := ACCENT if primary else PANEL_ALT
	var hover_bg := ACCENT_HOVER if primary else PANEL_HOVER
	var pressed_bg := ACCENT_PRESSED if primary else PANEL_PRESSED
	var normal_border := ACCENT_HOVER if primary else BORDER
	var hover_border := ACCENT_HOVER if primary else BORDER_STRONG
	var normal_text := ACCENT_INK if primary else TEXT
	var hover_text := ACCENT_INK if primary else Color.WHITE
	var pressed_text := ACCENT_INK if primary else TEXT

	button.add_theme_stylebox_override("normal", flat(normal_bg, 3, normal_border, 2, 6))
	button.add_theme_stylebox_override("hover", flat(hover_bg, 3, hover_border, 2, 6))
	button.add_theme_stylebox_override("pressed", flat(pressed_bg, 3, normal_border, 2, 6))
	button.add_theme_stylebox_override("disabled", flat(BG_SOFT, 3, BORDER, 2, 6))
	button.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, 3, ACCENT_CYAN, 2, 6))
	button.add_theme_color_override("font_color", normal_text)
	button.add_theme_color_override("font_hover_color", hover_text)
	button.add_theme_color_override("font_pressed_color", pressed_text)
	button.add_theme_color_override("font_hover_pressed_color", pressed_text)
	button.add_theme_color_override("font_focus_color", normal_text)
	button.add_theme_color_override("font_disabled_color", TEXT_DIM)
