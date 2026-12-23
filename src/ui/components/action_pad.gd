@tool
class_name ActionPad
extends Control
## Compact terminal commands. The native buttons retain keyboard focus and input.

signal run_pressed
signal discard_pressed

const TerminalAction = preload("res://src/ui/components/terminal_action.gd")

var _runs_max := 4
var _discards_max := 3

@onready var run_button: TerminalAction = $Run
@onready var discard_button: TerminalAction = $Discard


func _ready() -> void:
	if Engine.is_editor_hint():
		set_state(1, 4, 2, false, 6, 3)
		return
	set_state(0, 0, 0)
	# Stacked VBox: vertical neighbors. GameplayScreen._link_focus must not clobber this pair.
	run_button.focus_neighbor_bottom = run_button.get_path_to(discard_button)
	discard_button.focus_neighbor_top = discard_button.get_path_to(run_button)
	run_button.pressed.connect(run_pressed.emit)
	discard_button.pressed.connect(discard_pressed.emit)


func set_state(
	selected_count: int,
	runs_left: int,
	discards_left: int,
	locked := false,
	runs_max := -1,
	discards_max := -1,
	run_only := false
) -> void:
	if runs_max >= 0:
		_runs_max = runs_max
	if discards_max >= 0:
		_discards_max = discards_max
	run_button.disabled = locked or selected_count == 0 or runs_left <= 0
	discard_button.disabled = locked or selected_count == 0 or discards_left <= 0 or run_only
	run_button.present(runs_left, _runs_max)
	discard_button.present(discards_left, _discards_max, run_only)
