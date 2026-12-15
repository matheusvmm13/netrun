class_name IceInstance
extends RefCounted

var uid: int = 0
var ice_id: StringName = &""
var ice_name: String = ""
var tier: int = 1
## Base Scrape Cost in score points (before Crowbar), fixed at level generation.
var scrape_cost: int = 0
## Ordered subroutines: {id, ...params}. SUIT_LOCK carries its seeded "suit".
var subs: Array = []
## Hidden until the ICE is destroyed by paying Scrape; null when nothing drops.
var salvage_card: CardInstance = null
var may_drop: bool = false

func sub_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for s in subs:
		out.append(s["id"])
	return out
