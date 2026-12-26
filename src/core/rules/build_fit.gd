class_name BuildFit
extends RefCounted
## Which build a Job leans towards, and what fits it. Offers use this so a started build can come together.
## There are three: matching ranks, sequences, and one protocol.

const VERSION := 11
const MATCHING := &"matching"
const SEQUENCE := &"sequence"
const PROTOCOL := &"protocol"
const FAMILIES: Array[StringName] = [MATCHING, SEQUENCE, PROTOCOL]
const NAMES := {MATCHING: "Matching", SEQUENCE: "Sequence", PROTOCOL: "One protocol"}
const MEMBERS := {MATCHING: "every Script with matching ranks", SEQUENCE: "Chain, Pipeline and Singularity",
	PROTOCOL: "Stream and Bandwidth"}
const FITS := "FITS YOUR BUILD"
const SEQUENCES: Array[int] = [Protocols.CHAIN, Combos.STRAIGHT, Combos.STRAIGHT_FLUSH]
const ONE_PROTOCOL: Array[int] = [Protocols.STREAM, Combos.FLUSH]
## What each sign of a build weighs: an installed Daemon, a Script upgrade, and one Run of a Script.
const DAEMON_WEIGHT := 3
const UPGRADE_WEIGHT := 2


static func active(job: JobState) -> bool:
	return ScriptUpgrades.active(job) and job.route_version >= VERSION


## Ping belongs to no build.
static func family_of(combo: int) -> StringName:
	if SEQUENCES.has(combo):
		return SEQUENCE
	if ONE_PROTOCOL.has(combo):
		return PROTOCOL
	return MATCHING if Combos.contains_pair(combo) else &""


## The build so far, or an empty name before the first sign of one. A tie keeps the earlier family.
static func lean(job: JobState) -> StringName:
	var weight := {MATCHING: 0, SEQUENCE: 0, PROTOCOL: 0}
	for id in job.daemons:
		var family := StringName(DaemonCatalogue.for_job(job, id).get("family", &""))
		if weight.has(family):
			weight[family] += DAEMON_WEIGHT
	for combo: int in job.script_plays:
		var family := family_of(combo)
		if weight.has(family):
			weight[family] += int(job.script_plays[combo])
	for combo: int in job.script_levels:
		var family := family_of(combo)
		if weight.has(family):
			weight[family] += UPGRADE_WEIGHT * int(job.script_levels[combo])
	var best := &""
	for family in FAMILIES:
		if weight[family] > int(weight.get(best, 0)):
			best = family
	return best


## The protocol a one-protocol build collects: its Daemon's, or else the most common one in the deck.
static func suit(job: JobState) -> int:
	for id in job.daemons:
		var def := DaemonCatalogue.for_job(job, id)
		if def.has("suit"):
			return def.suit
	var count := [0, 0, 0, 0]
	for card in job.deck:
		count[card.suit] += 1
	return count.find(count.max())


## Daemons without a family reward any build that commits to one Script.
static func daemon_fits(job: JobState, id: StringName) -> bool:
	var family := lean(job)
	var def := DaemonCatalogue.for_job(job, id)
	if family == &"" or not def.has("family"):
		return false
	if def.family == family:
		return not def.has("suit") or def.suit == suit(job)
	return def.family == &"any"


## Whether a reward or Market option fits: {"daemon"}, {"card"} or {"script"}, which always follows the build.
static func option_fits(job: JobState, option: Dictionary) -> bool:
	if job == null or not active(job):
		return false
	if option.has("daemon"):
		return daemon_fits(job, option.daemon)
	return option.has("card") and card_fits(job, option.card.rank, option.card.suit)


static func card_fits(job: JobState, rank: int, card_suit: int) -> bool:
	match lean(job):
		MATCHING:
			return _ranks(job, rank) >= 2
		SEQUENCE:
			var near := 0
			for other in range(rank - 2, rank + 3):
				if other != rank and _ranks(job, 14 if other == 1 else other) > 0:
					near += 1
			return _ranks(job, rank) <= 1 and near >= 3
		PROTOCOL:
			return card_suit == suit(job)
	return false


static func _ranks(job: JobState, rank: int) -> int:
	return job.deck.filter(func(c: CardInstance) -> bool: return c.rank == rank).size()


## Swaps the last cards of an offer until `wanted` of them fit the build. Special cards stay special.
static func steer_cards(job: JobState, offered: Array[StringName], stream: StringName, wanted := 1) -> Array[StringName]:
	if not active(job) or lean(job) == &"":
		return offered
	var fits := func(id: StringName) -> bool:
		var e := CardCatalogue.entry(id)
		return card_fits(job, e.rank, e.suit)
	for i in range(offered.size() - 1, -1, -1):
		if offered.filter(fits).size() >= wanted:
			break
		if fits.call(offered[i]):
			continue
		var pool: Array[StringName] = []
		if CardCatalogue.is_special(offered[i]):
			pool = CardCatalogue.unlocked_specials(job.unlocked_cards)
			pool = pool.filter(func(id: StringName) -> bool: return fits.call(id) and not offered.has(id))
		if pool.is_empty():
			pool = CardCatalogue.regular_ids().filter(func(id: StringName) -> bool: return fits.call(id) and not offered.has(id))
		if not pool.is_empty():
			offered[i] = pool[job.rng.randi_range(stream, 0, pool.size() - 1)]
	return offered
