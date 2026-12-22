class_name CombatLayout
extends RefCounted
## Named spacing tokens and combat region bounds for the 1280×720 flat demo canvas.
## The cartridge rack uses 2x native pixels in the reference viewport.

const CANVAS := Vector2i(1280, 720)

# Spacing tokens
const XS := 4
const S := 8
const M := 12
const L := 16
const XL := 24

const MARGIN := L
const PANEL_PAD := M
const RELATED := XS
const REGION_GAP := L
const BORDER := 1
const CORNER := 3

const CARD := Vector2i(96, 136)
const CARD_SLOT_STEP := 104
const BUFFER_SLOTS := 5
const MAX_HAND := 8
const HAND_STEP_PREFERRED := 92

# Region bounds (x, y, w, h) — flat demo composition (Japan Ramen hierarchy)
const HUD := Rect2i(0, 0, 1280, 72)
const TERMINAL := Rect2i(16, 88, 248, 500)
const PROGRAMS := Rect2i(1024, 281, 240, 72)
const TARGET_AREA := Rect2i(300, 88, 680, 180)
const BOARD := Rect2i(300, 300, 720, 420)
const BUFFER := Rect2i(360, 292, 600, 184)
const HAND := Rect2i(300, 540, 720, 180)
const ACTIONS := Rect2i(1060, 560, 200, 88)
const OVERLAY := Rect2i(0, 0, 1280, 720)

# HandBoard local Y (relative to BOARD).
const SELECT_Y := 40.0
const SORT_Y := 486
const RACK_HEIGHT := 24
const RACK_Y := BOARD.size.y - RACK_HEIGHT
# The rack lip meets the midpoint of the card, just below the badges.
const HAND_REST_Y := RACK_Y - CARD.y * 0.5
const PEEK_RAISE := CARD.y * 0.5 + S


static func play_left() -> int:
	return TERMINAL.position.x + TERMINAL.size.x + REGION_GAP


static func buffer_slot_span() -> int:
	return CARD.x + CARD_SLOT_STEP * (BUFFER_SLOTS - 1)


static func buffer_local_x() -> float:
	return float(BUFFER.position.x - BOARD.position.x)


static func actions_rect() -> Rect2:
	return Rect2(ACTIONS)


static func board_rect() -> Rect2:
	return Rect2(BOARD)
