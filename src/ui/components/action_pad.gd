@tool
class_name ActionPad
extends Control
## Run and Discard: quiet outlined buttons whose border and text show whether they can be used, with the uses left as a row
## of pips underneath (lit = left, dark = spent). It only reports presses; the mockup does not run the game loop.

signal run_pressed
signal discard_pressed

const PIP_RUN := preload("res://assets/ui/icons/ui_pip_lime_5x5.png")
const PIP_DISCARD := preload("res://assets/ui/icons/ui_pip_amber_5x5.png")
const PIP_SPENT := preload("res://assets/ui/icons/ui_ram_pip_empty_5x5.png")
const MAX_PIPS := 8

@onready var run_button: Button = $Run
@onready var discard_button: Button = $Discard
@onready var _run_pips: HBoxContainer = $RunPips
@onready var _discard_pips: HBoxContainer = $DiscardPips


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	run_button.focus_neighbor_bottom = run_button.get_path_to(discard_button)
	discard_button.focus_neighbor_top = discard_button.get_path_to(run_button)
	run_button.pressed.connect(run_pressed.emit)
	discard_button.pressed.connect(discard_pressed.emit)


## The totals only decide how many spent pips show next to the lit ones; they default to what is left. `locked` disables both
## buttons while a prompt owns the screen.
func set_state(selected_count: int, runs_left: int, discards_left: int, runs_total := -1, discards_total := -1, locked := false) -> void:
	run_button.disabled = locked or selected_count == 0 or runs_left == 0
	discard_button.disabled = locked or selected_count == 0 or discards_left == 0
	_fill(_run_pips, PIP_RUN, runs_left, maxi(runs_total, runs_left))
	_fill(_discard_pips, PIP_DISCARD, discards_left, maxi(discards_total, discards_left))


func _fill(row: HBoxContainer, lit: Texture2D, left: int, total: int) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for i in mini(total, MAX_PIPS):
		var pip := TextureRect.new()
		pip.texture = lit if i < left else PIP_SPENT
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pip)
