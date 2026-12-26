class_name ProtocolFace
extends Control
## Indexed cartridge. Artwork uses a 40 x 56 grid, type uses display pixels.
static var inks: Array[Color] = [DemoPalette.TRACE, Palette.TEAL.darkened(0.25), Palette.VIOLET, Palette.AMBER]
const ATLAS := preload("res://assets/ui/cards/indexed_card.png")
enum Badge { BREAKER, MODIFIER, SINGLE_USE }
const BADGES := preload("res://assets/ui/cards/badges.png")
const BADGE_COLORS := [DemoPalette.BADGE_BREAKER, DemoPalette.BADGE_MODIFIER, DemoPalette.BADGE_SINGLE_USE]
const RANK_SIZE := 26
## Protocol inks for dark panels.
static var bright_inks: Array[Color] = [DemoPalette.TERMINAL_ALERT, DemoPalette.TARGET_MINT, DemoPalette.TERMINAL_CYAN, DemoPalette.TERMINAL_GOLD]
var card: CardInstance
## The protocol this card would make stronger if it joined the selected cards, or -1.
var boost := -1:
	set(value):
		if boost != value:
			boost = value
			queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var scale_px := minf(size.x / 48.0, size.y / 68.0)
	var origin := ((size - Vector2(40, 56) * scale_px) / 2).round()
	draw_set_transform(origin, 0, Vector2.ONE * scale_px)
	if (get_parent() as CardView).selected:
		_plate(-2, DemoPalette.TERMINAL_CYAN)
		_plate(-1, DemoPalette.INK)
	elif boost >= 0:
		_plate(-3, bright_inks[boost])
		_plate(-1, DemoPalette.INK)
	draw_texture_rect_region(ATLAS, Rect2(0, -6, 40, 6), Rect2(0, 12, 40, 6), DemoPalette.TERMINAL_GOLD)
	draw_texture_rect_region(ATLAS, Rect2(0, 0, 40, 56), Rect2(0, 18, 40, 56), DemoPalette.CREAM)
	var glyph := Rect2(12 * card.suit, 0, 12, 12)
	draw_texture_rect_region(ATLAS, Rect2(24, 4, 12, 12), glyph, inks[card.suit])
	var marks := badges_for(card)
	if not marks.is_empty():
		_draw_badges(marks)
	draw_texture_rect_region(ATLAS, Rect2(8, 20 if marks.is_empty() else 29, 24, 24), glyph, inks[card.suit])
	draw_set_transform(Vector2.ZERO)
	var rank: String = CardView.RANKS[(card.rank - 1) % 13]
	draw_string(CardView.FONT_RANK, origin + Vector2(4, 15) * scale_px, rank,
			HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(RANK_SIZE * scale_px / 2), DemoPalette.INK)


func _plate(inset: int, color: Color) -> void:
	var bounds := Rect2(0, 0, 40, 56).grow(-inset)
	draw_rect(bounds.grow_individual(-3, 0, -3, 0), color)
	draw_rect(bounds.grow_individual(-1, -1, -1, -1), color)
	draw_rect(bounds.grow_individual(0, -3, 0, -3), color)


static func corp_ink(server: int) -> Color:
	return [DemoPalette.GOLD, DemoPalette.TEAL, DemoPalette.GREEN, DemoPalette.PINK][server - 1]


static func badges_for(instance: CardInstance) -> Array[Badge]:
	var marks: Array[Badge] = []
	if instance.has_effect():
		marks.append(Badge.BREAKER if instance.effect_id == &"breaker" else Badge.MODIFIER)
	if instance.salvage:
		marks.append(Badge.SINGLE_USE)
	return marks


func _draw_badges(marks: Array[Badge]) -> void:
	# The strip ends at the midpoint of the 56-pixel body, visible in the resting hand.
	draw_rect(Rect2(0, 18, 40, 10), DemoPalette.BADGE_STRIP)
	for index in marks.size():
		var mark := marks[index]
		var center := 20 if marks.size() == 1 else 10 + 20 * index
		var dest := Rect2(center - 4.5, 18.5, 9, 9)
		draw_texture_rect_region(BADGES, dest, Rect2(9 * mark, 0, 9, 9), BADGE_COLORS[mark])
	if marks.size() == 2:
		draw_rect(Rect2(19.5, 19.5, 1, 7), DemoPalette.BADGE_DIVIDER)
