@tool
class_name SystemDock
extends Control
## Upper-right Open Board dock: RAM pips, Daemon slots, and Menu → Run Info.

signal menu_pressed

@onready var _ram: Label = $Ram/Amount
@onready var _info: PopupPanel = $RunInfo


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	$Menu.pressed.connect(func():
		menu_pressed.emit()
		_info.popup_centered()
	)


func set_ram(used: int, total: int) -> void:
	_ram.text = "%d / %d" % [used, total]


func set_run_info(seed_value: int, rule: String, creds: int, level_name: String) -> void:
	($RunInfo/Body as Label).text = "%s\nSeed %d\nRule %s\nCreds %d" % [level_name, seed_value, rule, creds]
