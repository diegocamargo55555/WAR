class_name UITheme
extends RefCounted

const BG_DARK := Color(0.06, 0.08, 0.12, 0.92)
const BG_CARD := Color(0.10, 0.13, 0.19, 0.94)
const BG_ELEVATED := Color(0.14, 0.18, 0.25, 0.96)
const BORDER_SUBTLE := Color(0.26, 0.33, 0.44, 0.72)
const BORDER_GOLD := Color(0.86, 0.70, 0.28, 0.95)
const ACCENT_GOLD := Color(0.95, 0.78, 0.30, 1.0)
const ACCENT_RED := Color(0.86, 0.26, 0.26, 1.0)
const ACCENT_GREEN := Color(0.24, 0.74, 0.44, 1.0)
const ACCENT_CYAN := Color(0.24, 0.76, 0.92, 1.0)
const TEXT_PRIMARY := Color(0.94, 0.96, 0.98, 1.0)
const TEXT_MUTED := Color(0.64, 0.70, 0.78, 1.0)

static func panel_box(bg: Color = BG_DARK, border: Color = BORDER_SUBTLE, radius: int = 10, border_w: int = 1, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb

static func style_button(btn: Button, bg: Color = BG_ELEVATED, border: Color = BORDER_SUBTLE, text_col: Color = TEXT_PRIMARY, radius: int = 8) -> void:
	var normal := panel_box(bg, border, radius, 1, 8)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	var hover := panel_box(bg.lightened(0.12), border.lightened(0.18), radius, 1, 8)
	hover.content_margin_left = 12
	hover.content_margin_right = 12
	var pressed := panel_box(bg.darkened(0.12), ACCENT_GOLD, radius, 2, 8)
	pressed.content_margin_left = 12
	pressed.content_margin_right = 12
	var disabled := panel_box(Color(0.10, 0.12, 0.16, 0.6), Color(0.2, 0.24, 0.3, 0.4), radius, 1, 8)
	disabled.content_margin_left = 12
	disabled.content_margin_right = 12

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col.lightened(0.08))
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.5, 0.56, 0.7))
	btn.focus_mode = Control.FOCUS_NONE

static func style_gold_button(btn: Button) -> void:
	style_button(btn, Color(0.76, 0.58, 0.16, 0.96), ACCENT_GOLD, Color(0.08, 0.08, 0.10, 1.0), 8)

static func style_danger_button(btn: Button) -> void:
	style_button(btn, Color(0.66, 0.18, 0.18, 0.95), Color(0.95, 0.42, 0.42, 0.95), TEXT_PRIMARY, 8)

static func style_success_button(btn: Button) -> void:
	style_button(btn, Color(0.16, 0.52, 0.30, 0.95), ACCENT_GREEN, TEXT_PRIMARY, 8)
