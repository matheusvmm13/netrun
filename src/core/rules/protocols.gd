class_name Protocols
extends RefCounted
## Script rules are opt-in for old replays and the historical balance suite.
const NAMES := ["Force", "Ghost", "Logic", "Cache"]
const TRAITS := ["Each scoring Force adds 3 points.", "Two selected Ghost cards interrupt one Subroutine.",
	"Two scoring Logic cards add 1 Mult.", "Two scoring Cache cards earn 1 Cred."]
const SCRIPTS := ["Ping", "Echo", "Double Echo", "Fork", "Pipeline", "Bandwidth",
	"Trinity", "Swarm", "Singularity", "Cascade", "Nexus", "Supernova", "Chain", "Stream"]
const CHAIN := 12
const STREAM := 13
const CORPS := ["Aurum Trust", "Vigil Industries", "Helix Dominion", "Eidolon"]
const ALERTS := ["Training link  /  No pulse", "Sweep  /  Lose 1 discard", "Splice  /  Draw 1 fewer", "Audit  /  Lose 3 Creds"]
const BREAKERS := {&"breaker": "Zero Day", &"shielded": "Ghost Key"}

static func evaluate(cards: Array) -> ComboResult:
	var result := HandEvaluator.evaluate(cards)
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
			if HandEvaluator.is_wild(c):
				continue
			if suit >= 0 and suit != c.suit:
				return result
			suit = c.suit
		result.combo = STREAM
		result.scoring.assign([0, 1, 2, 3])
	return result

static func break_count(cards: Array, combo: int, report: RunComputation = null) -> int:
	var types := {}
	var count := 0
	for c in cards:
		types[c.suit] = int(types.get(c.suit, 0)) + 1
		if BREAKERS.has(c.effect_id):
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

static func pulse(level: LevelState) -> bool:
	return level.index > 1 and level.runs_total - level.runs_left == 2

static func forecast(level: LevelState) -> String:
	if level.index == 1:
		return "Probe  /  Score on Main to map a node."
	if level.runs_total - level.runs_left > 2:
		return "Pulse spent"
	return ("NOW   " if pulse(level) else "RUN 3   ") + ALERTS[level.index - 1]
