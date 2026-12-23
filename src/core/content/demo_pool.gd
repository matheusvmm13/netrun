class_name DemoPool
extends RefCounted
## What the live demo offers. It replaces Rep locks and starts equal to the old starting pool.

const CARDS: Array[StringName] = [&"bonus_packet", &"recycler", &"lockpick", &"payload", &"breaker", &"surge_chip"]
const DAEMONS: Array[StringName] = [&"overclock", &"cache_line", &"duo", &"black_hat", &"crowbar", &"backdoor"]


static func cards() -> Dictionary:
	return _id_set(CARDS)


static func daemons() -> Dictionary:
	return _id_set(DAEMONS)


static func _id_set(ids: Array[StringName]) -> Dictionary:
	var out := {}
	for id in ids:
		out[id] = true
	return out
