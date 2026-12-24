class_name NetworkMap
extends Control
## Preview only. RunFlow sends the selected link to the engine on confirmation.

signal chosen(id: String)
signal back

const TITLE := preload("res://assets/fonts/space_grotesk_bold.ttf")
const MONO := preload("res://assets/fonts/jetbrains_mono_regular.ttf")
const ACCENTS := {NetworkRoutes.MARKET: DemoPalette.GOLD, NetworkRoutes.GHOST: DemoPalette.TEAL, NetworkRoutes.CACHE: DemoPalette.PINK}
const ORIGIN := Vector2(130, 258)
const STEP := Vector2(340, 0)
const OFFSET := 90

var _job: JobState
var _haul: int
var _fork: int
var _selected: int
var _progress := 0.0
var _options: Array[Button] = []
var _nodes: Array[Button] = []
var _confirm: Button
var _back: Button


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i in 2:
		var choice := _button(Rect2(60 + i * 590, 464, 570, 96), 20)
		choice.pressed.connect(_select.bind(i))
		_options.append(choice)
		# Pointer shortcut on the diagram. Keyboard users have the same two choices below.
		var node := _button(Rect2(0, 0, 164, 74), 14)
		node.focus_mode = FOCUS_NONE
		for state in ["normal", "pressed", "hover", "disabled"]:
			node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		node.pressed.connect(_select.bind(i))
		_nodes.append(node)
	_back = _button(Rect2(60, 610, 190, 56), 17)
	_back.text = "BACK TO RESULTS"
	_back.pressed.connect(back.emit)
	_style(_back, DemoPalette.TEXT_DIM, false)
	_confirm = _button(Rect2(902, 610, 318, 56), 19)
	_confirm.pressed.connect(func() -> void: chosen.emit(_id(_selected)))


func _button(bounds: Rect2, font_size: int) -> Button:
	var button := Button.new()
	button.position = bounds.position
	button.size = bounds.size
	button.add_theme_font_override("font", TITLE)
	button.add_theme_font_size_override("font_size", font_size)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	add_child(button)
	return button


func _style(button: Button, ink: Color, active: bool) -> void:
	var plate := StyleBoxFlat.new()
	plate.set_corner_radius_all(6)
	plate.bg_color = DemoPalette.NAVY_1.lightened(0.045) if active else DemoPalette.NAVY_1
	plate.set_border_width_all(2 if active else 1)
	plate.border_color = ink if active else DemoPalette.BORDER
	var hover := plate.duplicate() as StyleBoxFlat
	hover.border_color = ink
	hover.bg_color = DemoPalette.NAVY_2
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_expand_margin_all(4)
	focus.set_corner_radius_all(8)
	focus.set_border_width_all(2)
	focus.border_color = DemoPalette.CREAM
	button.add_theme_stylebox_override("normal", plate)
	button.add_theme_stylebox_override("disabled", plate)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_focus_color", ink if active else DemoPalette.CREAM)
	for state in ["hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, hover)
		button.add_theme_color_override("font_" + state + "_color", DemoPalette.CREAM)
	button.add_theme_color_override("font_color", ink if active else DemoPalette.TEXT)
	button.add_theme_color_override("font_disabled_color", DemoPalette.TEXT_DIM)


func open(job: JobState, haul: int) -> void:
	_job = job
	_haul = haul
	_fork = job.level_number - 1
	for i in 2:
		var id := _id(i)
		var locked := not NetworkRoutes.available(job, id)
		_nodes[i].position = _junction(_fork, i) - Vector2(82, 52 if i == 0 else 24)
		_nodes[i].disabled = locked
		_nodes[i].mouse_default_cursor_shape = CURSOR_ARROW if locked else CURSOR_POINTING_HAND
		_options[i].disabled = locked
		_options[i].mouse_default_cursor_shape = CURSOR_ARROW if locked else CURSOR_POINTING_HAND
	show()
	_select(0)


func _id(index: int) -> String:
	return NetworkRoutes.FORKS[_fork][index]


func _effect(id: String) -> String:
	var after := _job.trace + NetworkRoutes.trace_delta(_job, id)
	match id:
		NetworkRoutes.MARKET:
			var bonus := NetworkRoutes.credit_bonus(_job)
			return "+%d %s    /    Wallet %d to %d" % [bonus, "Cred" if bonus == 1 else "Creds", _job.creds, _job.creds + bonus]
		NetworkRoutes.GHOST:
			return "Cool up to %d    /    Trace %d to %d" % [NetworkRoutes.cooling(_job), _job.trace, after]
	if after >= RigRules.LIMIT:
		return "Locked    /    +%d Trace would end the job" % NetworkRoutes.trace_delta(_job, id)
	return "Pick 1 of %d special cards    /    Trace %d to %d" % [NetworkRoutes.OFFER_SIZE, _job.trace, after]


func _select(index: int) -> void:
	if _options[index].disabled:
		return
	_selected = index
	_progress = 0.0
	for i in 2:
		_options[i].text = ("SELECTED   /   " if i == index else "") + NetworkRoutes.NAMES[_id(i)] + "\n" + _effect(_id(i))
		_style(_options[i], ACCENTS[_id(i)], i == index)
	_style(_confirm, ACCENTS[_id(index)], true)
	_confirm.text = "TAKE " + NetworkRoutes.NAMES[_id(index)].to_upper()
	_options[index].grab_focus()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back.emit()


func _process(delta: float) -> void:
	if is_visible_in_tree() and Juice.on():
		_progress = fmod(_progress + delta * 0.45, 1.0)
		queue_redraw()


func _text(at: Vector2, width: float, value: String, ink: Color, px := 15, font: Font = MONO) -> void:
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_CENTER, width, px, ink)


