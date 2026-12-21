@tool
extends Button
## Keep native Button input, accessibility and navigation. Draw the icon and
## counter separately so changing digits never shifts the command label.

const FACE = preload("res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf")
const RUN_ICON := ["11001100", "01100110", "00110011", "01100110", "11001100"]
const DISCARD_ICON := ["1111111", "1000001", "1010101", "1001001", "1010101", "1000001", "1111111"]
const LOCK_ICON := ["0011100", "0100010", "0100010", "1111111", "1110111", "1110111", "1111111"]

@export var is_run := false
var counter := ""
var recovered := false


func _ready() -> void:
	# Leave text populated for screen readers. Custom ink handles every state.
	var clear := DemoPalette.with_alpha(DemoPalette.TEXT, 0.0)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["", "hover_", "pressed_", "hover_pressed_", "disabled_", "focus_"]:
		add_theme_color_override("font_" + state + "color", clear)
	for changed in [
		mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up
	]:
		changed.connect(queue_redraw)


func present(remaining: int, total: int, run_only := false) -> void:
	recovered = run_only
	counter = "%d/%d" % [remaining, total]
	text = (
		"ONE USE   /   RUN ONLY" if recovered else (">> RUN " if is_run else "DISCARD ") + counter
	)
	queue_redraw()


func _draw() -> void:
	var accent := DemoPalette.TERMINAL_GREEN if is_run else DemoPalette.TERMINAL_GOLD
	var down := not disabled and is_pressed()
	var active := not disabled and (is_hovered() or has_focus() or down)
	var ink := DemoPalette.NAVY_0 if active else accent
	var plate := DemoPalette.NAVY_1
	if disabled:
		ink = DemoPalette.TEXT_DIM
	elif active:
		plate = accent.darkened(0.12) if down else accent
	elif is_run:
		plate = plate.lerp(accent, 0.06)
	var shift := Vector2.DOWN * 2 if down and Juice.on() else Vector2.ZERO
	draw_set_transform(shift)
	var width := roundi(size.x)
	var height := roundi(size.y) - int(shift.y)
	# Square pixel steps at the four corners.
	draw_rect(Rect2(2, 0, width - 4, height), plate)
	draw_rect(Rect2(0, 2, width, height - 4), plate)
	if not active:
		_brackets(width, height, ink, 3, 8)
	elif has_focus():
		_brackets(width, height, DemoPalette.CREAM, 0, 6)
	var glyph := RUN_ICON if is_run else DISCARD_ICON
	if recovered:
		glyph = LOCK_ICON
	var top := floori(height * 0.5) - glyph.size()
	for y in glyph.size():
		var bits: String = glyph[y]
		for x in bits.length():
			if bits[x] == "1":
				draw_rect(Rect2(16 + x * 2, top + y * 2, 2, 2), ink)
	var caption := "RUN" if is_run else "DISCARD"
	var pixels := 14 if recovered else 18
	if recovered:
		caption = "ONE USE / RUN ONLY"
	var baseline := roundi((height + FACE.get_ascent(pixels) - FACE.get_descent(pixels)) * 0.5)
	draw_string(
		FACE, Vector2(40, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, width - 52, pixels, ink
	)
	if not recovered:
		draw_string(
			FACE,
			Vector2(width - 76, baseline),
			counter,
			HORIZONTAL_ALIGNMENT_RIGHT,
			60,
			pixels,
			ink
		)


func _brackets(w: int, h: int, color: Color, inset: int, arm: int) -> void:
	for x: int in [inset, w - inset - 2]:
		var start := x if x == inset else x + 2 - arm
		draw_rect(Rect2(start, inset, arm, 2), color)
		draw_rect(Rect2(start, h - inset - 2, arm, 2), color)
		if inset == 0:
			draw_rect(Rect2(x, 0, 2, arm), color)
			draw_rect(Rect2(x, h - arm, 2, arm), color)
		else:
			draw_rect(Rect2(x, inset, 2, h - 2 * inset), color)
