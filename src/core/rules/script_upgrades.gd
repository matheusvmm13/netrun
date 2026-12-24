class_name ScriptUpgrades
extends RefCounted
## Script upgrades: each one adds Points and Mult to one Script for the rest of the Job. The offer is always for the
## Script the player has run most, so the build follows how they already play.

const VERSION := 10
const MAX_PER_JOB := 3
static var POINTS := 20
static var MULT := 3
static var PRICE := 5


static func active(job: JobState) -> bool:
	return Rewards.active(job) and job.route_version >= VERSION


static func upgrades(job: JobState, combo: int) -> int:
	return int(job.script_levels.get(combo, 0))


## Upgrades in the whole Job, over every Script.
static func total(job: JobState) -> int:
	var n := 0
	for combo: int in job.script_levels:
		n += upgrades(job, combo)
	return n


static func base_points(job: JobState, combo: int) -> int:
	return Combos.base_points(combo) + POINTS * upgrades(job, combo)


static func base_mult(job: JobState, combo: int) -> int:
	return Combos.base_mult(combo) + MULT * upgrades(job, combo)


## "Echo", or "Echo Lv 2" once it is upgraded.
static func title(job: JobState, combo: int) -> String:
	var name := Combos.combo_name(combo) if not job.protocols else String(Protocols.SCRIPTS[combo])
	var n := upgrades(job, combo)
	return name if n == 0 else "%s Lv %d" % [name, n + 1]


## What the next upgrade does, in exact numbers.
static func change(job: JobState, combo: int) -> String:
	return "%d Points × %d Mult becomes %d Points × %d Mult" % [base_points(job, combo), base_mult(job, combo),
		base_points(job, combo) + POINTS, base_mult(job, combo) + MULT]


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
	job.script_levels[combo] = upgrades(job, combo) + 1
	return upgrades(job, combo) + 1
