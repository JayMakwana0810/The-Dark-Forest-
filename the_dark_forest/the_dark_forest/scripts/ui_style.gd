class_name UIStyle
extends RefCounted
## Small helpers to keep the horror-themed UI consistent.

const COL_TEXT := Color(0.84, 0.84, 0.8)
const COL_DIM := Color(0.55, 0.57, 0.55)
const COL_RED := Color(0.75, 0.07, 0.07)


static func make_label(text: String, size: int, color: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func make_button(text: String, width: float = 280.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 54)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color(1, 0.85, 0.85))
	b.add_theme_color_override("font_focus_color", Color(1, 0.85, 0.85))
	b.add_theme_stylebox_override("normal", _box(Color(0.05, 0.05, 0.06, 0.92), Color(0.35, 0.05, 0.05)))
	b.add_theme_stylebox_override("hover", _box(Color(0.17, 0.04, 0.04, 0.95), Color(0.85, 0.1, 0.1)))
	b.add_theme_stylebox_override("focus", _box(Color(0.17, 0.04, 0.04, 0.95), Color(0.85, 0.1, 0.1)))
	b.add_theme_stylebox_override("pressed", _box(Color(0.32, 0.04, 0.04, 1.0), Color(1, 0.2, 0.2)))
	return b
