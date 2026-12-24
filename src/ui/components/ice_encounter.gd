extends Control
## Decisions are recorded together on the Run command. No engine state changes while choosing.

signal decided(destroy: bool)

const FONT := preload("res://assets/fonts/m5x7.ttf")
const ART := {
	&"tripwire": preload("res://assets/ice/tripwire.png"),
	&"sentry": preload("res://assets/ice/sentry.png"),
	&"tarpit": preload("res://assets/ice/tarpit.png"),
	&"wraith": preload("res://assets/ice/wraith.png"),
	&"barrier": preload("res://assets/ice/barrier.png"),
}
const GENERIC := [
	preload("res://assets/ice/ice_shard_32x32.png"),
	preload("res://assets/ice/ice_crystal_32x32.png"),
	preload("res://assets/ice/ice_cluster_32x32.png"),
]
const INK := DemoPalette.ICE_INK
const IVORY := DemoPalette.ICE_IVORY
const GOLD := DemoPalette.ICE_GOLD
const LILAC := DemoPalette.ICE_LILAC
const PINK := DemoPalette.ICE_PINK

var skip := Button.new()
var scrape := Button.new()
var _row := 0
var _guard: IceInstance
var _title := ""
var _effects := PackedStringArray()
var _stopped: Array[bool] = []
var _trace_line := ""


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 100
	_setup_button(skip, Rect2(598, 226, 116, 44), false)
	_setup_button(scrape, Rect2(726, 226, 260, 44), true)
	skip.text = "SKIP"


