class_name ProtocolFace
extends Control
## Indexed cartridge. Artwork uses a 40 x 56 grid, type uses display pixels.
static var inks: Array[Color] = [DemoPalette.TRACE, Palette.TEAL.darkened(0.25), Palette.VIOLET, Palette.AMBER]
const RANK_SIZE := 26
var card: CardInstance


func _draw() -> void:
	var scale_px := minf(size.x / 48.0, size.y / 68.0)
	var origin := ((size - Vector2(40, 56) * scale_px) / 2).round()
	draw_set_transform(origin, 0, Vector2.ONE * scale_px)
	if (get_parent() as CardView).selected:
		_plate(-2, DemoPalette.TERMINAL_CYAN)
		_plate(-1, DemoPalette.INK)
	for x in [13, 17, 21, 25]:
		draw_rect(Rect2(x, -6, 2, 6), DemoPalette.TERMINAL_GOLD)
	_plate(0, DemoPalette.CREAM)
	_symbol(Vector2(30, 10), 1, scale_px, origin)
	_symbol(Vector2(20, 32), 2, scale_px, origin)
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


func _symbol(center: Vector2, factor: int, unit: float, origin: Vector2) -> void:
	draw_set_transform(origin + center * unit, 0, Vector2.ONE * unit * factor)
	var ink: Color = inks[card.suit]
	match card.suit:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(0,-6), Vector2(5,-6),
				Vector2(1,-1), Vector2(5,-1), Vector2(-4,6), Vector2(-1,1), Vector2(-5,1)]), ink)
		1:
			draw_arc(Vector2.ZERO, 4, 0, TAU, 12, ink, 2)
		2:
			for y in [-4, 1]:
				draw_polyline(PackedVector2Array([Vector2(-5,y+4), Vector2(0,y), Vector2(5,y+4)]), ink, 2)
		3:
			for y in [-5, -1, 3]:
				draw_rect(Rect2(-5, y, 10, 2), ink)


static func corp_ink(server: int) -> Color:
	return [DemoPalette.GOLD, DemoPalette.TEAL, DemoPalette.GREEN, DemoPalette.PINK][server - 1]
