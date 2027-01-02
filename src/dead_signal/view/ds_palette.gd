class_name DsPalette
extends RefCounted
## Dead Signal colours. The art gate reads this file.

const BG := Color("10101c")
const PANEL := Color("1b1b2c")
const RAISED := Color("29283d")
const TEXT := Color("f3e9ce")
const INACTIVE := Color("66657b")
const MUTED := Color("a5a3bd") ## Secondary text that still reads on RAISED
const PLAYER := Color("56e5dc")
const DANGER := Color("f05462")
const GOLD := Color("f3be55")
const RARE := Color("ac82eb")
const POSITIVE := Color("88d498")
const ORANGE := Color("ff9640") ## REP
const GOLD_DARK := Color("8a6a2c") ## Circuit traces and frames
const CIRCUIT := Color("23223a") ## Board decoration
const TRACE_LINK := Color("5b4a32") ## Live link body
const INK := Color("17121f") ## Text on light faces
const CLEAR := Color("00000000")


static func alpha(ink: Color, opacity: float) -> Color:
	ink.a = opacity
	return ink
