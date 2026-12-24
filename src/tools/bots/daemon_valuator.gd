class_name DaemonValuator
extends RefCounted
## Prices a Daemon the way a competent player would: by how much it would raise the best Hand Score on sampled hands
## from the current deck, against a plain Main Server and against Main Servers guarded by typical tier II ICE.
## Daemons whose effect is not a Hand Score change (Scrape, Database, Cred effects) use fixed estimates in
## "percent of a Hand Score" so they compete on the same scale.

const GUARD_REFERENCES: Array[StringName] = [&"barrier", &"scrambler", &"leech"]
## Share of the Daemon's remaining life spent against a guarded Main Server, by the level it is bought for.
## Later shops are bought for levels where the Main Server is always guarded.
const GUARDED_WEIGHT_BY_LEVEL: Array[float] = [0.3, 0.6, 0.85, 1.0]


## Percent-of-Hand-Score equivalents for effects that do not show up in a hand sample, derived from the Daemon's
## own number so that buffing or nerfing it moves the bot's valuation.
## A Cred is worth about this many percent of a Hand Score to a player who still has shops ahead.
const FINAL_SHOP_LEVEL: int = 4
const CRED_PCT: float = 3.5

static func utility_pct(daemon_id: StringName, next_level: int = 2) -> float:
	var n: float = float(DaemonCatalogue.DEFS[daemon_id].get("n", 0))
	match daemon_id:
		&"crowbar":
			return n * 0.4
		&"backdoor":
			return n * 0.4
		&"spillway":
			return (n - 100.0) * 0.1
		&"laundromat":
			return n * float(maxi(0, FINAL_SHOP_LEVEL - next_level)) * CRED_PCT
	return 0.0

## Scores each Daemon set on the same sampled hands. Returns one number per set: the mean best Hand Score
## (plain Main Server blended with guarded ones), scaled by the fixed percent bonus of any utility Daemons in the set.
static func score_sets(job: JobState, sets: Array, rng: Pcg32, hands: int, next_level: int) -> Array[float]:
	var plain := TargetNode.new()
	plain.is_main = true
	var li: int = next_level
	var next_target: int = LevelTable.target_of(li, job.target_pct)
	var guarded_weight: float = GUARDED_WEIGHT_BY_LEVEL[li - 1]
	var guarded: Array[TargetNode] = []
	for ice_id in GUARD_REFERENCES:
		if li >= LevelTable.FINAL_LEVEL:
			break
		var node := TargetNode.new()
		node.is_main = true
		node.ice.append(_ref_ice(ice_id, next_target))
		guarded.append(node)
	if li >= 2:
		var boss_target: int = LevelTable.target_of(LevelTable.FINAL_LEVEL, job.target_pct)
		for ice_id in GUARD_REFERENCES:
			var boss_node := TargetNode.new()
			boss_node.is_main = true
			boss_node.ice.append(_ref_ice(ice_id, boss_target))
			boss_node.ice.append(_ref_ice(&"black_ice", boss_target))
			guarded.append(boss_node)
	var totals: Array[float] = []
	totals.resize(sets.size())
	totals.fill(0.0)
	var saved_level: LevelState = job.level
	var saved_daemons: Array[StringName] = job.daemons.duplicate()
	if job.level == null:
		job.level = LevelState.new()
	for n in hands:
		var cands: Array = PlayFinder.subsets(_sample_hand(job.deck, rng), job.protocols, Protocols.scoring_only(job))
		var ref: TargetNode = guarded[n % guarded.size()]
		for k in sets.size():
			job.daemons.assign(sets[k])
			totals[k] += (1.0 - guarded_weight) * _best(job, plain, cands) + guarded_weight * _best(job, ref, cands)
	job.daemons.assign(saved_daemons)
	job.level = saved_level
	for k in sets.size():
		var bonus: float = 0.0
		for id in sets[k]:
			bonus += utility_pct(id, li)
		totals[k] = totals[k] / float(maxi(1, hands)) * (1.0 + bonus / 100.0)
	return totals

static func _best(job: JobState, target: TargetNode, cands: Array) -> float:
	var plays: Array = PlayFinder.best_plays(job, target, cands, 4)
	return float(plays[0]["comp"].hand_score) if not plays.is_empty() else 0.0

static func _sample_hand(deck: Array, rng: Pcg32) -> Array:
	var pool: Array = deck.duplicate()
	var hand: Array = []
	for i in mini(LevelTable.HAND_SIZE, pool.size()):
		var pick: int = rng.bounded(pool.size())
		hand.append(pool[pick])
		pool.remove_at(pick)
	return hand

static func _ref_ice(ice_id: StringName, target: int) -> IceInstance:
	var d: Dictionary = IceCatalogue.DEFS[ice_id]
	var ice := IceInstance.new()
	ice.uid = 1
	ice.ice_id = ice_id
	ice.tier = int(d["tier"])
	ice.scrape_cost = IceCatalogue.scrape_cost(ice_id, target)
	for sub: Dictionary in d["subs"]:
		var copy: Dictionary = sub.duplicate()
		if sub["id"] == &"SUIT_LOCK":
			copy["suit"] = 1
		ice.subs.append(copy)
	return ice
