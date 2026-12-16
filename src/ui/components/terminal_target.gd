@tool
class_name TerminalTarget
extends Control
## Bottom-left terminal lines for the selected target (name + defense).

@onready var _header: Label = $Header
@onready var _target: Label = $Target
@onready var _defense: Label = $Defense


func _ready() -> void:
	_header.text = "HAND DETECTED"


func set_target(node_name: String, defense: int, is_main: bool) -> void:
	var kind := "MAIN SERVER" if is_main else "DATABASE"
	_target.text = "[TARGET // %s]" % kind
	_defense.text = "DEFENSE %d" % defense
	if not node_name.is_empty() and not is_main:
		_target.text = "[TARGET // %s]" % node_name.to_upper()
