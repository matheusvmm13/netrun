@tool
class_name ActionPad
extends Control
## Japan Ramen action pad: RUN [n/max] and DISCARD [n/max]. The pad reports presses; the screen owns state.

signal run_pressed
signal discard_pressed

@onready var run_button: Button = $Run
@onready var discard_button: Button = $Discard
@onready var _runs: Label = $Run/Count
@onready var _discards: Label = $Discard/Count

var _runs_max := 4
var _discards_max := 2


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	run_button.focus_neighbor_bottom = run_button.get_path_to(discard_button)
	discard_button.focus_neighbor_top = discard_button.get_path_to(run_button)
	run_button.pressed.connect(run_pressed.emit)
	discard_button.pressed.connect(discard_pressed.emit)


func set_state(selected_count: int, runs_left: int, discards_left: int, locked := false, runs_max := -1, discards_max := -1) -> void:
	if runs_max >= 0:
		_runs_max = runs_max
	if discards_max >= 0:
		_discards_max = discards_max
	run_button.disabled = locked or selected_count == 0 or runs_left == 0
	discard_button.disabled = locked or selected_count == 0 or discards_left == 0
	run_button.text = "RUN"
	discard_button.text = "DISCARD"
	_runs.text = "[%d/%d]" % [runs_left, _runs_max]
	_discards.text = "[%d/%d]" % [discards_left, _discards_max]
