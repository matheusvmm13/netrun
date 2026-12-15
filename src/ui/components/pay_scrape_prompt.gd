@tool
class_name PayScrapePrompt
extends Control
## Inline "PAY SCRAPE?" prompt (GDD 14.1, art direction 5.2). 200x104 over the selected target.
## It slides down 12 px with a 2 px overshoot (AnimationPlayer "open"); PAY NOTHING owns the default focus.

signal pay_confirmed(paid_rows: Array[int])
signal pay_nothing

@onready var _anim: AnimationPlayer = $AnimationPlayer
@onready var _net: Label = $Slide/NetValue
@onready var _runs_left: Label = $Slide/RunsLeft
@onready var _pay: Button = $Slide/PayAndScore
@onready var _skip: Button = $Slide/PayNothing
@onready var _rows: Array[CheckBox] = [$Slide/Row1/Check, $Slide/Row2/Check]


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_pay.pressed.connect(func(): pay_confirmed.emit(paid_rows()))
	_skip.pressed.connect(pay_nothing.emit)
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


func roll_net_score(to_value: int, seconds := 0.25) -> Tween:
	var from := int(_net.text)
	var tween := create_tween()
	tween.tween_method(func(v: float): _net.text = str(int(v)), float(from), float(to_value), seconds)
	return tween
