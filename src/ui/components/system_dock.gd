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


func bind_programs(programs: Array[StringName], capacity: int) -> void:
	set_ram(programs.size(), capacity)
	var fourth := get_node_or_null("DaemonSlot4") as Control
	if capacity > 3 and fourth == null:
		fourth = $DaemonSlot2.duplicate() as Control
		fourth.name = "DaemonSlot4"
		add_child(fourth)
	if fourth != null:
		fourth.visible = capacity > 3
	for i in capacity:
		var slot := get_node("DaemonSlot%d" % (i + 1)) as Control
		slot.scale = Vector2.ONE * 0.79 if capacity > 3 else Vector2.ONE
		slot.position.x = 4 + i * 41 if capacity > 3 else 8 + i * 56
		var active := i < programs.size()
		var tip := slot.get_node_or_null("Tip") as TipSource
		if tip == null:
			tip = $DaemonSlot1/Tip.duplicate() as TipSource
			slot.add_child(tip)
		if active:
			tip.entry_id = programs[i]
		tip.visible = active
		slot.get_node("Frame").modulate.a = 1.0 if active else 0.45
		if slot.has_node("Art"):
			slot.get_node("Art").hide()
		if slot.has_node("Plus"):
			slot.get_node("Plus").hide()
		var mark := slot.get_node_or_null("Mark") as Label
		if mark == null:
			mark = Label.new()
			mark.name = "Mark"
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slot.add_child(mark)
			mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.text = str(DaemonCatalogue.def(programs[i]).name).left(3).to_upper() if active else "+"
		mark.add_theme_color_override("font_color", DemoPalette.TEAL if active else DemoPalette.TEXT_DIM)
