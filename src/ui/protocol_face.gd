class_name ProtocolFace
extends Control
## Indexed cartridge. Artwork uses a 40 x 56 grid, type uses display pixels.
static var inks: Array[Color] = [DemoPalette.TRACE, Palette.TEAL.darkened(0.25), Palette.VIOLET, Palette.AMBER]
const ATLAS := preload("res://assets/ui/cards/indexed_card.png")
const RANK_SIZE := 26
var card: CardInstance


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var scale_px := minf(size.x / 48.0, size.y / 68.0)
	var origin := ((size - Vector2(40, 56) * scale_px) / 2).round()
	draw_set_transform(origin, 0, Vector2.ONE * scale_px)
	if (get_parent() as CardView).selected:
		_plate(-2, DemoPalette.TERMINAL_CYAN)
		_plate(-1, DemoPalette.INK)
	draw_texture_rect_region(ATLAS, Rect2(0, -6, 40, 6), Rect2(0, 12, 40, 6), DemoPalette.TERMINAL_GOLD)
	draw_texture_rect_region(ATLAS, Rect2(0, 0, 40, 56), Rect2(0, 18, 40, 56), DemoPalette.CREAM)
	var glyph := Rect2(12 * card.suit, 0, 12, 12)
	draw_texture_rect_region(ATLAS, Rect2(24, 4, 12, 12), glyph, inks[card.suit])
	draw_texture_rect_region(ATLAS, Rect2(8, 20, 24, 24), glyph, inks[card.suit])
	draw_set_transform(Vector2.ZERO)
	var rank: String = CardView.RANKS[(card.rank - 1) % 13]
	draw_string(CardView.FONT_RANK, origin + Vector2(4, 15) * scale_px, rank,
			HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(RANK_SIZE * scale_px / 2), DemoPalette.INK)
	if card.has_effect() or card.salvage:
		var tag := "1 USE" if card.salvage else "MOD"
		if Protocols.BREAKERS.has(card.effect_id):
			tag = "BREAKER"
		draw_rect(Rect2(origin + Vector2(3, 45) * scale_px, Vector2(34, 9) * scale_px), DemoPalette.INK)
		draw_string(CardView.FONT_RANK, origin + Vector2(3, 52) * scale_px, tag,
				HORIZONTAL_ALIGNMENT_CENTER, 34 * scale_px, roundi(6 * scale_px), DemoPalette.CREAM)


func _plate(inset: int, color: Color) -> void:
	var bounds := Rect2(0, 0, 40, 56).grow(-inset)
	draw_rect(bounds.grow_individual(-3, 0, -3, 0), color)
	draw_rect(bounds.grow_individual(-1, -1, -1, -1), color)
	draw_rect(bounds.grow_individual(0, -3, 0, -3), color)


static func corp_ink(server: int) -> Color:
	return [DemoPalette.GOLD, DemoPalette.TEAL, DemoPalette.GREEN, DemoPalette.PINK][server - 1]
