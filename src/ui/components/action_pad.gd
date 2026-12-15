@tool
class_name ActionPad
extends Control
## Run and Discard: quiet outlined buttons whose border and text show whether they can be used, with the remaining count
## on a small badge. It only reports presses; the mockup does not run the game loop.

signal run_pressed
signal discard_pressed

@onready var run_button: Button = $Run
@onready var discard_button: Button = $Discard
@onready var _run_count: Label = $RunBadge/Count
@onready var _discard_count: Label = $DiscardBadge/Count


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	run_button.focus_neighbor_bottom = run_button.get_path_to(discard_button)
	discard_button.focus_neighbor_top = discard_button.get_path_to(run_button)
	run_button.pressed.connect(run_pressed.emit)
	discard_button.pressed.connect(discard_pressed.emit)


func set_state(selected_count: int, runs_left: int, discards_left: int) -> void:
	run_button.disabled = selected_count == 0 or runs_left == 0
	discard_button.disabled = selected_count == 0 or discards_left == 0
	_run_count.text = str(runs_left)
	_discard_count.text = str(discards_left)
