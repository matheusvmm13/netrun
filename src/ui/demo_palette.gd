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
const VIOLET := Color("bda2e8") ## Logic on the network board
const GOLD := Color("caa857") ## Database selection ring
const BORDER := Color("3a4254") ## Thin 1 px borders on navy
## Untinted Control modulate (not a surface color).
const MOD_ID := Color(1, 1, 1, 1)
const MOD_SOFT := Color(1, 1, 1, 0.85)

const ALL: Array[Color] = [
	NAVY_0, NAVY_1, NAVY_2, CREAM, CREAM_EDGE, INK, TEXT, TEXT_DIM, TEAL, GREEN, AMBER, PINK, VIOLET, GOLD, BORDER,
]


static func with_alpha(ink: Color, opacity: float) -> Color:
	ink.a = opacity
	return ink
