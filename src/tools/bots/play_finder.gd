class_name PlayFinder
extends RefCounted
## Enumerates candidate plays from the hand and Salvage slots for the bots.
## Demo candidates include defensive kickers; they are ranked by a cheap estimate and the best few go through the full pipeline.

const TOP_K: int = 8

static func pool(level: LevelState) -> Array:
	return level.hand + level.salvage

static func _estimate(cards: Array, cr: ComboResult, protocols: bool, job: JobState) -> int:
	var pts: int = Combos.base_points(cr.combo) if job == null else ScriptUpgrades.base_points(job, cr.combo)
	var mult: int = Combos.base_mult(cr.combo) if job == null else ScriptUpgrades.base_mult(job, cr.combo)
	var growing := ProtocolPower.active(job)
	var logic := 0
	var x: int = 1
	for i in cr.scoring:
		var c: CardInstance = cards[i]
		pts += c.points()
		if protocols and not growing:
			if c.suit == CardInstance.SPADES:
				pts += 3
			elif c.suit == CardInstance.DIAMONDS:
				logic += 1
		if c.effect_id != &"":
			var fx: Dictionary = CardCatalogue.EFFECTS[c.effect_id]
			match fx["hook"]:
				&"add_points":
					pts += int(fx["n"])
				&"add_mult":
					mult += int(fx["n"])
				&"x_mult":
					x *= int(fx["n"])
	if logic >= 2:
		mult += 1
	if growing:
		var counts := ProtocolPower.counts(job, cards, cr.scoring)
		for suit in 4:
			pts += ProtocolPower.points(job, suit, counts[suit])
			mult += ProtocolPower.mult(suit, counts[suit])
	return pts * mult * x

## Rank subsets before ICE. The Job, when given, supplies Script upgrades and growing protocols.
## Keep spare cards only when they can interrupt (older rules).
static func subsets(cards: Array, protocols := false, scoring_only := false, job: JobState = null) -> Array:
	var out: Array = []
	var n: int = cards.size()
	var idx: Array[int] = []
	_gen(cards, n, 0, idx, out, protocols, scoring_only, job)
	return out

static func _gen(cards: Array, n: int, start: int, idx: Array[int], out: Array, protocols: bool, scoring_only: bool, job: JobState) -> void:
	if not idx.is_empty():
		var chosen: Array = []
		for i in idx:
			chosen.append(cards[i])
		var cr: ComboResult = Protocols.evaluate(chosen) if protocols else HandEvaluator.evaluate(chosen)
		var interrupts := 0
		if scoring_only:
			interrupts = Protocols.scoring_breaks(chosen, cr.scoring, cr.combo, [], [], null, job)
		elif protocols:
			interrupts = Protocols.break_count(chosen, cr.combo)
		# Spare cards help only under the older rules, where they can interrupt.
		if cr.scoring.size() == chosen.size() or (interrupts > 0 and not scoring_only):
			out.append({"cards": chosen, "estimate": _estimate(chosen, cr, protocols, job), "interrupts": interrupts, "combo": cr.combo})
	if idx.size() == LevelTable.MAX_PLAY_CARDS:
		return
	for i in range(start, n):
		idx.append(i)
		_gen(cards, n, i + 1, idx, out, protocols, scoring_only, job)
		idx.pop_back()

## Best plays against a target by Hand Score, using the full pipeline on the top candidates.
static func best_plays(job: JobState, target: TargetNode, candidates: Array, top_k: int = TOP_K) -> Array:
	var ranked: Array = candidates.duplicate()
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["estimate"] > b["estimate"])
	# Include the strongest option at each interrupt count even below the cutoff.
	if job.protocols:
		var seen := {}
		var shortlist := ranked.slice(0, top_k)
		for candidate in ranked:
			var count: int = candidate.interrupts
			if not seen.has(count):
				seen[count] = true
				if not shortlist.has(candidate):
					shortlist.append(candidate)
		ranked = shortlist
		top_k = ranked.size()
	var results: Array = []
	for i in mini(top_k, ranked.size()):
		var cards: Array = ranked[i]["cards"]
		var comp: RunComputation = RunResolver.compute(job, job.level, target, cards)
		results.append({"cards": cards, "comp": comp})
	results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["comp"].hand_score > b["comp"].hand_score)
	return results

## Candidate keep-sets: the best play, pairs/trips, a flush or straight draw, the two best cards.
static func keep_sets(hand: Array, protocols := false, job: JobState = null) -> Array:
	var sets: Array = []
	var by_rank: Dictionary = {}
	var by_suit: Dictionary = {}
	for c: CardInstance in hand:
		by_rank[c.rank] = by_rank.get(c.rank, 0) + 1
		by_suit[c.suit] = by_suit.get(c.suit, 0) + 1
	var plays: Array = PlayFinder.subsets(hand, protocols, false, job)
	plays.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["estimate"] > b["estimate"])
	if not plays.is_empty():
		sets.append(plays[0]["cards"])
	var multi: Array = []
	for c: CardInstance in hand:
		if by_rank[c.rank] >= 2 or c.has_effect():
			multi.append(c)
	sets.append(multi)
	for suit in by_suit:
		if by_suit[suit] >= 3:
			sets.append(hand.filter(func(c: CardInstance) -> bool: return c.suit == suit))
	for lo in range(1, 11):
		var window: Array = []
		var seen: Dictionary = {}
		for c: CardInstance in hand:
			var r: int = 1 if c.rank == 14 and lo == 1 else c.rank
			if r >= lo and r <= lo + 4 and not seen.has(r):
				seen[r] = true
				window.append(c)
		if window.size() >= 4:
			sets.append(window)
	var by_points: Array = hand.duplicate()
	by_points.sort_custom(func(a: CardInstance, b: CardInstance) -> bool: return a.points() > b.points())
	sets.append(by_points.slice(0, 2))
	sets.append([])
	return sets

static func uids(cards: Array) -> Array:
	var out: Array = []
	for c: CardInstance in cards:
		out.append(c.uid)
	return out

static func uids_of_ice(ices: Array) -> Array:
	var out: Array = []
	for i: IceInstance in ices:
		out.append(i.uid)
	return out
