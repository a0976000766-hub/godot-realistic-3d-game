class_name UiTheme
extends RefCounted
## Shared palette (GDD §8.3): deep-sea blue, off-white text,
## gold accent. System font only, no external fonts.

const BG := Color(0.04, 0.10, 0.17, 0.92)
const BG_SOFT := Color(0.04, 0.10, 0.17, 0.75)
const OVERLAY := Color(0.02, 0.05, 0.09, 0.78)
const TEXT := Color(0.93, 0.91, 0.83)
const GOLD := Color(0.85, 0.68, 0.25)
const GOLD_DIM := Color(0.65, 0.52, 0.20)
const HINT := Color(0.95, 0.85, 0.55)
const DIM := Color(0.60, 0.62, 0.58)


static func panel_style(bg: Color = BG, border: Color = GOLD, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb


static func button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


static func style_button(b: Button) -> void:
	var normal := button_style(Color(0.07, 0.16, 0.25, 1.0), GOLD_DIM)
	var hover := button_style(Color(0.10, 0.22, 0.33, 1.0), GOLD)
	var pressed := button_style(Color(0.16, 0.30, 0.42, 1.0), GOLD)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", button_style(Color(0.07, 0.16, 0.25, 1.0), GOLD))
	b.add_theme_stylebox_override("disabled", button_style(Color(0.05, 0.08, 0.12, 1.0), Color(0.35, 0.36, 0.34)))
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", TEXT)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", DIM)
	b.add_theme_font_size_override("font_size", 28)


static func style_label(l: Control, size: int, color: Color) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
