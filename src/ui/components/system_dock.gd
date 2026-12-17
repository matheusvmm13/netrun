@tool
class_name SystemDock
extends Control
## Japan Ramen daemon/window icons above the terminal well (tooltips on Daemons only).

const PIP_FILLED := preload("res://assets/ui/flat/icon_ram_on.svg")
const PIP_EMPTY := preload("res://assets/ui/flat/icon_ram_off.svg")

@onready var _ram: Label = $Amount
@onready var _pips: HBoxContainer = $Pips


func set_ram(used: int, total: int) -> void:
	_ram.text = "RAM %d/%d" % [used, total]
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


func set_run_info(_seed_value: int, _rule: String, _creds: int, _level_name: String) -> void:
	pass
