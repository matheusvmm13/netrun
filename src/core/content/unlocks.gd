class_name Unlocks
extends RefCounted
## Meta unlock sets (GDD 12.2): which catalogue cards and Daemons the pools may contain.

static func cards(rep_spent: int = 1000000) -> Dictionary:
	var out: Dictionary = {}
	for id in CardCatalogue.special_ids():
		if int(CardCatalogue.entry(id)["unlock"]) <= 0 or rep_spent >= int(CardCatalogue.entry(id)["unlock"]):
			out[id] = true
	return out

static func daemons(rep_spent: int = 1000000) -> Dictionary:
	var out: Dictionary = {}
	for id in DaemonCatalogue.DEFS:
		var u: int = int(DaemonCatalogue.DEFS[id]["unlock"])
		if u <= 0 or rep_spent >= u:
			out[id] = true
	return out

## Everything the player has to buy with Rep starts locked.
static func start_cards() -> Dictionary:
	return cards(0)

static func start_daemons() -> Dictionary:
	return daemons(0)
