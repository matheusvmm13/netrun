class_name NetworkField
extends Control
## Artwork and a second pointer target for Main. Keyboard focus stays on the HUD's Main control.
signal main_requested

const CORE := Vector2(660, 190)
const FRAME := preload("res://assets/bg/network_frame.png")
const GRID := preload("res://assets/bg/network_grid.png")
const FAN := preload("res://assets/bg/network_fan.png")
const CABLE := [
	Vector2(248, 23), Vector2(246, 26), Vector2(243, 29), Vector2(240, 32),
	Vector2(236, 34), Vector2(232, 36), Vector2(228, 37), Vector2(224, 38),
	Vector2(220, 38), Vector2(216, 38), Vector2(212, 37), Vector2(208, 36),
	Vector2(204, 34), Vector2(201, 32),
]
const MAIN_RECT := Rect2(582, 120, 156, 156)
const NODE_CENTERS := [[410, 900], [346, 500, 900], [338, 486, 838, 986]]
const SIDES := [4, 6, 3, 8]

const AUDITOR = preload("res://assets/ui/corporations/night_auditor.png")
const PRISM = preload("res://assets/ui/corporations/prism.png")
const CULTURE = preload("res://assets/ui/corporations/culture.png")
const MIRROR = preload("res://assets/ui/corporations/mirror.png")
const PIXEL_FONT = preload("res://assets/fonts/m5x7.ttf")
const SPRITE_ORIGIN := Vector2(580, 112)
const TARGET_INK := DemoPalette.TARGET_MINT
enum Awareness { IDLE, CURIOUS, HUNTING, LOCKING_ON }

var awareness := Awareness.IDLE
var repeat_cue := ""
var _mirror_time := 0.0
var _break_progress := 0.0
var _culture_phase := 0.0
var _prism_time := 0.0
var _gaze := Vector2.ZERO
var _security_loss := 0
var _sleep_time := 0.0
var server := 1
var main_selected := true
var danger := false
var packets := 0
var links: Array[Vector2] = []
var destination := CORE
var _phase := 0.0
var _environment_time := 0.0
var _trace_heat := 0.0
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
	var slot := 0 if count <= 2 else (2 if count > 3 else 1)
	var centers: Array = NODE_CENTERS[slot]
	for i in mini(nodes.size(), centers.size()):
		nodes[i].place_at(Vector2(centers[i] - nodes[i].size.x * 0.5, 122))


