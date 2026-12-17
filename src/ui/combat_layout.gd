class_name CombatLayout
extends RefCounted
## Named 4px-grid tokens and combat region bounds for the 480×270 canvas.
## Keep positions here (not scattered literals) so a future resolution change is cheap.

const CANVAS := Vector2i(480, 270)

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
const CARD_SLOT_STEP := 42
const BUFFER_SLOTS := 5
const MAX_HAND := 8

# Region bounds (x, y, w, h) — reserved, no accidental overlap
const HUD := Rect2i(0, 0, 480, 36)
const TERMINAL := Rect2i(8, 44, 136, 218)
const TARGET_AREA := Rect2i(152, 44, 320, 40)
const BOARD := Rect2i(152, 88, 320, 136)
const BUFFER := Rect2i(152, 88, 320, 76)
const HAND := Rect2i(152, 156, 320, 68)
const ACTIONS := Rect2i(296, 248, 176, 16)
const OVERLAY := Rect2i(0, 0, 480, 270)

# HandBoard local Y (relative to BOARD). Hand bottom must stay above ACTIONS.
# 88 + 68 + 68 = 224; ACTIONS at 248 → 24px gap (arc ≤ 3).
const SELECT_Y := 4.0
const HAND_REST_Y := 68.0
const PEEK_RAISE := 32.0
const HAND_BOTTOM_MARGIN := S

# Derived helpers
static func play_left() -> int:
	return TERMINAL.position.x + TERMINAL.size.x + REGION_GAP


static func buffer_slot_span() -> int:
	return CARD.x + CARD_SLOT_STEP * (BUFFER_SLOTS - 1)


static func actions_rect() -> Rect2:
	return Rect2(ACTIONS)


static func board_rect() -> Rect2:
	return Rect2(BOARD)
