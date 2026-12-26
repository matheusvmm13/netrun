class_name DaemonCatalogue
extends RefCounted
## Daemons (GDD 9.1). Hook ids and parameters are data; semantics live in RunResolver / ScrapeRules.

static var DEFS: Dictionary = {
	&"overclock": {"name": "Overclock", "rarity": 0, "price": 7, "unlock": 0, "hook": &"add_mult", "n": 3, "text": "+3 Mult."},
	&"cache_line": {"name": "Turbo Cache", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_points", "n": 20, "text": "+20 Points."},
	&"duo": {"name": "Twin Process", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_mult_if_pair", "n": 5, "text": "+5 Mult if the Script contains matching ranks."},
	&"black_hat": {"name": "Force Amplifier", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_mult_per_suit", "n": 2, "suit": 0, "text": "Each scoring Force gives +2 Mult."},
	&"crowbar": {"name": "Crowbar", "rarity": 1, "price": 9, "unlock": 0, "hook": &"scrape_discount_pct", "n": 40, "text": "Scrape Costs -40% (round down to 5)."},
	&"backdoor": {"name": "Backdoor", "rarity": 1, "price": 9, "unlock": 0, "hook": &"defense_discount_pct", "n": 40, "text": "Database defense -40% (round to 5)."},
	&"spillway": {"name": "Spillway", "rarity": 1, "price": 9, "unlock": 30, "hook": &"overflow_x", "n": 260, "text": "Database overflow to the Main Server x2.6."},
	&"laundromat": {"name": "Laundromat", "rarity": 1, "price": 9, "unlock": 30, "hook": &"level_creds", "n": 5, "text": "+5 Creds at the end of every Server."},
	&"overdrive": {"name": "Overdrive", "rarity": 2, "price": 11, "unlock": 60, "hook": &"x_mult", "n": 175, "text": "x1.75 Mult."},
	&"ghost_protocol": {"name": "Ghost Protocol", "rarity": 2, "price": 10, "unlock": 60, "hook": &"ignore_first_sub", "n": 3, "text": "Interrupt the first 3 ICE effects each Run."},
}

## Since route version 11 scoring Daemons pay off inside a build. `family` names the build (see BuildFit), and
## "any" rewards every build that commits to one Script.
static var BUILD_DEFS: Dictionary = {
	&"overclock": {"name": "Overclock", "rarity": 0, "price": 7, "unlock": 0, "hook": &"add_mult_per_play", "n": 1, "max": 4, "family": &"any",
		"text": "+1 Mult for each earlier Run of the same Script this Job, up to +4."},
	&"cache_line": {"name": "Turbo Cache", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_points_per_suit", "n": 8, "suit": 3, "family": &"protocol",
		"text": "Each scoring Cache gives +8 Points."},
	&"duo": {"name": "Twin Process", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_mult_if_family", "n": 3, "family": &"matching",
		"text": "+3 Mult if the Script contains matching ranks."},
	&"packet_train": {"name": "Packet Train", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_mult_if_family", "n": 3, "family": &"sequence",
		"text": "+3 Mult if the Script is a sequence: Chain, Pipeline or Singularity."},
	&"black_hat": {"name": "Force Amplifier", "rarity": 0, "price": 6, "unlock": 0, "hook": &"add_mult_per_suit", "n": 1, "suit": 0, "family": &"protocol",
		"text": "Each scoring Force gives +1 Mult."},
	&"splitter": {"name": "Signal Splitter", "rarity": 1, "price": 8, "unlock": 0, "hook": &"protocol_extra", "n": 1, "family": &"protocol",
		"text": "Protocols that are running count 1 extra card, up to x5."},
	&"overdrive": {"name": "Overdrive", "rarity": 2, "price": 11, "unlock": 60, "hook": &"x_mult_if_upgraded", "n": 150, "family": &"any",
		"text": "x1.5 Mult if the Script is upgraded."},
}

## Daemon ids in definition order (stable for seeded picks). Packet Train and Signal Splitter exist only under the build rules.
static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in DEFS:
		out.append(k)
	for k in BUILD_DEFS:
		if not DEFS.has(k):
			out.append(k)
	return out

## The rules the live demo plays, for every screen.
static func def(daemon_id: StringName) -> Dictionary:
	return BUILD_DEFS.get(daemon_id, DEFS.get(daemon_id, {}))

## The rules of this Job, so older Jobs replay as they were played.
static func for_job(job: JobState, daemon_id: StringName) -> Dictionary:
	return def(daemon_id) if BuildFit.active(job) or not DEFS.has(daemon_id) else DEFS[daemon_id]

static func sell_price(daemon_id: StringName) -> int:
	return int(def(daemon_id)["price"]) / 2
