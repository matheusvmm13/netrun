class_name DsUi
extends RefCounted
## Immediate-mode drawing helpers for the 640x360 canvas, plus the click targets drawn this frame.

var canvas: CanvasItem
var hits: Array = []
var hover_id := ""
var mouse := Vector2(-1, -1)
var tip := ""

var body: Font
var small: Font
var head: Font


func _init() -> void:
	body = _font("res://assets/fonts/galmuri9.ttf")
	small = _font("res://assets/fonts/galmuri7.ttf")
	head = _font("res://assets/fonts/galmuri11_bold.ttf")


static func _font(path: String) -> Font:
	var f := (load(path) as FontFile).duplicate() as FontFile
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f


func begin(item: CanvasItem) -> void:
	canvas = item
	hits.clear()
	tip = ""


func rect(r: Rect2, color: Color) -> void:
	canvas.draw_rect(r, color)


func frame(r: Rect2, color: Color) -> void:
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), color)
	canvas.draw_rect(Rect2(Vector2(r.position.x, r.end.y - 1), Vector2(r.size.x, 1)), color)
	canvas.draw_rect(Rect2(r.position, Vector2(1, r.size.y)), color)
	canvas.draw_rect(Rect2(Vector2(r.end.x - 1, r.position.y), Vector2(1, r.size.y)), color)


func panel(r: Rect2, fill := DsPalette.PANEL, edge := DsPalette.GOLD_DARK) -> void:
	rect(r, fill)
	frame(r, edge)
	for corner in [r.position, Vector2(r.end.x - 2, r.position.y), Vector2(r.position.x, r.end.y - 2), r.end - Vector2(2, 2)]:
		rect(Rect2(corner, Vector2(2, 2)), DsPalette.GOLD)


## kind: 0 body (10px), 1 small (8px), 2 heading (12px), 3 big (24px)
func _face(kind: int) -> Array:
	match kind:
		1: return [small, 8]
		2: return [head, 12]
		3: return [head, 24]
	return [body, 10]


func width(s: String, kind := 0) -> float:
	var f := _face(kind)
	return (f[0] as Font).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, f[1]).x


## `pos` is the top-left of the line. align: 0 left, 1 centre on pos.x, 2 right edge at pos.x
func text(pos: Vector2, s: String, color := DsPalette.TEXT, kind := 0, align := 0) -> void:
	var f := _face(kind)
	var x := pos.x
	if align == 1:
		x -= floorf(width(s, kind) / 2.0)
	elif align == 2:
		x -= width(s, kind)
	var font: Font = f[0]
	canvas.draw_string(font, Vector2(floorf(x), floorf(pos.y + font.get_ascent(f[1]))), s, HORIZONTAL_ALIGNMENT_LEFT, -1, f[1], color)


func wrap_lines(s: String, max_width: float, kind := 0) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in s.split(" "):
		var joined := word if line == "" else line + " " + word
		if line != "" and width(joined, kind) > max_width:
			out.append(line)
			line = word
		else:
			line = joined
	if line != "":
		out.append(line)
	return out


func paragraph(pos: Vector2, s: String, max_width: float, color := DsPalette.TEXT, kind := 0, align := 0) -> float:
	var gap := 9.0 if kind == 1 else 11.0
	var y := pos.y
	for line in wrap_lines(s, max_width, kind):
		text(Vector2(pos.x, y), line, color, kind, align)
		y += gap
	return y


func icon(name: String, pos: Vector2, color: Color, scale := 1) -> void:
	var t := DsArt.texture(name)
	canvas.draw_texture_rect(t, Rect2(pos.floor(), t.get_size() * scale), false, color)


func over(r: Rect2) -> bool:
	return r.has_point(mouse)


## Register a click target without drawing it.
func hit(r: Rect2, id: String, arg: Variant = null, why := "", p_tip := "") -> void:
	hits.append({"rect": r, "id": id, "arg": arg, "why": why})
	if p_tip != "" and r.has_point(mouse):
		tip = p_tip


func button(r: Rect2, label: String, id: String, arg: Variant = null, why := "", accent := DsPalette.GOLD, p_tip := "", lit := false) -> void:
	var enabled := why == ""
	var hot := enabled and (over(r) or lit)
	rect(r, DsPalette.RAISED if enabled else DsPalette.PANEL)
	if hot:
		rect(r.grow(-1), DsPalette.alpha(accent, 0.25))
	frame(r, accent if enabled else DsPalette.INACTIVE)
	var kind := 1 if r.size.y < 14 else 0
	text(Vector2(r.get_center().x, r.position.y + floorf((r.size.y - (8 if kind == 1 else 10)) / 2.0) - 1),
		label, DsPalette.TEXT if enabled else DsPalette.INACTIVE, kind, 1)
	hit(r, id, arg, why, p_tip if enabled else why)


