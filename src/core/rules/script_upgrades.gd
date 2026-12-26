class_name ScriptUpgrades
extends RefCounted
## Script upgrades: each one adds Points and Mult to one Script for the rest of the Job. The offer is always for the
## Script the player has run most, so the build follows how they already play.

const VERSION := 10
const MAX_PER_JOB := 3
static var POINTS := 20
static var MULT := 3
static var PRICE := 5
## Since route version 11 an upgrade adds a share of the Script's own base, so a rare Script stays ahead of an easy one.
static var POINTS_PCT := 50
static var MULT_PCT := 50


static func active(job: JobState) -> bool:
	return Rewards.active(job) and job.route_version >= VERSION


## Since route version 11 an upgrade counts for every Script of its build, so any hand of the build gets stronger.
static func upgrades(job: JobState, combo: int) -> int:
	var family := BuildFit.family_of(combo) if BuildFit.active(job) else &""
	if family == &"":
		return int(job.script_levels.get(combo, 0))
	var n := 0
	for other: int in job.script_levels:
		if BuildFit.family_of(other) == family:
			n += int(job.script_levels[other])
	return n


## Upgrades in the whole Job, over every Script.
static func total(job: JobState) -> int:
	var n := 0
	for combo: int in job.script_levels:
		n += int(job.script_levels[combo])
	return n


static func base_points(job: JobState, combo: int) -> int:
	return _points_at(job, combo, upgrades(job, combo))


static func base_mult(job: JobState, combo: int) -> int:
	return _mult_at(job, combo, upgrades(job, combo))


static func _points_at(job: JobState, combo: int, n: int) -> int:
	var base := Combos.base_points(combo)
	return base + (ceili(base * POINTS_PCT * n / 100.0) if BuildFit.active(job) else POINTS * n)


static func _mult_at(job: JobState, combo: int, n: int) -> int:
	var base := Combos.base_mult(combo)
	return base + (ceili(base * MULT_PCT * n / 100.0) if BuildFit.active(job) else MULT * n)


## "Echo", or "Echo Lv 2" once it is upgraded.
static func title(job: JobState, combo: int) -> String:
	var name := Combos.combo_name(combo) if not job.protocols else String(Protocols.SCRIPTS[combo])
	var n := upgrades(job, combo)
	return name if n == 0 else "%s Lv %d" % [name, n + 1]


## "Matching build" for the Scripts an upgrade lifts together, or the Script's own name.
static func target_name(job: JobState, combo: int) -> String:
	var family := BuildFit.family_of(combo) if BuildFit.active(job) else &""
	return Protocols.SCRIPTS[combo] if family == &"" else "%s build" % BuildFit.NAMES[family]


## Which Scripts an upgrade lifts, or an empty text when it is only the one named.
static func reach(job: JobState, combo: int) -> String:
	var family := BuildFit.family_of(combo) if BuildFit.active(job) else &""
	return "" if family == &"" else "Lifts %s." % BuildFit.MEMBERS[family]


## What the next upgrade does, in exact numbers.
static func change(job: JobState, combo: int, short := false) -> String:
	return ("%d × %d becomes %d × %d" if short else "%d Points × %d Mult becomes %d Points × %d Mult") % [base_points(job, combo), base_mult(job, combo),
		_points_at(job, combo, upgrades(job, combo) + 1), _mult_at(job, combo, upgrades(job, combo) + 1)]


## The most played Script of the Job, or -1 before the first Run. A tie goes to the stronger Script.
static func favourite(job: JobState) -> int:
	var best := -1
	for combo: int in job.script_plays:
		if best < 0 or _rank(job, combo) > _rank(job, best):
			best = combo
	return best


static func _rank(job: JobState, combo: int) -> Array:
	return [int(job.script_plays[combo]), Combos.base_points(combo) * Combos.base_mult(combo), combo]


static func can_upgrade(job: JobState) -> bool:
	return active(job) and total(job) < MAX_PER_JOB and favourite(job) >= 0


## Adds one level and returns the Script's new level (a Script starts at level 1).
static func apply(job: JobState, combo: int) -> int:
	# Stored per Script: upgrades() adds up the build.
	job.script_levels[combo] = int(job.script_levels.get(combo, 0)) + 1
	return upgrades(job, combo) + 1
