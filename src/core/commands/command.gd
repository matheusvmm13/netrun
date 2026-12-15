class_name Command
extends RefCounted
## A player intention. The UI and bots only build commands; the engine validates and applies them.

var type: StringName
var args: Dictionary

func _init(p_type: StringName = &"", p_args: Dictionary = {}) -> void:
	type = p_type
	args = p_args

func to_dict() -> Dictionary:
	return {"type": String(type), "args": args}

static func from_dict(d: Dictionary) -> Command:
	return Command.new(StringName(d["type"]), d["args"])
