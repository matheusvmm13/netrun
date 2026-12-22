class_name NetworkField
extends Control
## Artwork and a second pointer target for Main. Keyboard focus stays on the HUD's Main control.
signal main_requested

const CORE := Vector2(660, 190)
const MAIN_RECT := Rect2(582, 120, 156, 156)
const NODE_CENTERS := [[410, 900], [346, 500, 900]]
const SIDES := [4, 6, 3, 8]

const AUDITOR = preload("res://assets/ui/corporations/night_auditor.png")
const PIXEL_FONT = preload("res://assets/fonts/m5x7.ttf")
const AUDITOR_ORIGIN := Vector2(580, 112)
const TARGET_INK := Color("50efc7")
enum Awareness { IDLE, CURIOUS, HUNTING, LOCKING_ON }

var awareness := Awareness.IDLE
var _sleep_time := 0.0
var server := 1
var main_selected := true
var danger := false
var packets := 0
var links: Array[Vector2] = []
var destination := CORE
var _phase := 0.0
var _three_nodes := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var hit := Button.new()
	hit.name = "MainTarget"
	hit.position = MAIN_RECT.position
	hit.size = MAIN_RECT.size
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.tooltip_text = "Target Main"
	for state in [&"normal", &"hover", &"pressed", &"focus"]:
		hit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	hit.pressed.connect(main_requested.emit)
	add_child(hit)


func place_nodes(nodes: Array[DatabaseNode], count: int) -> void:
	_three_nodes = count > 2
	var centers: Array = NODE_CENTERS[1 if _three_nodes else 0]
	for i in mini(nodes.size(), centers.size()):
		nodes[i].place_at(Vector2(centers[i] - nodes[i].size.x * 0.5, 122))


func sync(level: LevelState, nodes: Array[DatabaseNode], selected: int, high_trace: bool, trace := 0) -> void:
	# Target preview can warn of danger, but only banked Trace wakes the auditor.
	if trace >= 75:
		awareness = Awareness.LOCKING_ON
	elif trace >= 40:
		awareness = Awareness.HUNTING
	elif trace >= 15:
		awareness = Awareness.CURIOUS
	else:
		awareness = Awareness.IDLE
	server = level.index
	main_selected = level.selected_target == TargetNode.MAIN_ID
	danger = high_trace
	packets = selected
	destination = CORE
	links.clear()
	for node in nodes:
		if node.visible and not node.is_offline():
			var socket: Vector2 = node.position + node.get_node("Art").get_rect().get_center()
			links.append(socket)
			if level.selected_target == node.target_uid:
				destination = socket
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not Juice.on():
		return
	if server == 1 and awareness == Awareness.IDLE:
		var old_step := _sleep_step()
		_sleep_time = fmod(_sleep_time + delta, 2.4)
		if _sleep_step() != old_step:
			queue_redraw()
	if packets == 0:
		return
	_phase = fmod(_phase + delta * 0.55, 1.0)
	queue_redraw()


func _draw() -> void:
	var signal_ink := DemoPalette.TEAL.lightened(0.25)
	var warning := DemoPalette.PINK.lightened(0.14)
	var accent := warning if danger else signal_ink
	var corp := ProtocolFace.corp_ink(server).lightened(0.18)
	# Receding lanes behind the cards. Leave the side panels and Trace text clear.
	draw_rect(Rect2(Vector2.ZERO, size), DemoPalette.NAVY_0.darkened(0.34))
	var horizon := Vector2(CORE.x, 244)
	for i in range(-10, 11):
		var ray := Vector2(i * 125, 480)
		draw_line(horizon + ray * 0.08, horizon + ray, DemoPalette.with_alpha(accent, 0.075), 1.0, true)
	for i in 12:
		var y := 282.0 + 3.6 * i * i
		draw_line(Vector2(0, y), Vector2(size.x, y), DemoPalette.with_alpha(accent, 0.065), 1.0)
	for socket in links:
		var active := destination == socket
		var ink := accent if active else DemoPalette.TEAL
		var end := socket + Vector2(signf(CORE.x - socket.x) * 36, 0)
		var path := PackedVector2Array([CORE, end])
		if _three_nodes and socket.x < 400:
			# Pass above the inner node, including its selection brackets.
			path = PackedVector2Array([CORE, Vector2(586, 116), Vector2(socket.x, 116), socket - Vector2(0, 32)])
		draw_polyline(path, DemoPalette.with_alpha(ink, 0.12 if active else 0.055), 6.0, true)
		draw_polyline(path, DemoPalette.with_alpha(ink, 0.95 if active else 0.38), 1.4, true)
		if active and packets > 0:
			var t := (_phase if Juice.on() else 0.7) * (path.size() - 1)
			var segment := int(t)
			draw_circle(path[segment].lerp(path[segment + 1], t - segment), 3, ink)
	if server == 1:
		_draw_auditor()
	else:
		_draw_core(corp, accent)


