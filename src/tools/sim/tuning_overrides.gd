class_name TuningOverrides
extends RefCounted
## Applies "Class.FIELD.path=json" overrides to the static content tables, for balance sweeps.
## Example: LevelTable.LEVELS.0.target=450;IceCatalogue.DEFS.barrier.scrape_pct=12;Economy.PURGE_PRICE=5

## Returns the data `revert` needs to put the touched tables back.
static func apply(spec: String) -> Array:
	var restore: Array = []
	for item in spec.split(";", false):
		var eq: int = item.find("=")
		var path: PackedStringArray = item.substr(0, eq).split(".")
		var value: Variant = JSON.parse_string(item.substr(eq + 1))
		var script: GDScript = _script_for(path[0])
		restore.append({"script": script, "field": path[1], "value": _copy(script.get(path[1]))})
		if path.size() == 2:
			script.set(path[1], value)
			continue
		var node: Variant = script.get(path[1])
		for i in range(2, path.size() - 1):
			node = _child(node, path[i])
		_set_child(node, path[path.size() - 1], value)
	return restore

static func revert(restore: Array) -> void:
	for i in range(restore.size() - 1, -1, -1):
		var entry: Dictionary = restore[i]
		(entry["script"] as GDScript).set(entry["field"], _copy(entry["value"]))

static func _copy(value: Variant) -> Variant:
	if value is Array or value is Dictionary:
		return value.duplicate(true)
	return value

static func _script_for(class_name_str: String) -> GDScript:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == class_name_str:
			return load(entry["path"])
	push_error("unknown class %s" % class_name_str)
	return null

static func _child(node: Variant, key: String) -> Variant:
	if node is Array:
		return node[int(key)]
	return node[key]

static func _set_child(node: Variant, key: String, value: Variant) -> void:
	if node is Array:
		node[int(key)] = value
	else:
		node[key] = value
