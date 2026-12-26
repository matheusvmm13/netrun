class_name ScrapeRules
extends RefCounted
## Paying Scrape (GDD 8.4), Database defense and overflow (GDD 7). Pure functions of the state.

static func ice_cost(job: JobState, ice: IceInstance) -> int:
	var pct: int = 0
	for daemon_id in job.daemons:
		var d: Dictionary = DaemonCatalogue.for_job(job, daemon_id)
		if d["hook"] == &"scrape_discount_pct":
			pct += int(d["n"])
	var c: int = ice.scrape_cost
	if pct > 0:
		c = (c * (100 - pct) / 100) / 5 * 5
	return c

static func defense_of(job: JobState, node: TargetNode) -> int:
	var def: int = node.defense
	if node.kind != &"database":
		return def
	for daemon_id in job.daemons:
		var d: Dictionary = DaemonCatalogue.for_job(job, daemon_id)
		if d["hook"] == &"defense_discount_pct":
			def = IceCatalogue.round5(def * (100 - int(d["n"])))
	return def

static func overflow_of(job: JobState, raw: int) -> int:
	var o: int = raw
	for daemon_id in job.daemons:
		var d: Dictionary = DaemonCatalogue.for_job(job, daemon_id)
		if d["hook"] == &"overflow_x":
			o = o * int(d["n"]) / 100
	return o

static func total_cost(job: JobState, comp: RunComputation, paid: Array) -> int:
	var sum: int = 0
	for ice: IceInstance in paid:
		sum += ice_cost(job, ice)
	if sum <= 0:
		return 0
	return maxi(0, sum - comp.lockpick_discount)

## Budget before any subroutine can alter the hand or disable a discount.
static func budget(job: JobState, target: TargetNode, cards: Array) -> RunComputation:
	var open := TargetNode.new()
	open.uid = target.uid
	open.is_main = target.is_main
	return RunResolver.compute(job, job.level, open, cards, false, not target.ice.is_empty())

## ICE of the target that the Hand Score covers individually (the prompt condition).
static func payable_ice(job: JobState, comp: RunComputation, target: TargetNode) -> Array[IceInstance]:
	var out: Array[IceInstance] = []
	if comp.severed:
		return out
	for ice in target.ice:
		if total_cost(job, comp, [ice]) <= comp.hand_score:
			out.append(ice)
	return out

static func all_subsets(items: Array) -> Array:
	var result: Array = []
	var n: int = items.size()
	for mask in range(1 << n):
		var subset: Array = []
		for i in n:
			if mask & (1 << i):
				subset.append(items[i])
		result.append(subset)
	return result

static func settle(job: JobState, comp: RunComputation, target: TargetNode, paid: Array, prepaid := 0) -> Settlement:
	var st := Settlement.new()
	for ice: IceInstance in paid:
		st.paid_uids.append(ice.uid)
	if comp.severed:
		st.valid = paid.is_empty()
		return st
	st.cost = total_cost(job, comp, paid)
	if st.cost > comp.hand_score:
		st.valid = false
		return st
	# Earlier purchases stand even if an unremoved guard reduces the remaining score.
	st.cost += prepaid
	st.net = maxi(0, comp.hand_score - st.cost)
	st.is_database = not target.is_main
	if not st.is_database:
		st.main_gain = st.net
		return st
	st.defense = defense_of(job, target)
	if st.net >= st.defense:
		st.breach = true
		st.overflow = overflow_of(job, st.net - st.defense)
		st.main_gain = st.overflow
		if target.kind == &"database":
			st.creds_gain = comp.payload_creds
			st.extra_data = comp.extra_data
	return st