func sync(job: JobState, nodes: Array[DatabaseNode], selected: int, high_trace: bool, trace := 0, combo := -1) -> void:
	var level := job.level
	# Target preview can warn of danger, but only actual Trace changes server awareness.
	if trace >= 75:
		awareness = Awareness.LOCKING_ON
	elif trace >= 40:
		awareness = Awareness.HUNTING
	elif trace >= 15:
		awareness = Awareness.CURIOUS
	else:
		awareness = Awareness.IDLE
	if server != level.index:
		_mirror_time = 0.0
		_culture_phase = 0.0
		_prism_time = 0.0
		_security_loss = 0
	server = level.index
	repeat_cue = _adaptive_cue(job, combo)
	if not level.cleared:
		_break_progress = 0.0
	main_selected = level.selected_target == TargetNode.MAIN_ID
	danger = high_trace
	_trace_heat = smoothstep(40.0, float(RigRules.LIMIT), float(trace))
	packets = selected
	destination = CORE
	links.clear()
	for node in nodes:
		if node.visible and not node.is_offline() and not node.is_locked():
			var socket: Vector2 = node.position + node.get_node("Art").get_rect().get_center()
			links.append(socket)
			if level.selected_target == node.target_uid:
				destination = socket
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not Juice.on():
		return
	var old_tick := int(_environment_time * 12.0)
	_environment_time = fmod(_environment_time + delta, 6.0)
	if int(_environment_time * 12.0) != old_tick:
		queue_redraw()
	if server == 1 and awareness == Awareness.IDLE:
		var old_step := _sleep_step()
		_sleep_time = fmod(_sleep_time + delta, 2.4)
		if _sleep_step() != old_step:
			queue_redraw()
	if server == 2:
		var old_step := _prism_step()
		var old_gaze := _gaze
		_prism_time = fmod(_prism_time + delta, 2.4)
		_gaze = _pupil_offset(get_local_mouse_position())
		if old_step != _prism_step() or old_gaze != _gaze:
			queue_redraw()
	if server == 3:
		# Fluid moves in whole source pixels. The chamber and glass stay fixed.
		var old_row := int(_culture_phase)
		_culture_phase = fmod(_culture_phase + delta * (8.0 + awareness * 4.0), 36.0)
		if int(_culture_phase) != old_row:
			queue_redraw()
	if server == 4:
		var step := int(_mirror_time * 12)
		_mirror_time = fmod(_mirror_time + delta, 3.0)
		if step != int(_mirror_time * 12):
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
	_draw_environment()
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
		if _three_nodes and absf(socket.x - CORE.x) > 260.0:
			# Pass above the inner node, including its selection brackets.
			path = PackedVector2Array([CORE, Vector2(CORE.x + signf(socket.x - CORE.x) * 74.0, 116), Vector2(socket.x, 116), socket - Vector2(0, 32)])
		draw_polyline(path, DemoPalette.with_alpha(ink, 0.12 if active else 0.055), 6.0, true)
		draw_polyline(path, DemoPalette.with_alpha(ink, 0.95 if active else 0.38), 1.4, true)
		if active and packets > 0:
			var t := (_phase if Juice.on() else 0.7) * (path.size() - 1)
			var segment := int(t)
			draw_circle(path[segment].lerp(path[segment + 1], t - segment), 3, ink)
	if server == 1:
		_draw_auditor()
		_draw_target()
	elif server == 2:
		_draw_prism()
		_draw_target()
	elif server == 3:
		_draw_culture()
		_draw_target()
	elif server == 4:
		_draw_mirror()
		if _break_progress == 0.0:
			_draw_target()
	else:
		_draw_core(corp, accent)


func _sleep_step() -> int:
	return roundi(1.0 - cos(TAU * _sleep_time / 2.4)) if Juice.on() else 0


func _draw_auditor() -> void:
	var home := SPRITE_ORIGIN
	var frame := Rect2(80 * awareness, 0, 80, 68)
	# Move the sleeping head on whole source pixels. The ledger stays planted.
	var lift := _sleep_step() if awareness == Awareness.IDLE else 0
	if lift > 0:
		draw_texture_rect_region(AUDITOR, Rect2(home + Vector2(0, 84), Vector2(160, 52)), Rect2(0, 42, 80, 26))
		draw_texture_rect_region(AUDITOR, Rect2(home - Vector2(0, 2 * lift), Vector2(160, 84 + 2 * lift)), Rect2(0, 0, 80, 42 + lift))
	else:
		draw_texture_rect_region(AUDITOR, Rect2(home, Vector2(160, 136)), frame)


func _pupil_offset(pointer: Vector2) -> Vector2:
	if awareness != Awareness.HUNTING or not Juice.on():
		return Vector2.ZERO
	var delta := pointer - (SPRITE_ORIGIN + Vector2(80, 66))
	return (delta / 72.0).limit_length(3.0).round() * 2.0


func _prism_step() -> int:
	if not Juice.on():
		return 0
	match awareness:
		Awareness.IDLE:
			return roundi(2.0 - 2.0 * cos(TAU * _prism_time / 2.4))
		Awareness.CURIOUS:
			return int(_prism_time >= 1.2)
		Awareness.LOCKING_ON:
			return 5 - int(fmod(_prism_time, 1.2) * 5.0)
	return 0


func show_security_loss(loss: int) -> void:
	if server in [2, 3, 4]:
		_security_loss = loss
		queue_redraw()


# The adaptive rule reduces the base multiplier once, even on subsequent repeats.
static func _adaptive_cue(job: JobState, combo: int) -> String:
	var level := job.level
	if level.rule != &"aegis_adaptive" or combo < 0 or not level.used_combos.has(combo):
		return ""
	var base := ScriptUpgrades.base_mult(job, combo)
	if base <= 1:
		return ""
	return "%s   /   BASE MULT %d -> %d" % [Protocols.SCRIPTS[combo].to_upper(), base, base - 1]


