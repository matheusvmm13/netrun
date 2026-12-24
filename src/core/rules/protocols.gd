class_name Protocols
extends RefCounted
## Script rules are opt-in for old replays and the historical balance suite.
const NAMES := ["Force", "Ghost", "Logic", "Cache"]
const TRAITS := ["Each scoring Force adds 3 points.", "Two scoring Ghost cards interrupt one ICE effect.",
	"Two scoring Logic cards add 1 Mult.", "Two scoring Cache cards earn 1 Cred."]
const SCRIPTS := ["Ping", "Echo", "Double Echo", "Fork", "Pipeline", "Bandwidth",
	"Trinity", "Swarm", "Singularity", "Cascade", "Nexus", "Supernova", "Chain", "Stream"]
const CHAIN := 12
const STREAM := 13
const CORPS := ["Aurum Trust", "Vigil Industries", "Helix Dominion", "Eidolon"]
const DEMO_CORP := "Aurum Trust"
const ALERTS := ["", "Lose 1 discard", "Draw 1 fewer card", "Lose up to 3 Creds"]


static func corp_name(job: JobState, server: int) -> String:
	if job != null and DiscoveryRules.active(job):
		return DEMO_CORP
	return CORPS[clampi(server, 1, CORPS.size()) - 1]

## Before route version 6, selecting either card granted an Interrupt.
const OLD_BREAKERS: Array[StringName] = [&"breaker", &"shielded"]

static func evaluate(cards: Array, wilds := true) -> ComboResult:
	var result := HandEvaluator.evaluate(cards, wilds)
	if cards.size() == 3 and result.combo == Combos.HIGH_CARD:
		var low := 15
		var high := 0
		for c in cards:
			low = mini(low, c.rank)
			high = maxi(high, c.rank)
		if high - low == 2:
			result.combo = CHAIN
			result.scoring.assign([0, 1, 2])
	elif cards.size() == 4 and result.combo < Combos.FOUR_OF_A_KIND:
		var suit := -1
		for c in cards:
			if wilds and HandEvaluator.is_wild(c):
				continue
			if suit >= 0 and suit != c.suit:
				return result
			suit = c.suit
		result.combo = STREAM
		result.scoring.assign([0, 1, 2, 3])
	return result

## Route version 6: an Interrupt needs its cards to score, and ICE can suppress it.
static func scoring_only(job: JobState) -> bool:
	return job.protocols and job.rig and job.routes and job.route_version >= 6


## Route version 9: a Chameleon that ICE suppresses is no longer wild for the Script.
static func wild_needs_effect(job: JobState) -> bool:
	return Rewards.active(job) and job.route_version >= 9


## Interrupts from the Script and its scoring cards. `locked` cards lost their protocol and
## `active` marks the card effects that still work, both by scoring position.
static func scoring_breaks(cards: Array, scoring: Array[int], combo: int, active: Array[bool] = [],
		locked: Array[bool] = [], report: RunComputation = null) -> int:
	var types := {}
	var count := 0
	for k in scoring.size():
		var c: CardInstance = cards[scoring[k]]
		if locked.is_empty() or not locked[k]:
			types[c.suit] = int(types.get(c.suit, 0)) + 1
		if c.effect_id == &"breaker" and (active.is_empty() or active[k]):
			count += 1
	var ghosts := int(types.get(CardInstance.HEARTS, 0)) >= 2
	if report != null:
		report.ghost_interrupt = ghosts
		report.full_set_interrupt = types.size() == 4
	return count + int(ghosts) + int(types.size() == 4) + int(combo in [CHAIN, STREAM])


## Rules of older protocol Jobs: every selected card counts.
static func break_count(cards: Array, combo: int, report: RunComputation = null) -> int:
	var types := {}
	var count := 0
	for c in cards:
		types[c.suit] = int(types.get(c.suit, 0)) + 1
		if OLD_BREAKERS.has(c.effect_id):
			count += 1
	var ghosts := int(types.get(CardInstance.HEARTS, 0)) >= 2
	if report != null:
		report.ghost_interrupt = ghosts
		report.full_set_interrupt = types.size() == 4
	if ghosts:
		count += 1
	if types.size() == 4:
		count += 1
	if combo in [CHAIN, STREAM]:
		count += 1
	return count

## Security fires on this Run.
const SECURITY_RUN := 3
## Security hardens the Database that runs it, so cancelling it costs Power.
static var MARKED_DEFENSE_PCT := 150


## Route version 7: one Database per Server can cancel Security.
static func counterplay(job: JobState) -> bool:
	return Rewards.active(job) and job.route_version >= 7


## Marks the Database that is open from the start, so the counterplay is always within reach.
static func mark_security(level: LevelState) -> void:
	if level.index == 1:
		return
	for db in level.databases:
		if db.is_open():
			db.marked = true
			db.defense = IceCatalogue.round5(db.defense * MARKED_DEFENSE_PCT)
			return


## The marked Database while breaching it still cancels Security, or null.
static func security_node(level: LevelState) -> TargetNode:
	if level.security_cancelled or level.runs_total - level.runs_left >= SECURITY_RUN - 1:
		return null
	for db in level.databases:
		if db.marked and db.is_open():
			return db
	return null


static func pulse(level: LevelState) -> bool:
	return level.index > 1 and not level.security_cancelled and level.runs_total - level.runs_left == SECURITY_RUN - 1

static func forecast(level: LevelState) -> String:
	if level.index == 1:
		return "Hidden Databases boot when you meet their condition."
	if level.security_cancelled:
		return "Security cancelled"
	if level.runs_total - level.runs_left > 2:
		return "Security resolved"
	return ("SECURITY · NEXT RUN\n" if pulse(level) else "SECURITY · RUN 3\n") + ALERTS[level.index - 1]
