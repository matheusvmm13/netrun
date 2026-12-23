@tool
class_name SystemDock
extends Control

const EquipmentIcon = preload("res://src/ui/components/equipment_icon.gd")
const TIP = preload("res://src/ui/components/tip_source.tscn")


func bind_programs(programs: Array[StringName], capacity: int) -> void:
	for i in 4:
		var slot := get_node("DaemonSlot%d" % (i + 1)) as Control
		slot.visible = i < capacity
		slot.position.x = 6 + i * (60 if capacity >= 4 else 68)
		var id: StringName = programs[i] if i < programs.size() else &""
		bind_slot(slot, id, false)


## Reuse the same focus targets as equipment changes between servers.
static func bind_slot(slot: Control, id: StringName, hardware: bool) -> void:
	var mark := slot.get_node_or_null("Mark") as EquipmentIcon
	if mark == null:
		mark = EquipmentIcon.new()
		mark.name = "Mark"
		slot.add_child(mark)
	mark.display(id, hardware)
	var tip := slot.get_node_or_null("Tip") as TipSource
	if tip == null:
		tip = TIP.instantiate() as TipSource
		tip.name = "Tip"
		tip.kind = TipSource.Kind.HARDWARE if hardware else TipSource.Kind.DAEMON
		slot.add_child(tip)
	tip.entry_id = id
	tip.visible = id != &""
