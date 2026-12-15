class_name GameEvent
extends RefCounted
## An ordered, serialisable record emitted by the engine for the UI to animate (GDD 17.3).

var type: StringName
var data: Dictionary

func _init(p_type: StringName = &"", p_data: Dictionary = {}) -> void:
	type = p_type
	data = p_data

func get_value(key: String, default: Variant = null) -> Variant:
	return data.get(key, default)

func to_dict() -> Dictionary:
	return {"type": String(type), "data": data}

func _to_string() -> String:
	return "%s%s" % [type, data]
