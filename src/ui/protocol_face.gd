class_name ProtocolFace
extends Control
## Distinct silhouettes keep all four channels legible without colour.
const INKS := [DemoPalette.PINK, DemoPalette.TEAL, DemoPalette.INK, DemoPalette.GOLD]
var card: CardInstance


func _draw() -> void:
	var ink: Color = INKS[card.suit]
	var center := size * 0.5
	draw_rect(Rect2(7, 32, size.x - 14, 3), ink)
	draw_set_transform(center - Vector2(0, 7))
	match card.suit:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(4,-18), Vector2(-14,3),
				Vector2(-3,3), Vector2(-6,18), Vector2(14,-4), Vector2(3,-4)]), ink)
		1:
			draw_arc(Vector2.ZERO, 13, 0, TAU, 48, ink, 4, true)
			draw_circle(Vector2.ZERO, 5, ink)
		2:
			for y in [-7, 4]:
				draw_polyline(PackedVector2Array([Vector2(-13,y+6), Vector2(0,y-6), Vector2(13,y+6)]), ink, 4, true)
		3:
			for y in [-11, -2, 7]:
				draw_rect(Rect2(-14, y, 28, 6), ink)
	draw_set_transform(Vector2.ZERO)
	var font := CardView.FONT_RANK
	draw_string(font, Vector2(0, 94), Protocols.NAMES[card.suit].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, DemoPalette.INK)
	if card.has_effect() or card.salvage:
		var tag := "SALVAGE" if card.salvage else "MOD"
		if Protocols.BREAKERS.has(card.effect_id):
			tag = "BREAK"
		draw_rect(Rect2(size.x - 54, 7, 48, 18), DemoPalette.INK)
		draw_string(font, Vector2(size.x - 54, 20), tag, HORIZONTAL_ALIGNMENT_CENTER, 48, 10, DemoPalette.CREAM)


static func corp_ink(server: int) -> Color:
	return [DemoPalette.GOLD, DemoPalette.TEAL, DemoPalette.GREEN, DemoPalette.PINK][server - 1]
