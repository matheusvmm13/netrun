class_name DaemonCatalogue
extends RefCounted
## Daemons (GDD 9.1). Hook ids and parameters are data; semantics live in RunResolver / ScrapeRules.

static var DEFS: Dictionary = {
	&"overclock": {"name": "Overclock", "rarity": 0, "price": 7, "unlock": 0, "hook": &"add_mult", "n": 3, "text": "+3 Mult."},
	&"cache_line": {"name": "Turbo Cache", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_points", "n": 20, "text": "+20 Points."},
	&"duo": {"name": "Twin Process", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_mult_if_pair", "n": 5, "text": "+5 Mult if the combination contains matching ranks."},
	&"black_hat": {"name": "Force Amplifier", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_mult_per_suit", "n": 2, "suit": 0, "text": "Each scoring Force gives +2 Mult."},
	&"crowbar": {"name": "Crowbar", "rarity": 1, "price": 9, "unlock": 0, "hook": &"scrape_discount_pct", "n": 40, "text": "Scrape Costs -40% (round down to 5)."},
	&"backdoor": {"name": "Backdoor", "rarity": 1, "price": 9, "unlock": 0, "hook": &"defense_discount_pct", "n": 40, "text": "Database defense -40% (round to 5)."},
	&"spillway": {"name": "Spillway", "rarity": 1, "price": 9, "unlock": 30, "hook": &"overflow_x", "n": 260, "text": "Database overflow to the Main Server x2.6."},
	&"laundromat": {"name": "Laundromat", "rarity": 1, "price": 9, "unlock": 30, "hook": &"level_creds", "n": 5, "text": "+5 Creds at the end of every level."},
	&"overdrive": {"name": "Overdrive", "rarity": 2, "price": 11, "unlock": 60, "hook": &"x_mult", "n": 175, "text": "x1.75 Mult."},
	&"ghost_protocol": {"name": "Ghost Protocol", "rarity": 2, "price": 10, "unlock": 60, "hook": &"ignore_first_sub", "n": 3, "text": "The first 3 subroutines that would fire each run are ignored."},
}

## Daemon ids in definition order (stable for seeded picks).
static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in DEFS:
		out.append(k)
	return out

static func def(daemon_id: StringName) -> Dictionary:
	return DEFS[daemon_id]

static func sell_price(daemon_id: StringName) -> int:
	return int(DEFS[daemon_id]["price"]) / 2
