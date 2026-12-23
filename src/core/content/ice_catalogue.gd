class_name IceCatalogue
extends RefCounted
## Subroutines (GDD 8.2) and the ICE roster (GDD 8.3).

# Subroutine ids; parameters are on the ICE entry that carries them.
const SHRED: StringName = &"SHRED"
const SCRAMBLE: StringName = &"SCRAMBLE"
const SUIT_LOCK: StringName = &"SUIT_LOCK"
const PURGE: StringName = &"PURGE"
const DEGRADE: StringName = &"DEGRADE"
const THROTTLE: StringName = &"THROTTLE"
const FEEDBACK: StringName = &"FEEDBACK"
const SIPHON: StringName = &"SIPHON"
const DRAIN: StringName = &"DRAIN"
const LOCKOUT: StringName = &"LOCKOUT"
const SEVER: StringName = &"SEVER"
const QUARANTINE: StringName = &"QUARANTINE"

const ROLE_FIREWALL: StringName = &"firewall"
const ROLE_HUNTER: StringName = &"hunter"
const ROLE_SCRAMBLER: StringName = &"scrambler"
const ROLE_LEECH: StringName = &"leech"
const ROLE_BLACK_ICE: StringName = &"black_ice"
const ROLES: Array[StringName] = [ROLE_FIREWALL, ROLE_HUNTER, ROLE_SCRAMBLER, ROLE_LEECH, ROLE_BLACK_ICE]
const ROLE_LABELS := {
	&"firewall": "Firewall",
	&"hunter": "Hunter",
	&"scrambler": "Scrambler",
	&"leech": "Leech",
	&"black_ice": "Black ICE",
}

const SUBROUTINES: Dictionary = {
	&"SHRED": {"code": "SR-01", "text": "Last scoring card loses X points."},
	&"SCRAMBLE": {"code": "SR-02", "text": "Top scoring card scores 0."},
	&"SUIT_LOCK": {"code": "SR-03", "text": "the shown suit cards score 0 and lose effects."},
	&"PURGE": {"code": "SR-04", "text": "Disable card effects this Run."},
	&"DEGRADE": {"code": "SR-05", "text": "Halve base points."},
	&"THROTTLE": {"code": "SR-06", "text": "Mult -1 (min 1)."},
	&"FEEDBACK": {"code": "SR-07", "text": "Power -10%."},
	&"SIPHON": {"code": "SR-08", "text": "Lose N Creds."},
	&"DRAIN": {"code": "SR-09", "text": "Draw 1 fewer card."},
	&"LOCKOUT": {"code": "SR-10", "text": "Lose 1 discard."},
	&"SEVER": {"code": "SR-11", "text": "End Run below T% of the target Power."},
	&"QUARANTINE": {"code": "SR-12", "text": "Remove the last scoring card until the next Server."},
}

# Salvage pool kinds: "regular" (rank band, any suit) or "special" (catalogue rarity band).
# scrape_pct: percent of the level target, rounded to 5. guards_main: may guard the Main Server.
static var DEFS: Dictionary = {
	&"tripwire": {"name": "Tripwire", "tier": 1, "role": ROLE_FIREWALL, "scrape_pct": 8, "guards_main": true, "subs": [{"id": &"SHRED", "x": 5}],
		"salvage": {"chance": 0}},
	&"sentry": {"name": "Sentry", "tier": 1, "role": ROLE_HUNTER, "scrape_pct": 8, "guards_main": true, "subs": [{"id": &"THROTTLE"}],
		"salvage": {"chance": 50, "kind": &"regular", "rank_lo": 4, "rank_hi": 8}},
	&"tarpit": {"name": "Tarpit", "tier": 1, "role": ROLE_LEECH, "scrape_pct": 10, "guards_main": true, "subs": [{"id": &"LOCKOUT"}],
		"salvage": {"chance": 100, "kind": &"regular", "rank_lo": 4, "rank_hi": 8}},
	&"barrier": {"name": "Barrier", "tier": 2, "role": ROLE_FIREWALL, "scrape_pct": 9, "guards_main": true, "subs": [{"id": &"SHRED", "x": 8}, {"id": &"SUIT_LOCK"}],
		"salvage": {"chance": 50, "kind": &"regular", "rank_lo": 7, "rank_hi": 10}},
	&"scrambler": {"name": "Scrambler", "tier": 2, "role": ROLE_SCRAMBLER, "scrape_pct": 9, "guards_main": true, "subs": [{"id": &"SCRAMBLE"}, {"id": &"DRAIN"}],
		"salvage": {"chance": 50, "kind": &"special", "rarity_lo": 0, "rarity_hi": 0}},
	&"leech": {"name": "Leech", "tier": 2, "role": ROLE_LEECH, "scrape_pct": 8, "guards_main": true, "subs": [{"id": &"SIPHON", "n": 3}, {"id": &"FEEDBACK"}],
		"salvage": {"chance": 100, "kind": &"regular", "rank_lo": 7, "rank_hi": 10}},
	&"wraith": {"name": "Wraith", "tier": 3, "role": ROLE_SCRAMBLER, "scrape_pct": 22, "guards_main": false, "subs": [{"id": &"PURGE"}, {"id": &"DEGRADE"}],
		"salvage": {"chance": 100, "kind": &"special", "rarity_lo": 1, "rarity_hi": 2}},
	&"kill_switch": {"name": "Kill Switch", "tier": 3, "role": ROLE_BLACK_ICE, "scrape_pct": 22, "guards_main": false, "subs": [{"id": &"SEVER", "pct": 30}],
		"salvage": {"chance": 100, "kind": &"special", "rarity_lo": 1, "rarity_hi": 2}},
	&"black_ice": {"name": "Black Ice", "tier": 3, "role": ROLE_BLACK_ICE, "scrape_pct": 14, "guards_main": false, "boss_only": true,
		"subs": [{"id": &"QUARANTINE"}, {"id": &"FEEDBACK"}], "salvage": {"chance": 0}},
}

static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in DEFS:
		out.append(k)
	return out

static func def(ice_id: StringName) -> Dictionary:
	return DEFS[ice_id]

## Percent of the level target rounded to the nearest 5 (half rounds up).
static func round5(value_times_100: int) -> int:
	return ((value_times_100 + 250) / 500) * 5

static func scrape_cost(ice_id: StringName, target: int) -> int:
	return round5(int(DEFS[ice_id]["scrape_pct"]) * target)

static func may_drop(ice_id: StringName) -> bool:
	return int(DEFS[ice_id]["salvage"]["chance"]) > 0

static func role(ice_id: StringName) -> StringName:
	return DEFS[ice_id].get("role", ROLE_FIREWALL)

static func role_label(role_id: StringName) -> String:
	return str(ROLE_LABELS.get(role_id, "ICE"))
