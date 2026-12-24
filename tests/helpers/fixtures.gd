class_name TestFixtures
extends RefCounted
## Builders for hand-made job and level states used by the unit tests.

## Starts a demo Job and skips the Jack In pick, so the test begins on the first Server's board.
static func start_past_jack_in(flow: RunFlow, seed_value: int) -> void:
	flow.start_job(seed_value)
	if flow.engine.job.phase == JobState.Phase.AWAITING_DATA:
		flow._on_picked(-1)

static func job(daemons: Array = [], seed_value: int = 1, creds: int = 10) -> JobState:
	var j := JobState.new()
	j.seed_value = seed_value
	j.rng = SeededRng.new(seed_value)
	j.unlocked_cards = Unlocks.cards()
	j.unlocked_daemons = Unlocks.daemons()
	j.creds = creds
	for d in daemons:
		j.daemons.append(StringName(d))
	return j

static func level(target: int = 600, rule: StringName = &"", runs: int = 4) -> LevelState:
	var l := LevelState.new()
	l.index = 1
	l.target_score = target
	l.rule = rule
	l.runs_total = runs
	l.runs_left = runs
	l.discards_left = 3
	l.main = TargetNode.new()
	l.main.is_main = true
	return l

## ICE built from the catalogue with the scrape cost for the level target.
static func ice(ice_id: StringName, uid: int, target: int, suit: int = 1) -> IceInstance:
	var d: Dictionary = IceCatalogue.DEFS[ice_id]
	var i := IceInstance.new()
	i.uid = uid
	i.ice_id = ice_id
	i.ice_name = d["name"]
	i.tier = int(d["tier"])
	i.scrape_cost = IceCatalogue.scrape_cost(ice_id, target)
	for sub: Dictionary in d["subs"]:
		var copy: Dictionary = sub.duplicate()
		if sub["id"] == &"SUIT_LOCK":
			copy["suit"] = suit
		i.subs.append(copy)
	return i

static func database(uid: int, tier: int, target: int, ices: Array = []) -> TargetNode:
	var t := TargetNode.new()
	t.uid = uid
	t.tier = tier
	t.node_name = "DB%d" % uid
	t.defense = LevelTable.defense_of(tier, target)
	for i in ices:
		t.ice.append(i)
	return t

## Cards from specs like "9H" or "9H:bonus_points" (effect after the colon); uids are 1, 2, 3...
static func cards(specs: Array) -> Array:
	var out: Array = []
	var n: int = 1
	for spec in specs:
		var parts: PackedStringArray = String(spec).split(":")
		var effect: StringName = StringName(parts[1]) if parts.size() > 1 else &""
		out.append(CardInstance.parse(parts[0], n, effect))
		n += 1
	return out

static func compute(job_state: JobState, level_state: LevelState, target: TargetNode, specs: Array) -> RunComputation:
	return RunResolver.compute(job_state, level_state, target, cards(specs))
