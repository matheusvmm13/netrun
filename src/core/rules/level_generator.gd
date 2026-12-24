class_name LevelGenerator
extends RefCounted
## Seeded level generation (GDD 10.2): Main Server, Databases, ICE, hidden Salvage.

const MAX_ATTEMPTS: int = 200
const REFERENCE_HANDS: Array = [
	["8S", "8H"], ["9S", "9H", "5D", "5C"], ["5S", "6H", "7D", "8C", "9S"], ["2H", "4H", "6H", "8H", "TH"], ["7S", "7H", "7D"],
]

static func generate(job: JobState, index: int) -> LevelState:
	var ldef: Dictionary = LevelTable.level(index).duplicate()
	ldef["target"] = LevelTable.target_for(job, index)
	if DiscoveryRules.active(job):
		ldef["db_count"] = LevelTable.DEMO_DB_COUNT[index - 1]
		if index >= 3:
			ldef["db_tiers"] = {"pool": [1, 1, 1]}
	var plan: Array = []
	for attempt in MAX_ATTEMPTS:
		plan = _plan(job, ldef, index)
		if _plan_ok(plan, ldef):
			break
	return _instantiate(job, ldef, index, plan)

static func _weighted_tier(job: JobState, weights: Array) -> int:
	return job.rng.weighted_index(&"level_gen", weights) + 1

