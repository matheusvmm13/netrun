@tool
class_name ActionPad
extends Control
## The inset badges report remaining uses. The pad only reports presses; the screen owns state.

signal run_pressed
signal discard_pressed

@onready var run_button: Button = $Run
@onready var discard_button: Button = $Discard
@onready var _runs: Label = $Run/Count
@onready var _discards: Label = $Discard/Count


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	run_button.focus_neighbor_bottom = run_button.get_path_to(discard_button)
	discard_button.focus_neighbor_top = discard_button.get_path_to(run_button)
	run_button.pressed.connect(run_pressed.emit)
	discard_button.pressed.connect(discard_pressed.emit)


func set_state(selected_count: int, runs_left: int, discards_left: int, locked := false) -> void:
	run_button.disabled = locked or selected_count == 0 or runs_left == 0
	discard_button.disabled = locked or selected_count == 0 or discards_left == 0
	_runs.text = str(runs_left)
	_discards.text = str(discards_left)
