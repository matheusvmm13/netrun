class_name ThemeHelper
extends RefCounted

const BG := Color(0.02, 0.03, 0.07)
const PANEL := Color(0.05, 0.08, 0.14)
const CYAN := Color(0.2, 0.95, 1.0)
const GREEN := Color(0.3, 1.0, 0.55)
const GOLD := Color(1.0, 0.8, 0.25)
const RED := Color(1.0, 0.3, 0.35)
const TEXT := Color(0.85, 0.95, 1.0)
const DIM := Color(0.55, 0.65, 0.75)

static func panel_style(bg: Color = PANEL, border: Color = CYAN, width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.content_margin_left = 4
	s.content_margin_right = 4
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s

static func game_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("panel", "TooltipPanel", panel_style(BG, CYAN, 1))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 8)
	return t

static func label(text: String, size: int = 8, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
