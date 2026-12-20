class_name ProtocolFace
extends Control
## Distinct silhouettes keep all four channels legible without colour.
static var inks: Array[Color] = [
	DemoPalette.PINK.lightened(0.25), DemoPalette.TEAL.lightened(0.28),
	DemoPalette.TEXT_DIM.lightened(0.52), DemoPalette.GOLD.lightened(0.28)
]
var card: CardInstance


func panel_style(selected: bool) -> StyleBoxFlat:
	var ink := inks[card.suit]
	var style := StyleBoxFlat.new()
	style.bg_color = DemoPalette.NAVY_1.lerp(ink, 0.18 if selected else 0.055)
	style.border_color = DemoPalette.TEXT if selected else ink.darkened(0.26)
	style.set_border_width_all(3 if selected else 1)
	style.set_corner_radius_all(7)
	style.shadow_color = DemoPalette.with_alpha(ink, 0.23 if selected else 0.08)
	style.shadow_size = 8 if selected else 3
	return style


func _draw() -> void:
	var ink: Color = inks[card.suit]
	var center := size * 0.5
	draw_rect(Rect2(9, 33, size.x - 18, 1), DemoPalette.with_alpha(ink, 0.65))
	draw_rect(Rect2(9, 32, 13, 3), ink)
	draw_rect(Rect2(9, 103, size.x - 18, 1), DemoPalette.with_alpha(ink, 0.3))
	draw_circle(center - Vector2(0, 7), 23, DemoPalette.with_alpha(ink, 0.075))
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
	draw_string(font, Vector2(0, 94), Protocols.NAMES[card.suit].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, ink)
	if card.has_effect() or card.salvage:
		var tag := "SALVAGE" if card.salvage else "MOD"
		if Protocols.BREAKERS.has(card.effect_id):
			tag = "BREAKER"
		draw_rect(Rect2(size.x - 58, 8, 48, 18), ink)
		draw_string(font, Vector2(size.x - 58, 21), tag, HORIZONTAL_ALIGNMENT_CENTER, 48, 10, DemoPalette.INK)


static func corp_ink(server: int) -> Color:
	return [DemoPalette.GOLD, DemoPalette.TEAL, DemoPalette.GREEN, DemoPalette.PINK][server - 1]
