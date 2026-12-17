@tool
class_name PayScrapePrompt
extends Control
## Inline "PAY SCRAPE?" prompt (GDD 14.1, art direction 5.2). ~400x208 over the selected target (flat 1280×720).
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
		row.toggled.connect(func(_pressed: bool): choice_changed.emit())
	_pay.pressed.connect(func(): pay_confirmed.emit(paid_rows()))
	_skip.pressed.connect(pay_nothing.emit)
	if auto_open:
		open()


func open() -> void:
	_anim.play(&"open")
	_skip.grab_focus.call_deferred()


func set_runs_left(runs_left: int) -> void:
	_runs_left.text = "RUNS LEFT %d" % runs_left


func paid_rows() -> Array[int]:
	var rows: Array[int] = []
	for i in _rows.size():
		if _rows[i].button_pressed:
			rows.append(i)
	return rows


func show_option(outcome: Settlement) -> void:
	_pay.disabled = outcome == null
	_net.text = str(outcome.net) if outcome != null else "—"
	$Slide/Breach.text = "BREACH +%d" % outcome.main_gain if outcome != null and outcome.breach else "NO BREACH"