func _draw() -> void:
	if _job == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), DemoPalette.NAVY_0)
	draw_string(TITLE, Vector2(60, 73), "Plot your route", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, DemoPalette.CREAM)
	_text(Vector2(580, 67), 160, "PAYOUT  %d" % _haul, DemoPalette.TEXT, 18)
	_text(Vector2(750, 67), 160, "%d CREDS" % _job.creds, DemoPalette.GOLD, 18)
	var danger := _job.trace >= 75
	_text(Vector2(950, 56), 270, "TRACE  %d / %d" % [_job.trace, RigRules.LIMIT], DemoPalette.PINK if danger else DemoPalette.TEXT, 17)
	draw_rect(Rect2(965, 71, 240, 5), DemoPalette.BORDER)
	draw_rect(Rect2(965, 71, 240.0 * _job.trace / RigRules.LIMIT, 5), DemoPalette.PINK)
	draw_rect(Rect2(0, 108, 1280, 312), DemoPalette.NAVY_1)
	for x in range(16, 1280, 32):
		for y in range(124, 420, 32):
			draw_circle(Vector2(x, y), 1.0, DemoPalette.BORDER)
	for fork in NetworkRoutes.FORKS.size():
		for i in 2:
			_link(fork, i)
	for i in LevelTable.FINAL_LEVEL:
		_server(i)
	var next := LevelTable.level(_fork + 2)
	_text(Vector2(40, 446), 1200, "NEXT    /    %s    ·    TARGET %d    /    RUN 3    %s    /    ICE ENCRYPTED" % [
		next.name, LevelTable.target_of(_fork + 2, _job.target_pct), Protocols.ALERTS[_fork + 1]], DemoPalette.TEXT, 15)
	_text(Vector2(256, 634), 640, "Both routes visit the market.", DemoPalette.TEXT, 18, TITLE)
	_text(Vector2(256, 658), 640, "Confirm to risk your Payout on the next server.", DemoPalette.TEXT_DIM)


func _junction(fork: int, index: int) -> Vector2:
	return ORIGIN + STEP * (fork + 0.5) + Vector2(0, -OFFSET if index == 0 else OFFSET)