func _sleep_step() -> int:
	return roundi(1.0 - cos(TAU * _sleep_time / 2.4)) if Juice.on() else 0


func _draw_auditor() -> void:
	var home := AUDITOR_ORIGIN
	var frame := Rect2(80 * awareness, 0, 80, 68)
	# Move the sleeping head on whole source pixels. The ledger stays planted.
	var lift := _sleep_step() if awareness == Awareness.IDLE else 0
	if lift > 0:
		draw_texture_rect_region(AUDITOR, Rect2(home + Vector2(0, 84), Vector2(160, 52)), Rect2(0, 42, 80, 26))
		draw_texture_rect_region(AUDITOR, Rect2(home - Vector2(0, 2 * lift), Vector2(160, 84 + 2 * lift)), Rect2(0, 0, 80, 42 + lift))
	else:
		draw_texture_rect_region(AUDITOR, Rect2(home, Vector2(160, 136)), frame)
	if main_selected:
		for x in [0, 156]:
			for y in [0, 132]:
				draw_rect(Rect2(home + Vector2(0 if x == 0 else 140, y), Vector2(20, 4)), TARGET_INK)
				draw_rect(Rect2(home + Vector2(x, 0 if y == 0 else 116), Vector2(4, 20)), TARGET_INK)
	draw_string(PIXEL_FONT, home + Vector2(0, 160), "> MAIN <" if main_selected else "MAIN",
		HORIZONTAL_ALIGNMENT_CENTER, 160, 32, TARGET_INK if main_selected else DemoPalette.CREAM)


func _draw_core(corp: Color, accent: Color) -> void:
	var edge := accent if main_selected else corp
	for i in range(7, 0, -1):
		draw_circle(CORE, 32 + 6 * i, DemoPalette.with_alpha(edge, 0.026))
	var sides: int = SIDES[server - 1]
	var top := CORE - Vector2(0, 51)
	var bottom := CORE + Vector2(0, 51)
	var equator := PackedVector2Array()
	for i in sides:
		var angle := TAU * i / sides + 0.28
		equator.append(CORE + Vector2(53 * cos(angle), 19 * sin(angle)))
	for i in sides:
		var a := equator[i]
		var b := equator[(i + 1) % sides]
		draw_colored_polygon(PackedVector2Array([top, a, b]), DemoPalette.with_alpha(corp, 0.10 + 0.045 * (i % 3)))
		draw_colored_polygon(PackedVector2Array([bottom, a, b]), DemoPalette.with_alpha(edge, 0.09))
		draw_polyline(PackedVector2Array([top, a, bottom]), DemoPalette.with_alpha(edge, 0.78 if a.y >= CORE.y else 0.38), 1.6, true)
		draw_line(a, b, DemoPalette.with_alpha(corp, 0.75), 1.2, true)
	var radius := 11.0 + 4.0 * sin(TAU * _phase) if packets > 0 and main_selected and Juice.on() else 11.0
	draw_circle(CORE, radius, DemoPalette.with_alpha(edge, 0.28))
	if packets == 0:
		draw_circle(CORE, 5, DemoPalette.TEXT)
	if main_selected:
		for i in 4:
			var start := PI * 0.5 * i - 0.28
			draw_arc(CORE, 60, start, start + 0.56, 16, edge, 2.0, true)
	if packets > 0:
		for i in packets:
			draw_circle(CORE + Vector2((i - (packets - 1) * 0.5) * 10, 0), 2.6, accent)
	draw_string(CardView.FONT_RANK, Vector2(MAIN_RECT.position.x, 272),
		"MAIN   /   TARGETED" if main_selected else "MAIN", HORIZONTAL_ALIGNMENT_CENTER, MAIN_RECT.size.x, 13, edge)