static func _ice_candidates(tier: int, db_tier: int, main: bool, exclude: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in IceCatalogue.ids():
		var d: Dictionary = IceCatalogue.DEFS[id]
		if int(d["tier"]) != tier or bool(d.get("boss_only", false)) or exclude.has(id):
			continue
		if main and not bool(d["guards_main"]):
			continue
		if id == &"kill_switch" and db_tier < 2:
			continue
		out.append(id)
	return out

static func _roll_ice(job: JobState, ldef: Dictionary, db_tier: int, main: bool, tier: int, exclude: Array) -> Dictionary:
	var ice_tier: int = tier
	var cands: Array[StringName] = _ice_candidates(ice_tier, db_tier, main, exclude)
	var guard: int = 0
	while cands.is_empty() and guard < 3:
		ice_tier = _weighted_tier(job, ldef["ice_tier_weights"])
		cands = _ice_candidates(ice_tier, db_tier, main, exclude)
		guard += 1
	if cands.is_empty():
		cands = _ice_candidates(1, db_tier, main, [])
	var id: StringName = cands[job.rng.randi_range(&"level_gen", 0, cands.size() - 1)]
	var spec: Dictionary = {"ice_id": id, "suit": -1}
	for sub in IceCatalogue.DEFS[id]["subs"]:
		if sub["id"] == &"SUIT_LOCK":
			spec["suit"] = job.rng.randi_range(&"level_gen", 0, 3)
	return spec

static func _plan(job: JobState, ldef: Dictionary, index: int) -> Array:
	var rng: SeededRng = job.rng
	var counts: Array = ldef["db_count"]
	var n_db: int = rng.randi_range(&"level_gen", int(counts[0]), int(counts[1]))
	var tiers: Array[int] = []
	var tier_def: Variant = ldef["db_tiers"]
	for i in n_db:
		if tier_def is Array:
			tiers.append(int(tier_def[i % tier_def.size()]))
		else:
			tiers.append(rng.weighted_index(&"level_gen", tier_def["pool"]) + 1)
	var free_idx: int = -1
	if bool(ldef["free_tier1_db"]):
		free_idx = tiers.find(1)
	var plan: Array = []
	for i in n_db:
		plan.append({"tier": tiers[i], "ice": []})
	var eligible: Array[int] = []
	for i in n_db:
		if i != free_idx:
			eligible.append(i)
	var ice_range: Array = ldef["db_ice"]
	var total: int = rng.randi_range(&"level_gen", int(ice_range[0]), int(ice_range[1]))
	total = mini(total, eligible.size() * LevelTable.MAX_ICE_PER_TARGET)
	for k in total:
		var open: Array[int] = []
		for i in eligible:
			if plan[i]["ice"].size() < LevelTable.MAX_ICE_PER_TARGET:
				open.append(i)
		var di: int = open[rng.randi_range(&"level_gen", 0, open.size() - 1)]
		var tier: int = _weighted_tier(job, ldef["ice_tier_weights"])
		var present: Array = plan[di]["ice"].map(func(s: Dictionary) -> StringName: return s["ice_id"])
		plan[di]["ice"].append(_roll_ice(job, ldef, int(plan[di]["tier"]), false, tier, present))
	var main_ice: Array = []
	for t in ldef["main_ice_tiers"]:
		main_ice.append(_roll_ice(job, ldef, 0, true, int(t), main_ice.map(func(s: Dictionary) -> StringName: return s["ice_id"])))
	if bool(ldef["black_ice"]):
		main_ice.append({"ice_id": &"black_ice", "suit": -1})
	plan.append({"tier": 0, "ice": main_ice, "main": true})
	return plan

static func _plan_ok(plan: Array, ldef: Dictionary) -> bool:
	var target: int = int(ldef["target"])
	var main_entry: Dictionary = plan[plan.size() - 1]
	var cost_sum: int = 0
	for spec: Dictionary in main_entry["ice"]:
		cost_sum += IceCatalogue.scrape_cost(spec["ice_id"], target)
	if cost_sum * 100 > target * LevelTable.MAIN_ICE_COST_CAP_PCT:
		return false
	for entry: Dictionary in plan:
		if entry["ice"].is_empty():
			continue
		if not _survivable(entry["ice"], ldef):
			return false
	return true

## The reference hands with every suit shifted by `rotation` (0-3), so no suit is favoured by the check.
static func reference_hands(rotation: int = 0) -> Array:
	var out: Array = []
	for hand: Array in REFERENCE_HANDS:
		var cards: Array = []
		for spec_str in hand:
			var spec: String = String(spec_str)
			var suit_index: int = (CardInstance.SUIT_LETTERS.find(spec[1]) + rotation) % 4
			cards.append(CardInstance.parse(spec[0] + CardInstance.SUIT_LETTERS[suit_index]))
		out.append(cards)
	return out

## Survivability check (GDD 10.2): on the reference hands all ICE on one target remove at most 50% of the
## Hand Score. Summed over the four suit rotations of the reference hands, so a SUIT LOCK is judged on average.
static func _survivable(specs: Array, ldef: Dictionary) -> bool:
	var job := JobState.new()
	var level := LevelState.new()
	level.target_score = int(ldef["target"])
	var node := TargetNode.new()
	var uid: int = 1
	for spec: Dictionary in specs:
		var ice := IceInstance.new()
		ice.uid = uid
		uid += 1
		ice.ice_id = spec["ice_id"]
		for sub: Dictionary in IceCatalogue.DEFS[spec["ice_id"]]["subs"]:
			if sub["id"] == &"SEVER":
				continue
			var copy: Dictionary = sub.duplicate()
			if sub["id"] == &"SUIT_LOCK":
				copy["suit"] = spec["suit"]
			ice.subs.append(copy)
		node.ice.append(ice)
	return loss_pct_on_reference_hands(job, level, node) <= LevelTable.SURVIVABILITY_MAX_LOSS_PCT

static func loss_pct_on_reference_hands(job: JobState, level: LevelState, node: TargetNode) -> float:
	var unguarded: int = 0
	var lost: int = 0
	for rotation in 4:
		for cards: Array in reference_hands(rotation):
			var comp: RunComputation = RunResolver.compute(job, level, node, cards)
			unguarded += comp.unguarded_score
			lost += comp.unguarded_score - comp.hand_score
	return 100.0 * lost / maxf(1.0, unguarded)

static func _make_ice(job: JobState, level: LevelState, spec: Dictionary) -> IceInstance:
	var d: Dictionary = IceCatalogue.DEFS[spec["ice_id"]]
	var ice := IceInstance.new()
	ice.uid = level.next_ice_uid
	level.next_ice_uid += 1
	ice.ice_id = spec["ice_id"]
	ice.ice_name = d["name"]
	ice.tier = int(d["tier"])
	ice.scrape_cost = IceCatalogue.scrape_cost(ice.ice_id, level.target_score)
	for sub: Dictionary in d["subs"]:
		var copy: Dictionary = sub.duplicate()
		if sub["id"] == &"SUIT_LOCK":
			copy["suit"] = spec["suit"]
		ice.subs.append(copy)
	if d.has("hunt") and Protocols.scoring_only(job):
		ice.subs.append({"id": IceCatalogue.HUNT, "n": int(d["hunt"])})
	var sal: Dictionary = d["salvage"]
	ice.may_drop = int(sal["chance"]) > 0
	if ice.may_drop and job.rng.chance(&"salvage", int(sal["chance"])):
		ice.salvage_card = OfferGenerator.salvage_card(job, sal)
		if ice.salvage_card != null:
			ice.salvage_card.salvage = true
	return ice

static func _instantiate(job: JobState, ldef: Dictionary, index: int, plan: Array) -> LevelState:
	var level := LevelState.new()
	level.index = index
	level.level_name = ldef["name"]
	level.boss = bool(ldef["boss"])
	level.rule = ldef["rule"]
	level.target_score = int(ldef["target"])
	level.runs_total = int(ldef["runs"])
	level.runs_left = level.runs_total
	level.discards_total = int(ldef["discards"])
	level.discards_left = level.discards_total
	level.hand_size = LevelTable.HAND_SIZE
	level.base_reward = int(ldef["reward"])
	var names: Array = LevelTable.DB_NAMES.duplicate()
	job.rng.shuffle(&"level_gen", names)
	var next_uid: int = 1
	for entry: Dictionary in plan:
		var node := TargetNode.new()
		if entry.get("main", false):
			node.uid = TargetNode.MAIN_ID
			node.is_main = true
			node.node_name = level.level_name
			level.main = node
		else:
			node.uid = next_uid
			next_uid += 1
			node.tier = int(entry["tier"])
			node.node_name = names[node.uid - 1]
			node.defense = LevelTable.defense_of(node.tier, level.target_score)
			level.databases.append(node)
		for spec: Dictionary in entry["ice"]:
			node.ice.append(_make_ice(job, level, spec))
	_apply_probe(level, ldef)
	if DiscoveryRules.active(job):
		DiscoveryRules.assign(job, level)
	if Protocols.counterplay(job):
		Protocols.mark_security(level)
	return level


## Probe: start with start_discovered Databases known (prefer a free tier I); the rest stay offline.
static func _apply_probe(level: LevelState, ldef: Dictionary) -> void:
	var start_n: int = int(ldef.get("start_discovered", level.databases.size()))
	for d in level.databases:
		d.discovered = false
	var remaining: int = clampi(start_n, 0, level.databases.size())
	for d in level.databases:
		if remaining <= 0:
			break
		if d.tier == 1 and d.ice.is_empty():
			d.discovered = true
			remaining -= 1
	for d in level.databases:
		if remaining <= 0:
			break
		if not d.discovered:
			d.discovered = true
			remaining -= 1
