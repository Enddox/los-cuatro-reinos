class_name GameStyle
extends RefCounted

## Dark Gothic palette, open-license typefaces and 9-patch skin for Los Cuatro Reinos.

const INK := Color("07050a")
const BG := Color("0b0910")
const BG_SOFT := Color(0.035, 0.027, 0.043, 0.94)
const PANEL := Color(0.086, 0.071, 0.102, 0.97)
const PANEL_ALT := Color(0.149, 0.122, 0.169, 1.0)
const PANEL_HOVER := Color(0.216, 0.180, 0.243, 1.0)
const PANEL_PRESSED := Color(0.082, 0.066, 0.098, 1.0)
const BORDER := Color("584c46")
const BORDER_STRONG := Color("c9a24a")
const TEXT := Color("e8d9be")
const TEXT_MUTED := Color("b3a596")
const TEXT_DIM := Color("7d7169")
const ACCENT := Color("c9a24a")
const ACCENT_HOVER := Color("e7c268")
const ACCENT_PRESSED := Color("8f6b34")
const ACCENT_GOLD := Color("e7c268")
const ACCENT_INK := Color("1c130a")
const TEAM_BLUE := Color("7fa9de")
const TEAM_RED := Color("d85a48")
const DANGER := Color("c2483c")
const SUCCESS := Color("8fae6a")
const CRIMSON := Color("70201f")

const BUTTON_TEXT_HOVER := Color("fff3d6")

const UI_DIR := "res://assets/ui/"
const SYSTEM_FONT_NAMES: Array[String] = [
	"Segoe UI", "Roboto", "Noto Sans", "Arial", "DejaVu Sans", "sans-serif",
]
static var _system_fonts: Dictionary = {}
const PANEL_TEXTURE := preload("res://assets/ui/panel.png")
const INSET_TEXTURE := preload("res://assets/ui/panel_inset.png")
const RIBBON_TEXTURE := preload("res://assets/ui/ribbon.png")
const DIVIDER_TEXTURE := preload("res://assets/ui/divider.png")
const SLIDER_TRACK_TEXTURE := preload("res://assets/ui/slider_track.png")
const SLIDER_FILL_TEXTURE := preload("res://assets/ui/slider_fill.png")
const GRABBER_TEXTURE := preload("res://assets/ui/grabber.png")
const GRABBER_HL_TEXTURE := preload("res://assets/ui/grabber_hl.png")

const PANEL_MARGIN := 20
const INSET_MARGIN := 10
const BUTTON_MARGIN := 16
const RIBBON_MARGIN_H := 28
const RIBBON_MARGIN_V := 16
const SLIDER_MARGIN_H := 5
const SLIDER_MARGIN_V := 4
const HEADING_WEIGHT := 650


static func _system_font(weight: int = 400, italic: bool = false) -> Font:
	var key := "%d:%s" % [weight, "1" if italic else "0"]
	if not _system_fonts.has(key):
		var font := SystemFont.new()
		font.font_names = PackedStringArray(SYSTEM_FONT_NAMES)
		font.font_weight = clampi(weight, 100, 900)
		font.font_italic = italic
		font.allow_system_fallback = true
		_system_fonts[key] = font
	return _system_fonts[key]


static func title_font() -> Font:
	return _system_font(700, false)


static func heading_font(weight: int = HEADING_WEIGHT) -> Font:
	return _system_font(weight, false)


static func body_font(italic: bool = false, bold: bool = false) -> Font:
	return _system_font(700 if bold else 400, italic)


static func make_label(
		text: String,
		font_size: int,
		color: Color = TEXT,
		alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
		font: Font = null
) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_override("font", font if font != null else body_font())
	return label


static func _texture_style(
		texture: Texture2D,
		margin_h: int,
		margin_v: int,
		pad_h: int = 0,
		pad_v: int = 0
) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.texture_margin_left = margin_h
	box.texture_margin_right = margin_h
	box.texture_margin_top = margin_v
	box.texture_margin_bottom = margin_v
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


static func panel_style(pad_h: int = 0, pad_v: int = 0) -> StyleBoxTexture:
	return _texture_style(PANEL_TEXTURE, PANEL_MARGIN, PANEL_MARGIN, pad_h, pad_v)


static func inset_style(pad_h: int = 0, pad_v: int = 0) -> StyleBoxTexture:
	return _texture_style(INSET_TEXTURE, INSET_MARGIN, INSET_MARGIN, pad_h, pad_v)