func hit_at(pos: Vector2) -> Dictionary:
	for i in range(hits.size() - 1, -1, -1):
		if (hits[i].rect as Rect2).has_point(pos):
			return hits[i]
	return {}


func draw_tip(bounds: Vector2) -> void:
	if tip == "":
		return
	var lines := wrap_lines(tip, 200)
	var w := 0.0
	for line in lines:
		w = maxf(w, width(line))
	var r := Rect2(mouse + Vector2(8, 10), Vector2(w + 10, lines.size() * 11 + 7))
	r.position.x = clampf(r.position.x, 2, bounds.x - r.size.x - 2)
	if r.end.y > bounds.y - 2:
		r.position.y = mouse.y - r.size.y - 6
	panel(r, DsPalette.BG, DsPalette.TEXT)
	for i in lines.size():
		text(r.position + Vector2(5, 3 + i * 11), lines[i])


func card(c: CardInstance, r: Rect2, dim := false) -> void:
	var face := DsPalette.TEXT if not dim else DsPalette.INACTIVE
	rect(r, face)
	frame(r, DsPalette.INK)
	var ink := suit_ink(c.suit)
	var suit_name: String = ["spade", "heart", "diamond", "club"][c.suit]
	text(r.position + Vector2(3, 1), DsCard.rank_text(c.rank), ink, 2)
	if r.size.x >= 36:
		icon(suit_name, r.position + Vector2(3, 17), ink)
		icon(suit_name, r.get_center() - Vector2(10.5, 2), ink, 3)
	else:
		icon(suit_name, r.position + Vector2(r.size.x / 2 - 3.5, r.size.y - 11), ink)
	if DsCard.boosted(c):
		rect(Rect2(r.end - Vector2(10, 10), Vector2(8, 8)), DsPalette.RARE)
		text(r.end - Vector2(6, 11), "+", DsPalette.TEXT, 1, 1)


static func suit_ink(suit: int) -> Color:
	match suit:
		1: return DsPalette.DANGER.darkened(0.15)
		2: return DsPalette.GOLD.darkened(0.45)
		3: return DsPalette.POSITIVE.darkened(0.55)
	return DsPalette.INK


## Suit colour on dark panels.
static func suit_light(suit: int) -> Color:
	return [DsPalette.TEXT, DsPalette.DANGER, DsPalette.GOLD, DsPalette.POSITIVE][suit]


## Protocol colour on dark panels and on card edges.
static func protocol_light(p: int) -> Color:
	return [DsPalette.DANGER, DsPalette.GOLD, DsPalette.PLAYER, DsPalette.RARE][p]


static func protocol_ink(p: int) -> Color:
	return [DsPalette.DANGER.darkened(0.3), DsPalette.GOLD.darkened(0.5), DsPalette.PLAYER.darkened(0.55), DsPalette.RARE.darkened(0.4)][p]


## A Protocol Combat card: big printed number, protocol shape and colour.
func pcard(c: CardInstance, r: Rect2, dim := false) -> void:
	var edge := protocol_light(c.suit)
	var ink := protocol_ink(c.suit)
	var shape: String = DsProtocol.ICONS[c.suit]
	rect(r, DsPalette.MUTED if dim else DsPalette.TEXT)
	rect(Rect2(r.position, Vector2(r.size.x, 4)), edge)
	rect(Rect2(r.position.x, r.end.y - 4, r.size.x, 4), edge)
	frame(r, DsPalette.INK)
	if r.size.y >= 50:
		text(Vector2(r.get_center().x + 1, r.position.y + 5), str(c.rank), ink, 3, 1)
		icon(shape, Vector2(r.get_center().x - 7, r.end.y - 22), ink, 2)
	else:
		text(Vector2(r.get_center().x, r.position.y + 4), str(c.rank), ink, 2, 1)
		icon(shape, Vector2(r.get_center().x - 3, r.end.y - 14), ink)
	if DsProtocol.upgraded(c):
		rect(Rect2(r.end.x - 11, r.position.y + 1, 10, 9), DsPalette.RARE)
		text(Vector2(r.end.x - 6, r.position.y), "+", DsPalette.TEXT, 1, 1)