func break_mirror(progress: float) -> void:
	_break_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func _draw_mirror() -> void:
	var frame := Rect2(80 * awareness, 0, 80, 68)
	var center := SPRITE_ORIGIN + Vector2(80, 66)
	if _break_progress > 0.0:
		_draw_shards(frame, center)
		return
	var moving := Juice.on()
	var tick := int(_mirror_time * 12) if moving else 0
	if awareness == Awareness.IDLE and tick in [30, 31]:
		frame.position.x = 80
	var tilt := 0.0
	if awareness == Awareness.CURIOUS and moving:
		tilt = roundf(sin(_mirror_time * TAU / 3.0) * 2.0) * 0.035
	draw_set_transform(center, tilt)
	draw_texture_rect_region(MIRROR, Rect2(-80, -66, 160, 136), frame)
	if awareness == Awareness.LOCKING_ON and tick % 9 == 4:
		var row := 15 + tick
		draw_texture_rect_region(MIRROR, Rect2(-72, row * 2 - 66, 160, 6), Rect2(240, row, 80, 3))
	if not repeat_cue.is_empty():
		var mouth_y: int = [48, 46, 44, 43][awareness] * 2 - 66
		for side in [-1, 1]:
			for j in 4:
				draw_rect(Rect2(side * (2 + 4 * j) - 2, mouth_y - j * 2, 4, 2), DemoPalette.INK)
	draw_set_transform(Vector2.ZERO)
	if _security_loss > 0:
		draw_string(PIXEL_FONT, Vector2(450, 82), "-%d CRED" % _security_loss + ("S" if _security_loss > 1 else ""),
			HORIZONTAL_ALIGNMENT_CENTER, 420, 32, DemoPalette.TRACE_STRIPE)
		if moving:
			for i in _security_loss:
				var pos := center + Vector2((i - 1) * 26, 55 - int(_mirror_time * 160 + i * 17) % 54)
				draw_rect(Rect2(pos, Vector2(6, 8)), DemoPalette.TERMINAL_GOLD)
	elif not repeat_cue.is_empty():
		draw_string(PIXEL_FONT, Vector2(450, 84), repeat_cue, HORIZONTAL_ALIGNMENT_CENTER,
			420, 32, DemoPalette.TERMINAL_GOLD)


func _draw_shards(frame: Rect2, center: Vector2) -> void:
	var t := minf(1.0, _break_progress * 1.65)
	if t < 1.0 and Juice.on():
		for y in range(0, 68, 8):
			for x in range(0, 80, 8):
				var tile := Rect2(x, y, 8, mini(8, 68 - y))
				var offset := tile.position * 2 - Vector2(80, 66)
				var drift := offset * 0.65 + Vector2(sin(x + y), cos(x - y)) * 14
				var pos := center + offset + (drift * t + Vector2(0, 30 * t * t)).round()
				tile.position += frame.position
				draw_texture_rect_region(MIRROR, Rect2(pos, tile.size * 2), tile, DemoPalette.with_alpha(DemoPalette.MOD_ID, 1 - t))
	if t >= 1.0 and (_break_progress < 0.8 or _break_progress > 0.94):
		draw_rect(Rect2(center - Vector2(5, 9), Vector2(10, 18)), TARGET_INK)


func _draw_culture() -> void:
	var frame := Rect2(80 * awareness, 0, 80, 68)
	draw_texture_rect_region(CULTURE, Rect2(SPRITE_ORIGIN, Vector2(160, 136)), frame)
	if not Juice.on():
		return
	if _security_loss > 0:
		# Security affects the upcoming refill, not a card already in hand.
		var banner := SPRITE_ORIGIN + Vector2(32, 50)
		draw_rect(Rect2(banner, Vector2(96, 34)), DemoPalette.BADGE_STRIP)
		draw_string(PIXEL_FONT, banner + Vector2(0, 24), "DRAW -%d" % _security_loss,
			HORIZONTAL_ALIGNMENT_CENTER, 96, 32, DemoPalette.TRACE_STRIPE)
		return
	for i in range(3 + awareness):
		var row := 50 - (int(_culture_phase) + i * 13) % 36
		var x := 29 if i % 2 == 0 else 49
		var drift := (row / 4 + i) % 3
		var pos := SPRITE_ORIGIN + 2 * Vector2(x + drift, row)
		draw_rect(Rect2(pos, Vector2(2, 2)), DemoPalette.RIG_LIGHT)
		if i % 3 == 0:
			draw_rect(Rect2(pos + Vector2(2, 2), Vector2(2, 2)), DemoPalette.TEAL)


