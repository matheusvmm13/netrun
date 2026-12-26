class_name DemoPool
extends RefCounted
## What the live demo offers. It replaces Rep locks. Until route version 9 it equals the old starting pool.

const VERSION := 9

const CARDS: Array[StringName] = [&"bonus_packet", &"recycler", &"lockpick", &"payload", &"breaker", &"surge_chip"]
## The rest of the catalogue, checked in Phase 5a.
const CHECKED_CARDS: Array[StringName] = [&"shielded_chip", &"wide_net", &"chameleon", &"glass_cannon"]
const DAEMONS: Array[StringName] = [&"overclock", &"cache_line", &"duo", &"black_hat", &"crowbar", &"backdoor"]

## Joined with Script upgrades, so a build can multiply.
const BUILD_DAEMONS: Array[StringName] = [&"overdrive", &"ghost_protocol"]


static func cards(route_version: int) -> Dictionary:
	return _id_set(CARDS + CHECKED_CARDS if route_version >= VERSION else CARDS)


static func daemons(route_version: int) -> Dictionary:
	if route_version >= BuildFit.VERSION:
		return _id_set(DAEMONS + BUILD_DAEMONS + ([&"packet_train", &"splitter"] as Array[StringName]))
	return _id_set(DAEMONS + BUILD_DAEMONS if route_version >= ScriptUpgrades.VERSION else DAEMONS)


static func _id_set(ids: Array[StringName]) -> Dictionary:
	var out := {}
	for id in ids:
		out[id] = true
	return out
