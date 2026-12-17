class_name CombatLayout
extends RefCounted
## Named spacing tokens and combat region bounds for the 1280×720 flat demo canvas.
## Pixel 480/640 directions are parked; see docs/ui-demo-flat-direction.md.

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
const PROGRAMS := Rect2i(16, 604, 240, 72)
const TARGET_AREA := Rect2i(300, 88, 680, 180)
const BOARD := Rect2i(300, 300, 720, 340)
const BUFFER := Rect2i(360, 308, 560, 148)
const HAND := Rect2i(300, 480, 720, 160)
const ACTIONS := Rect2i(1060, 560, 200, 88)
const OVERLAY := Rect2i(0, 0, 1280, 720)

# HandBoard local Y (relative to BOARD).
const SELECT_Y := 8.0
const HAND_REST_Y := 196.0
## Keep peek clear of the PLAYER HAND caption (HUD y≈448–468).
const PEEK_RAISE := 16.0
const HAND_BOTTOM_MARGIN := S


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
