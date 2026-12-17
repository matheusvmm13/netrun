@tool
class_name TerminalTarget
extends Control
## Terminal readout: process title, target, defense (Databases only), and hand/action status.

@onready var _title: Label = $Title
@onready var _target: Label = $Target
@onready var _defense: Label = $Defense
@onready var _defense_value: Label = $DefenseValue
@onready var _status: Label = $Status


func _ready() -> void:
	_title.text = ">_ netrun.sh"
	_status.text = "NO HAND"


## Defense < 0 hides the defense row (Main Server has no defense).
func set_target(node_name: String, defense: int, is_main: bool) -> void:
	if is_main:
		_target.text = "TARGET // MAIN SERVER" if node_name.is_empty() else "TARGET // %s" % node_name.to_upper()
		_defense.visible = false
		_defense_value.visible = false
	else:
		_target.text = "TARGET // %s" % (node_name.to_upper() if not node_name.is_empty() else "DATABASE")
		_defense.visible = true
		_defense_value.visible = true
		_defense.text = "DEFENSE"
		_defense_value.text = str(defense)


func set_hand_status(combo: String, selected_count: int) -> void:
	if selected_count <= 0 or combo.is_empty() or combo == "No hand":
		_status.text = "NO HAND"
	else:
		_status.text = "HAND DETECTED"


func set_feedback(message: String) -> void:
	if message.is_empty():
		return
	_status.text = message
