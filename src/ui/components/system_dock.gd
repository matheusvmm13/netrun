@tool
class_name SystemDock
extends Control
## Upper-right Open Board dock: RAM pips, Daemon slots, and Menu → Run Info.

signal menu_pressed

const PIP_FILLED := preload("res://assets/ui/icons/ui_ram_pip_filled_5x5.png")
const PIP_EMPTY := preload("res://assets/ui/icons/ui_ram_pip_empty_5x5.png")

@onready var _ram: Label = $Amount
@onready var _pips: HBoxContainer = $Pips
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
	var count := maxi(total, 0)
	while _pips.get_child_count() < count:
		var pip := TextureRect.new()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pips.add_child(pip)
	for i in _pips.get_child_count():
		var pip := _pips.get_child(i) as TextureRect
		pip.visible = i < count
		if i < count:
			pip.texture = PIP_FILLED if i < used else PIP_EMPTY


func set_run_info(seed_value: int, rule: String, creds: int, level_name: String) -> void:
	($RunInfo/Body as Label).text = "%s\nSeed %d\nRule %s\nCreds %d" % [level_name, seed_value, rule, creds]