func _draw_prism() -> void:
	var center := SPRITE_ORIGIN + Vector2(80, 66)
	var step := _prism_step()
	var frame := Rect2(80 * awareness, 0, 80, 68)
	draw_texture_rect_region(PRISM, Rect2(SPRITE_ORIGIN, Vector2(160, 136)), frame)
	if _security_loss > 0 and Juice.on():
		draw_rect(Rect2(center - Vector2(32, 16), Vector2(64, 32)), DemoPalette.BADGE_STRIP)
		draw_rect(Rect2(center - Vector2(24, 10), Vector2(14, 20)), DemoPalette.CREAM)
		draw_rect(Rect2(center - Vector2(22, 8), Vector2(10, 4)), DemoPalette.TRACE)
		draw_string(PIXEL_FONT, center + Vector2(-4, 8), "-%d" % _security_loss,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 32, DemoPalette.TRACE_STRIPE)
		return
	if not Juice.on():
		return
	match awareness:
		Awareness.IDLE:
			draw_rect(Rect2(center - Vector2(32, 0), Vector2(66, 2)),
				TARGET_INK.lerp(DemoPalette.RIG_LIGHT, step * 0.25))
		Awareness.CURIOUS:
			if step == 1:
				# Slide the nine-pixel lens within the open slit.
				draw_rect(Rect2(center + Vector2(-24, -8), Vector2(18, 18)), TARGET_INK)
				draw_texture_rect_region(PRISM, Rect2(center + Vector2(8, -8), Vector2(18, 18)),
					Rect2(108, 29, 9, 9))
		Awareness.HUNTING:
			draw_rect(Rect2(center - Vector2(4, 4), Vector2(8, 8)), DemoPalette.SERVER_SHADOW)
			draw_rect(Rect2(center - Vector2(4, 4) + _gaze, Vector2(8, 8)), DemoPalette.SERVER_EYE)
		Awareness.LOCKING_ON:
			for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var dot: Vector2 = center + axis * (14 + step * 2)
				draw_rect(Rect2(dot - Vector2.ONE, Vector2(4, 4)), DemoPalette.CREAM)


func _draw_target() -> void:
	var home := SPRITE_ORIGIN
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


# The frame and its two cutouts share a 640 x 142 source grid, drawn at 2x.
func _draw_environment() -> void:
	draw_texture_rect(FRAME, Rect2(0, 0, 1280, 284), false)
	var ink := DemoPalette.SERVER_IDLE.lerp(DemoPalette.SERVER_ALERT, _trace_heat)
	draw_texture_rect(GRID, Rect2(230, 104, 820, 180), false, ink)
	var tick := int(_environment_time * 12.0) if Juice.on() else 0
	var rotor := Rect2((tick % 12) * 32, 0, 32, 32)
	draw_texture_rect_region(FAN, Rect2(98, 12, 64, 64), rotor)
	draw_texture_rect_region(FAN, Rect2(1118, 12, 64, 64), rotor, DemoPalette.with_alpha(DemoPalette.MOD_ID, 0.21))
	if Juice.on():
		# Alternate the two upper cable runs, leaving a quiet beat between pulses.
		var step := tick % 36
		for tail in 3:
			var index := step - tail
			if index < 0 or index >= CABLE.size():
				continue
			var point: Vector2 = CABLE[index]
			if tick >= 36:
				point.x = 640 - point.x
			var light := DemoPalette.SERVER_LED_PINK if tick >= 36 else DemoPalette.SERVER_LED_CYAN
			light.a = 0.78 - tail * 0.24
			draw_rect(Rect2(point * 2 - Vector2(2, 2), Vector2(4, 4)), light)