func _setup_button(button: Button, bounds: Rect2, destroy: bool) -> void:
	add_child(button)
	button.position = bounds.position
	button.size = bounds.size
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 32 if destroy else 28)
	for state in ["normal", "pressed", "hover", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = GOLD if destroy else DemoPalette.ICE_BUTTON
		box.border_color = GOLD if destroy else LILAC
		box.set_border_width_all(2)
		box.set_corner_radius_all(5)
		box.corner_detail = 1
		box.anti_aliasing = false
		if state == "disabled":
			box.bg_color = DemoPalette.ICE_DISABLED
			box.border_color = box.bg_color
		elif state == "focus":
			box.draw_center = false
			box.border_color = IVORY
		elif state == "hover" or state == "pressed":
			box.bg_color = IVORY if destroy else DemoPalette.ICE_HOVER
		button.add_theme_stylebox_override(state, box)
	for key in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(key, INK if destroy else IVORY)
	button.add_theme_color_override("font_disabled_color", LILAC)
	button.pressed.connect(func() -> void: decided.emit(destroy))


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		decided.emit(false)


func cancel() -> void:
	if visible:
		hide()
		decided.emit(false)


func confirm_rows(rows: Array[int]) -> void:
	while visible:
		var current := _row
		decided.emit(rows.has(current))
		if _row == current:
			break


func choose(job: JobState, target: TargetNode, cards: Array) -> Array[int]:
	var ids: Array[int] = []
	var paid: Array[IceInstance] = []
	var budget := ScrapeRules.budget(job, target, cards)
	for i in target.ice.size():
		_row = i
		var guard: IceInstance = target.ice[i]
		var spent := ScrapeRules.total_cost(job, budget, paid)
		var total := ScrapeRules.total_cost(job, budget, paid + [guard])
		_guard = guard
		_title = guard.ice_name if not guard.ice_name.is_empty() else IceCatalogue.def(guard.ice_id).name
		_effects.clear()
		for sub in guard.subs:
			_effects.append(TooltipContent.routine(sub, job.level.target_score))
		scrape.text = "SCRAPE  -%d POWER" % (total - spent) if total > spent else "SCRAPE  FREE"
		scrape.disabled = total > budget.hand_score
		_read_run(job, target, cards, paid, guard)
		for button in [skip, scrape]:
			var other: Button = skip if scrape.disabled or button == scrape else scrape
			var path: NodePath = button.get_path_to(other)
			button.focus_next = path
			button.focus_previous = path
			for side in 4:
				button.set_focus_neighbor(side, path)
		show()
		queue_redraw()
		skip.grab_focus()
		var destroy: bool = await decided
		if not visible:
			return []
		if destroy and not scrape.disabled:
			paid.append(guard)
			ids.append(guard.uid)
	hide()
	return ids


## Which effects this Run would interrupt, and what destroying the ICE does to Trace.
## ICE further in has not been met yet, so its Trace is left out and the line says "so far".
func _read_run(job: JobState, target: TargetNode, cards: Array, paid: Array[IceInstance], guard: IceInstance) -> void:
	var rest := TargetNode.new()
	rest.uid = target.uid
	rest.is_main = target.is_main
	for ice in target.ice:
		if not paid.has(ice):
			rest.ice.append(ice)
	var kept := RunResolver.compute(job, job.level, rest, cards)
	_stopped.clear()
	for routine in kept.fired:
		if routine.ice_uid == guard.uid:
			_stopped.append(routine.broken)
	_trace_line = ""
	if not job.rig:
		return
	var ahead := target.ice.slice(target.ice.find(guard) + 1)
	var gain := kept.trace_gain - RigRules.ice_trace(kept, ahead)
	rest.ice.erase(guard)
	var gone := RunResolver.compute(job, job.level, rest, cards)
	var spared := gone.trace_gain - RigRules.ice_trace(gone, ahead)
	_trace_line = "Trace +%d%s" % [gain, " so far" if not ahead.is_empty() else ""]
	if not scrape.disabled and spared != gain:
		_trace_line += "     +%d if destroyed" % spared
	if job.trace + gain >= RigRules.LIMIT:
		_trace_line += "     ENDS THE JOB"


func _cut(rect: Rect2, ink: Color) -> void:
	draw_rect(rect.grow_individual(-6, 0, -6, 0), ink)
	draw_rect(rect.grow(-2), ink)
	draw_rect(rect.grow_individual(0, -6, 0, -6), ink)


func _text(x: int, y: int, value: String, ink: Color, px: int, limit := 454) -> void:
	while px > 20 and FONT.get_string_size(value, 0, -1, px).x > limit:
		px -= 4
	draw_string(FONT, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _draw() -> void:
	if _guard == null:
		return
	draw_rect(Rect2(0, 0, 1280, 286), DemoPalette.ICE_SHADE)
	var edge := DemoPalette.ICE_BARRIER if _guard.ice_id == &"barrier" else DemoPalette.ICE_WRAITH
	_cut(Rect2(274, 6, 732, 274), edge)
	_cut(Rect2(278, 10, 724, 266), DemoPalette.ICE_PANEL)
	_cut(Rect2(290, 14, 204, 204), DemoPalette.ICE_ART)
	var art: Texture2D = ART.get(_guard.ice_id, GENERIC[clampi(_guard.tier - 1, 0, 2)])
	draw_texture_rect(art, Rect2(296, 20, 192, 192), false)
	_text(520, 40, "ICE  /  " + IceCatalogue.role_label(_guard.ice_id).to_upper(), PINK, 28)
	_text(520, 76, _title.to_upper(), IVORY, 56)
	draw_rect(Rect2(520, 88, 454, 2), DemoPalette.ICE_DIVIDER)
	for i in _effects.size():
		var y := 126 + 46 * i
		draw_rect(Rect2(522, y - 16, 3, 12), PINK)
		draw_rect(Rect2(522, y - 6, 14, 3), PINK)
		for j in 4:
			draw_rect(Rect2(531 + 2 * j, y - 11 + 2 * j, 3, 3), PINK)
			draw_rect(Rect2(531 + 2 * j, y + 1 - 2 * j, 3, 3), PINK)
		if i < _stopped.size() and _stopped[i]:
			_text(548, y, "Interrupted: " + _effects[i], DemoPalette.ICE_MINT, 32, 426)
		else:
			_text(548, y, _effects[i], IVORY, 32, 426)
	_text(520, 208, _trace_line, PINK, 24, 454 if not scrape.disabled else 240)
	if scrape.disabled:
		_text(804, 208, "Insufficient Power", GOLD, 24)
	draw_rect(Rect2(296, 218, 688, 2), DemoPalette.ICE_DIVIDER)
	_text(300, 255, "Destroy %s?" % _title, IVORY, 36, 284)