static func ribbon_style(pad_h: int = 0, pad_v: int = 0) -> StyleBoxTexture:
	return _texture_style(RIBBON_TEXTURE, RIBBON_MARGIN_H, RIBBON_MARGIN_V, pad_h, pad_v)


static func _skin(skin_name: String) -> StyleBoxTexture:
	var texture: Texture2D = load(UI_DIR + skin_name + ".png")
	return _texture_style(texture, BUTTON_MARGIN, BUTTON_MARGIN, 12, 6)


static func _slider_style(texture: Texture2D) -> StyleBoxTexture:
	# Bottom/top content margins give the groove its 12 px minimum height.
	return _texture_style(texture, SLIDER_MARGIN_H, SLIDER_MARGIN_V, 0, 6)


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
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_font_override("font", heading_font())
	_apply_button_styles(button, primary)
	return button


static func make_toggle_button(text: String, font_size: int = 14) -> Button:
	var button := make_button(text, false, 0.0, font_size, 38.0)
	button.toggle_mode = true
	button.add_theme_stylebox_override("pressed", _skin("button_primary_normal"))
	button.add_theme_stylebox_override("hover_pressed", _skin("button_primary_hover"))
	button.add_theme_stylebox_override("pressed_focus", _skin("button_primary_hover"))
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.add_theme_color_override("font_hover_pressed_color", BUTTON_TEXT_HOVER)
	button.add_theme_color_override("font_pressed_focus_color", TEXT)
	return button


static func set_button_primary(button: Button, primary: bool) -> void:
	if button != null:
		_apply_button_styles(button, primary)


static func _apply_button_styles(button: Button, primary: bool) -> void:
	var prefix := "button_primary_" if primary else "button_"
	button.add_theme_stylebox_override("normal", _skin(prefix + "normal"))
	button.add_theme_stylebox_override("hover", _skin(prefix + "hover"))
	button.add_theme_stylebox_override("pressed", _skin(prefix + "pressed"))
	button.add_theme_stylebox_override("disabled", _skin(prefix + "disabled"))
	button.add_theme_stylebox_override("focus", _skin("button_focus"))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", BUTTON_TEXT_HOVER)
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.add_theme_color_override("font_hover_pressed_color", BUTTON_TEXT_HOVER)
	button.add_theme_color_override("font_focus_color", TEXT)
	button.add_theme_color_override("font_disabled_color", TEXT_DIM)


static func _line_edit_style(border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.035, 0.027, 0.043, 0.96)
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(2)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


static func make_line_edit(text: String, min_width: float = 150.0, font_size: int = 15) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = text
	edit.custom_minimum_size = Vector2(min_width, 38.0)
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.add_theme_font_override("font", body_font(false, true))
	edit.add_theme_font_size_override("font_size", font_size)
	edit.add_theme_color_override("font_color", TEXT)
	edit.add_theme_color_override("font_focus_color", TEXT)
	edit.add_theme_color_override("font_placeholder_color", TEXT_DIM)
	edit.add_theme_color_override("caret_color", ACCENT)
	edit.add_theme_color_override("selection_color", Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.35))
	edit.add_theme_stylebox_override("normal", _line_edit_style(BORDER))
	edit.add_theme_stylebox_override("focus", _line_edit_style(ACCENT))
	return edit


static func make_divider(width: float = 320.0) -> TextureRect:
	var divider := TextureRect.new()
	divider.texture = DIVIDER_TEXTURE
	divider.custom_minimum_size = Vector2(minf(width, 320.0), 9.0)
	divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	divider.stretch_mode = TextureRect.STRETCH_SCALE
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	divider.modulate = Color(1.0, 1.0, 1.0, 0.9)
	return divider


static func apply_slider_style(slider: HSlider) -> void:
	slider.add_theme_stylebox_override("slider", _slider_style(SLIDER_TRACK_TEXTURE))
	slider.add_theme_stylebox_override("grabber_area", _slider_style(SLIDER_FILL_TEXTURE))
	slider.add_theme_stylebox_override("grabber_area_highlight", _slider_style(SLIDER_FILL_TEXTURE))
	slider.add_theme_icon_override("grabber", GRABBER_TEXTURE)
	slider.add_theme_icon_override("grabber_highlight", GRABBER_HL_TEXTURE)
	slider.add_theme_icon_override("grabber_disabled", GRABBER_TEXTURE)
	slider.add_theme_constant_override("center_grabber", 1)
	slider.add_theme_constant_override("grabber_offset", 0)
