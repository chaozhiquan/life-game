class_name UITheme
extends RefCounted
## 全游戏统一 UI 皮肤：深蓝灰圆角面板 + 蓝/金按钮，告别默认灰盒子

const INK := Color(0.09, 0.12, 0.17, 0.97)
const INK_SOFT := Color(0.15, 0.19, 0.26, 0.97)
const INK_FADE := Color(0.07, 0.10, 0.14, 0.78)
const ACCENT := Color(0.16, 0.47, 0.95)
const ACCENT_DARK := Color(0.10, 0.34, 0.74)
const GOLD := Color(0.98, 0.66, 0.25)
const GREEN := Color(0.15, 0.68, 0.38)
const RED := Color(0.90, 0.30, 0.30)
const PAPER := Color(0.96, 0.95, 0.92)
const CARD := Color(1.0, 1.0, 1.0, 0.10)

static func panel(bg: Color = INK, radius: int = 18, border_a: float = 0.16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = Color(1, 1, 1, border_a)
	sb.set_border_width_all(1)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func _btn_box(bg: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

static func style_button(b: Button, bg: Color = INK_SOFT, radius: int = 14) -> void:
	b.add_theme_stylebox_override("normal", _btn_box(bg, radius))
	b.add_theme_stylebox_override("hover", _btn_box(bg.lightened(0.13), radius))
	b.add_theme_stylebox_override("pressed", _btn_box(bg.darkened(0.15), radius))
	b.add_theme_stylebox_override("disabled", _btn_box(Color(bg, 0.45), radius))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))

static func style_primary(b: Button, radius: int = 14) -> void:
	style_button(b, ACCENT, radius)

static func style_gold(b: Button, radius: int = 14) -> void:
	style_button(b, GOLD.darkened(0.08), radius)
	b.add_theme_color_override("font_color", Color(0.16, 0.10, 0.02))
	b.add_theme_color_override("font_hover_color", Color(0.16, 0.10, 0.02))
