class_name DemoPalette
extends RefCounted
## Flat demo UI tokens (parked 17-colour pixel lock stays in Palette).
## Derived from media/hybrid-ui/flat-ui-target-composition.jpg.

const NAVY_0 := Color("151921") ## Room / deepest surface
const NAVY_1 := Color("1c2230") ## Panels / terminal well
const NAVY_2 := Color("252b3a") ## Raised chrome / chips
const CREAM := Color("e8e0d0") ## Card face
const CREAM_EDGE := Color("b2a68c") ## Card face border
const INK := Color("1a1c22") ## Text on cream
const TEXT := Color("d8dee8") ## Primary light text
const TEXT_DIM := Color("8a93a8") ## Captions / secondary
const TEAL := Color("70b0b0") ## Progress / info
const GREEN := Color("88a070") ## Success / projected breach / RUN
const AMBER := Color("c2a878") ## Defense / rule / DISCARD / scrape
const PINK := Color("d08090") ## Modifier / card selection
const GOLD := Color("caa857") ## Database selection ring
const BORDER := Color("3a4254") ## Thin 1 px borders on navy
## Untinted Control modulate (not a surface color).
const MOD_ID := Color(1, 1, 1, 1)
const MOD_SOFT := Color(1, 1, 1, 0.85)

# ENDESGA 32 terminal HUD
const TRACE := Color("e43b44")
const TRACE_DARK := Color("a22633")
const TRACE_STRIPE := Color("f6757a")
const TRACE_LIMIT := Color("ff0044")
const TRACK := Color("3a4466")
const TERMINAL_GOLD := Color("feae34")
const TERMINAL_CYAN := Color("2ce8f5")
const TERMINAL_GREEN := Color("63c74d")

# Special card strip
const BADGE_BREAKER := Color("5af4e1")
const BADGE_MODIFIER := Color("d7acff")
const BADGE_SINGLE_USE := Color("ffcc54")
const BADGE_STRIP := Color("19182c")
const BADGE_DIVIDER := Color("595676")

# Cartridge rail and equipment wells
const RIG_SIGNAL := Color("49edc7")
const RIG_LIGHT := Color("a3ffdf")
const RIG_UNLIT := Color("42385c")
const SOCKET_EDGE := Color("655588")
const SOCKET_BG := Color("201c35")

# ICE encounter and security overlay
const ICE_INK := Color("100f1c")
const ICE_IVORY := Color("f6ecd9")
const ICE_GOLD := Color("ffbc4c")
const ICE_LILAC := Color("b2aacb")
const ICE_PINK := Color("ff647e")
const ICE_BUTTON := Color("18162b")
const ICE_DISABLED := Color("3b334e")
const ICE_HOVER := Color("443660")
const ICE_SHADE := Color("08051cd4")
const ICE_BARRIER := Color("b25576")
const ICE_WRAITH := Color("8467bf")
const ICE_PANEL := Color("19142b")
const ICE_ART := Color("080612")
const ICE_DIVIDER := Color("524566")
const ICE_MINT := Color("50eac8")
const ICE_BLOCKED := Color("101e27")
const ICE_FIRED := Color("251c28")

# Network field, database nodes and terminal
const TARGET_MINT := Color("50efc7")
const DATABASE_LIGHT := Color("fff0d5")
const DATABASE_OFFLINE := Color("918ba8")
const DATABASE_GUARDED := Color("ff7296")
const DATABASE_OPEN := Color("9b99b6")
const TERMINAL_MUTED := Color("beb5d6")
const TERMINAL_INK := Color("100e1e")
const TERMINAL_ALERT := Color("ff5f74")
const TERMINAL_TRACK := Color("161329")
const SERVER_SHADOW := Color("090918")
const SERVER_EYE := Color("bcfff0")
const SERVER_IDLE := Color("09eddf")
const SERVER_ALERT := Color("ff344c")
const SERVER_LED_PINK := Color("ff78b6")
const SERVER_LED_CYAN := Color("69fff1")

const ALL: Array[Color] = [
	NAVY_0, NAVY_1, NAVY_2, CREAM, CREAM_EDGE, INK, TEXT, TEXT_DIM, TEAL, GREEN, AMBER, PINK, GOLD, BORDER,
]


static func with_alpha(ink: Color, opacity: float) -> Color:
	ink.a = opacity
	return ink


## Keep secondary actions quieter than Run and the current screen's primary action.
static func secondary(button: Button) -> void:
	var plate := StyleBoxFlat.new()
	plate.set_corner_radius_all(3)
	plate.bg_color = NAVY_1
	plate.set_border_width_all(1)
	plate.border_color = BORDER
	var hover := plate.duplicate() as StyleBoxFlat
	hover.bg_color = NAVY_2
	hover.border_color = TEAL
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(3)
	ring.border_color = CREAM
	for state in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state, plate)
	for state in ["hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, hover)
	button.add_theme_stylebox_override("focus", ring)
	for state in ["hover", "pressed", "hover_pressed", "focus"]:
		button.add_theme_color_override("font_" + state + "_color", CREAM)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_disabled_color", TEXT_DIM)
