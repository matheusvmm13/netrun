@tool
class_name PayScrapePrompt
extends Control
## Inline "PAY SCRAPE?" prompt (GDD 14.1, art direction 5.2). ~400x296 over the selected target (flat 1280×720).
## It slides down 12 px with a 2 px overshoot (AnimationPlayer "open"); PAY NOTHING owns the default focus.
## When parented under InteractionWindow, leave auto_open false and call open() from begin_pay_scrape.

signal pay_confirmed(paid_rows: Array[int])
signal pay_nothing
signal choice_changed

## Art-preview scenes may leave this true; the combat HUD hosts the prompt closed until Pay Scrape opens.
@export var auto_open := true

@onready var _anim: AnimationPlayer = $AnimationPlayer
@onready var _net: Label = $Slide/NetValue
@onready var _runs_left: Label = $Slide/RunsLeft
@onready var _pay: Button = $Slide/PayAndScore
@onready var _skip: Button = $Slide/PayNothing
@onready var _rows: Array[CheckBox] = [$Slide/Row1/Check, $Slide/Row2/Check]


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for row in _rows:
		row.focus_mode = Control.FOCUS_ALL
		row.focus_entered.connect(_describe.bind(row))
		row.mouse_entered.connect(_describe.bind(row))
		(row.get_parent() as Control).mouse_entered.connect(_describe.bind(row))
		row.toggled.connect(func(_pressed: bool): choice_changed.emit())
	_pay.pressed.connect(func(): pay_confirmed.emit(paid_rows()))
	_skip.pressed.connect(pay_nothing.emit)
	set_process_input(true)
	if auto_open:
		open()


func open() -> void:
	_anim.play(&"open")
	_skip.grab_focus.call_deferred()


## GDD 14.2: Left/Right pick an ICE, Space toggles it, Esc / controller B pays nothing.
## Enter still confirms through the focused button. Space and controller A toggle the focused ICE.
func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel"):
		pay_nothing.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
		_pick_ice(-1 if event.is_action_pressed(&"ui_left") else 1)
		get_viewport().set_input_as_handled()
		return
	if _toggle_pressed(event) and _focused_check() != null:
		var check := _focused_check()
		check.button_pressed = not check.button_pressed
		get_viewport().set_input_as_handled()


func _toggle_pressed(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo and key.keycode == KEY_SPACE
	if event is InputEventJoypadButton:
		var joy := event as InputEventJoypadButton
		return joy.pressed and joy.button_index == JOY_BUTTON_A
	return false


func _focused_check() -> CheckBox:
	var owner := get_viewport().gui_get_focus_owner()
	for row in _rows:
		if row == owner and row.get_parent().visible:
			return row
	return null


func _pick_ice(step: int) -> void:
	var visible_rows: Array[CheckBox] = []
	for row in _rows:
		if row.get_parent().visible:
			visible_rows.append(row)
	if visible_rows.is_empty():
		return
	var index := 0
	var focused := _focused_check()
	if focused != null:
		index = visible_rows.find(focused)
	elif step < 0:
		index = 0
	index = (index + step + visible_rows.size()) % visible_rows.size()
	if focused == null and step > 0:
		index = 0
	visible_rows[index].grab_focus()


func set_runs_left(runs_left: int) -> void:
	_runs_left.text = "RUNS LEFT %d" % runs_left


func _describe(check: CheckBox) -> void:
	var row := check.get_parent()
	$Slide/Details.text = "%s\n%s" % [row.get_node("Name").text, row.get_meta("effects", "")]


## Live offer rows: {name, cost, sub, details, may_drop}. Checks start clear (paying nothing is the default).
func bind_offer(rows: Array) -> void:
	for i in _rows.size():
		var row := _rows[i].get_parent() as Control
		var on := i < rows.size()
		row.visible = on
		_rows[i].set_pressed_no_signal(false)
		if not on:
			continue
		var spec: Dictionary = rows[i]
		row.get_node("Name").text = String(spec.get("name", "ICE"))
		row.get_node("Cost").text = "-%d" % int(spec.get("cost", 0))
		var sub := row.get_node_or_null("Sub") as Label
		if sub != null:
			sub.text = String(spec.get("sub", ""))
			sub.clip_text = false
			row.set_meta("effects", String(spec.get("details", "")))
		var leftover := row.get_node_or_null("SubA") as CanvasItem
		if leftover != null:
			leftover.visible = false
		var crate := row.get_node_or_null("Crate") as CanvasItem
		if crate != null:
			crate.visible = bool(spec.get("may_drop", false))
		var hint := row.get_node_or_null("Hint") as Label
		if hint != null:
			hint.visible = bool(spec.get("may_drop", false))
	if rows.is_empty():
		$Slide/Details.text = ""
	else:
		_describe(_rows[0])


func paid_rows() -> Array[int]:
	var rows: Array[int] = []
	for i in _rows.size():
		if _rows[i].visible and _rows[i].button_pressed:
			rows.append(i)
	return rows


func show_option(outcome: Settlement) -> void:
	_pay.disabled = outcome == null or not outcome.valid
	_net.text = str(outcome.net) if outcome != null else "—"
	if outcome == null:
		$Slide/Breach.text = "—"
		return
	if outcome.is_database:
		$Slide/BreachCaption.text = "DATABASE"
		$Slide/Breach.text = "BREACH +%d" % outcome.main_gain if outcome.breach else "NO BREACH"
		return
	$Slide/BreachCaption.text = "MAIN SERVER"
	$Slide/Breach.text = "+%d" % outcome.main_gain