func _link(fork: int, index: int) -> void:
	var start := ORIGIN + STEP * fork
	var point := _junction(fork, index)
	var id: String = NetworkRoutes.FORKS[fork][index]
	var active := fork == _fork and index == _selected
	var past := fork < _fork and _job.route_history[fork] == id
	var ink: Color = ACCENTS[id] if active or past else DemoPalette.BORDER
	if fork == _fork and not active and not _options[index].disabled:
		ink = DemoPalette.TEXT_DIM
	var line := PackedVector2Array([start, point, start + STEP])
	if active:
		draw_polyline(line, DemoPalette.with_alpha(ink, 0.12), 10, true)
	draw_polyline(line, ink, 3 if active or past else 1.5, true)
	if active:
		# Direction remains readable even with motion disabled.
		for side in 2:
			var direction := (line[side + 1] - line[side]).normalized()
			var mid := line[side].lerp(line[side + 1], 0.5)
			var wing := direction.orthogonal() * 6
			draw_polyline(PackedVector2Array([mid + wing, mid + direction * 7, mid - wing]), ink, 3, true)
		if Juice.on():
			for i in 9:
				var t := fposmod(_progress - i * 0.012, 1.0) * 2.0
				var packet := line[int(t)].lerp(line[int(t) + 1], t - floor(t))
				draw_circle(packet, 5 - i * 0.4, DemoPalette.with_alpha(DemoPalette.CREAM, 1.0 - i * 0.11))
		for i in 4:
			draw_arc(point, 27, i * PI / 2 - 0.35, i * PI / 2 + 0.35, 10, ink, 2, true)
	draw_circle(point, 21, DemoPalette.NAVY_0)
	draw_arc(point, 21, 0, TAU, 48, ink, 2, true)
	match id:
		NetworkRoutes.MARKET:
			for y in [-6, 0, 6]:
				draw_line(point + Vector2(-9, y), point + Vector2(9, y), ink, 3)
		NetworkRoutes.CACHE:
			draw_rect(Rect2(point + Vector2(-8, -2), Vector2(16, 12)), ink)
			draw_arc(point + Vector2(0, -2), 6, PI, TAU, 16, ink, 2, true)
		NetworkRoutes.GHOST:
			for radius in [5, 10, 15]:
				draw_arc(point + Vector2(0, 6), radius, PI * 1.17, PI * 1.83, 16, ink, 2, true)
	_text(point + Vector2(-85, -30 if index == 0 else 42), 170, NetworkRoutes.NAMES[id], ink if active or past else DemoPalette.TEXT_DIM, 15, TITLE)


func _server(index: int) -> void:
	var center := ORIGIN + STEP * index
	var level := LevelTable.level(index + 1)
	var status := "CORE" if level.boss else "LOCKED"
	var ink := DemoPalette.PINK if level.boss else DemoPalette.TEXT_DIM
	if index <= _fork:
		status = "CLEARED"
		ink = DemoPalette.TEAL
	elif index == _fork + 1:
		status = "NEXT CORE" if level.boss else "NEXT"
		ink = DemoPalette.CREAM
	var brand := ProtocolFace.corp_ink(index + 1).lightened(0.12)
	if index > _fork + 1:
		brand = brand.lerp(DemoPalette.BORDER, 0.55)
	draw_circle(center, 46, DemoPalette.NAVY_0)
	if index == _fork + 1:
		draw_arc(center, 47, 0, TAU, 64, DemoPalette.with_alpha(brand, 0.18), 8, true)
		draw_arc(center, 47, 0, TAU, 64, brand, 2, true)
	_emblem(center, index, brand)
	_text(center + Vector2(-110, -82), 220, Protocols.CORPS[index].to_upper(), brand, 14)
	_text(center + Vector2(-108, -59), 216, "0%d  /  %s" % [index + 1, status], ink, 14)
	_text(center + Vector2(-120, 71), 240, level.name.trim_suffix(" Mainframe"), ink, 18, TITLE)


func _emblem(center: Vector2, index: int, ink: Color) -> void:
	draw_set_transform(center)
	match index:
		0: # Aurum vault
			for i in 3:
				var x := (i - 1) * 19
				draw_rect(Rect2(x - 5, -12, 10, 32), ink)
			draw_colored_polygon(PackedVector2Array([Vector2(-32, -17), Vector2(0, -34), Vector2(32, -17)]), ink)
			draw_line(Vector2(-28, 26), Vector2(28, 26), ink, 5)
		1: # Vigil eye
			draw_polyline(PackedVector2Array([Vector2.LEFT * 36, Vector2.UP * 23,
				Vector2.RIGHT * 36, Vector2.DOWN * 23, Vector2.LEFT * 36]), ink, 4, true)
			draw_circle(Vector2.ZERO, 12, ink)
			draw_circle(Vector2.ZERO, 5, DemoPalette.NAVY_0)
		2: # Helix strands
			for side in [-1, 1]:
				var strand := PackedVector2Array()
				for i in 33:
					var v := Vector2(side * 20 * cos(i * TAU / 32), i * 2 - 32)
					strand.append(v)
					if side == 1 and i % 4 == 0:
						draw_line(v, Vector2(-v.x, v.y), ink, 2, true)
				draw_polyline(strand, ink, 4, true)
		3: # Eidolon core
			for i in 6:
				var axis := Vector2.UP.rotated(i * TAU / 6)
				var edge := axis.orthogonal()
				draw_colored_polygon(PackedVector2Array([axis * 38, axis * 15 + edge * 6, axis * 15 - edge * 6]), ink)
			draw_circle(Vector2.ZERO, 8, ink)
	draw_set_transform(Vector2.ZERO)
