class_name CombatLayout
extends RefCounted
## Named 4px-grid tokens and combat region bounds for the 640×360 prototype canvas (audit Variant B).
## Prototype-only: PR #6 remains on 480×270 until Matheus adopts the resolution.

const CANVAS := Vector2i(640, 360)

# Spacing tokens (4px grid)
const XS := 4
const S := 8
const M := 12
const L := 16
const XL := 24

const MARGIN := S
const PANEL_PAD := S
const RELATED := XS
const REGION_GAP := S
const BORDER := 1

const CARD := Vector2i(48, 68)
const CARD_SLOT_STEP := 52
const BUFFER_SLOTS := 5
const MAX_HAND := 8
const HAND_STEP_PREFERRED := 46

# Region bounds (x, y, w, h) — Variant B Japan Ramen
const HUD := Rect2i(0, 0, 640, 44)
const PROGRAMS := Rect2i(8, 56, 104, 46)
const TERMINAL := Rect2i(8, 184, 116, 148)
const TARGET_AREA := Rect2i(144, 54, 352, 112)
const BOARD := Rect2i(135, 184, 370, 148)
const BUFFER := Rect2i(192, 184, 256, 68)
const HAND := Rect2i(135, 264, 370, 68)
const ACTIONS := Rect2i(516, 264, 116, 68)
const OVERLAY := Rect2i(0, 0, 640, 360)

# HandBoard local Y (relative to BOARD).
# Buffer row at SELECT_Y; hand row at HAND_REST_Y; peek stays above ACTIONS.
const SELECT_Y := 4.0
const HAND_REST_Y := 80.0
const PEEK_RAISE := 24.0
const HAND_BOTTOM_MARGIN := S

# Derived helpers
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
