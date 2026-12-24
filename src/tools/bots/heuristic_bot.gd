class_name HeuristicBot
extends Bot
## Competent player model: reads ICE through the full pipeline, cracks a Database when it is safe,
## discards towards a combination, pays Scrape when it earns back more than it costs, buys Daemons
## and picks cards by simple synergy rules.

var use_databases: bool = true
## Policy for Phase 3: breach the marked Database before Run 3 whenever a Script can.
var cancel_security: bool = false
var use_discards: bool = true
var use_scrape: bool = true
var max_breaches_per_level: int = 1
var discard_factor: float = 99.0
var discard_gain: float = 0.15
var samples: int = 10
var est_factor: float = 0.75
var feasibility: float = 1.0
var valuation_hands: int = 10
var min_daemon_value: float = 2.0
var swap_margin: float = 6.0

const EFFECT_SCORE: Dictionary = {
	&"surge": 14, &"glass_cannon": 14, &"bonus_points": 8, &"breaker": 8, &"chameleon": 11,
	&"lockpick": 5, &"recycler": 5, &"shielded": 4, &"payload": 3, &"wide_net": 3,
}

func _init(p_seed: int = 1) -> void:
	super(p_seed)
	bot_name = "heuristic"

func level_turn(engine: JobEngine) -> Command:
	var job: JobState = engine.job
	var level: LevelState = job.level
	var cands: Array = PlayFinder.subsets(PlayFinder.pool(level), job.protocols, Protocols.scoring_only(job), job.script_levels)
	var main_plays: Array = PlayFinder.best_plays(job, as_read(job, level.main), cands)
	var best_main: Dictionary = main_plays[0]
	var main_score: int = best_main["comp"].hand_score
	var need: int = level.target_score - level.score
	if main_score >= need:
		return Commands.run(TargetNode.MAIN_ID, PlayFinder.uids(best_main["cards"]))
	if cancel_security:
		var counter := _counter_run(job, level, cands)
		if counter != null:
			return counter
	# Spend the last discard before Sweep takes it.
	if job.protocols and Protocols.pulse(level) and level.index == 2 and use_discards and level.discards_left == 1:
		var drop := choose_discard(job, level.hand)
		if not drop.is_empty():
			return Commands.discard(PlayFinder.uids(drop))
	if use_databases and level.runs_left >= 2 and level.breaches < max_breaches_per_level:
		var option: Dictionary = _best_database_run(job, level, cands, main_score)
		if not option.is_empty():
			return Commands.run(int(option["target"]), PlayFinder.uids(option["cards"]))
	var pace: float = float(need) / float(level.runs_left)
	if use_discards and level.discards_left > 0 and float(main_score) < pace * discard_factor:
		var chosen: Array = choose_discard(job, level.hand)
		if not chosen.is_empty():
			return Commands.discard(PlayFinder.uids(chosen))
	return Commands.run(TargetNode.MAIN_ID, PlayFinder.uids(best_main["cards"]))

## The breach of the marked Database that sends most Power on to Main, or a discard towards one.
func _counter_run(job: JobState, level: LevelState, cands: Array) -> Command:
	var node := Protocols.security_node(level)
	if node == null:
		return null
	var seen := as_read(job, node)
	var best: Dictionary = {}
	var best_gain := -1
	for play in PlayFinder.best_plays(job, seen, cands):
		var st := ScrapeRules.settle(job, play["comp"], seen, [])
		if st.breach and st.main_gain > best_gain:
			best_gain = st.main_gain
			best = play
	if not best.is_empty():
		return Commands.run(node.uid, PlayFinder.uids(best["cards"]))
	if level.discards_left > 0:
		var drop := choose_discard(job, level.hand)
		if not drop.is_empty():
			return Commands.discard(PlayFinder.uids(drop))
	return null

func _best_database_run(job: JobState, level: LevelState, cands: Array, main_score: int) -> Dictionary:
	var best: Dictionary = {}
	var best_value: float = -1.0
	var est: float = float(main_score) * est_factor
	for node in level.live_databases():
		var db: TargetNode = as_read(job, node)
		var plays: Array = PlayFinder.best_plays(job, db, cands)
		for p in plays:
			var comp: RunComputation = p["comp"]
			if comp.severed:
				continue
			var st: Settlement = ScrapeRules.settle(job, comp, db, [])
			if not st.breach:
				continue
			var projected: float = float(level.score + st.main_gain) + est * float(level.runs_left - 1)
			if projected < float(level.target_score) * feasibility:
				continue
			var value: float = float(db.tier) * 100.0 + float(st.main_gain)
			if value > best_value:
				best_value = value
				best = {"target": db.uid, "cards": p["cards"]}
			break
	return best

func _best_estimate(cards: Array, protocols: bool, levels := {}) -> int:
	if protocols:
		var best := 0
		for candidate in PlayFinder.subsets(cards, true, false, levels):
			best = maxi(best, candidate.estimate)
		return best
	return QuickScore.best(cards)

## Picks the keep-set whose redraw has the best expected best-hand estimate (sampled from the draw pile).
func choose_discard(job: JobState, hand: Array) -> Array:
	var level: LevelState = job.level
	var source: Array = level.draw_pile if level.draw_pile.size() >= 5 else level.draw_pile + level.discard_pile
	if source.is_empty():
		return []
	var current: int = _best_estimate(hand, job.protocols, job.script_levels)
	var best_discard: Array = []
	var best_mean: float = float(current) * (1.0 + discard_gain)
	for keep in PlayFinder.keep_sets(hand, job.protocols, job.script_levels):
		var rest: Array = hand.filter(func(c: CardInstance) -> bool: return not keep.has(c))
		rest.sort_custom(func(a: CardInstance, b: CardInstance) -> bool: return a.points() < b.points())
		var drop: Array = rest.slice(0, LevelTable.MAX_DISCARD_CARDS)
		if drop.is_empty():
			continue
		var kept: Array = hand.filter(func(c: CardInstance) -> bool: return not drop.has(c))
		var total: float = 0.0
		for n in samples:
			var pool: Array = source.duplicate()
			var hand2: Array = kept.duplicate()
			for k in drop.size():
				var pick: int = rng.bounded(pool.size())
				hand2.append(pool[pick])
				pool.remove_at(pick)
				if pool.is_empty():
					break
			total += float(_best_estimate(hand2 + level.salvage, job.protocols, job.script_levels))
		var mean: float = total / float(samples)
		if mean > best_mean:
			best_mean = mean
			best_discard = drop
	return best_discard

func choose_payment(engine: JobEngine) -> Array:
	var job: JobState = engine.job
	var level: LevelState = job.level
	var comp: RunComputation = job.pending_run["computation"]
	var target: TargetNode = level.target(int(job.pending_run["target_id"]))
	if not use_scrape or not target.is_main:
		return []
	if level.score + comp.hand_score >= level.target_score:
		return []
	var remaining: int = level.runs_left - 1
	if remaining < 1:
		return []
	var scored: Array = []
	for ice in ScrapeRules.payable_ice(job, comp, target):
		var rest := TargetNode.new()
		rest.is_main = true
		for other in target.ice:
			if other != ice:
				rest.ice.append(other)
		var alt: RunComputation = RunResolver.compute(job, level, rest, comp.cards)
		var loss: int = maxi(0, alt.hand_score - comp.hand_score)
		var value: float = float(loss) * float(remaining) * 0.9 - float(ScrapeRules.ice_cost(job, ice))
		if ice.may_drop:
			value += 8.0
		if value > 0.0:
			scored.append({"ice": ice, "value": value})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["value"] > b["value"])
	var paid: Array[IceInstance] = []
	for s in scored:
		var trial: Array[IceInstance] = paid.duplicate()
		trial.append(s["ice"])
		if ScrapeRules.settle(job, comp, target, trial).valid:
			paid = trial
	return PlayFinder.uids_of_ice(paid)

## On a Database, buys what it takes to breach it. On the Main Server, a set that clears the Server wins
## (least Trace first); otherwise this Run's net Power plus what the removal saves on later Runs.
func choose_scrape(engine: JobEngine, target: TargetNode, card_uids: Array) -> Array:
	var job: JobState = engine.job
	var level: LevelState = job.level
	if not use_scrape:
		return []
	var cards: Array = card_uids.map(func(uid: int) -> CardInstance: return level.find_play_card(uid))
	var budget: RunComputation = ScrapeRules.budget(job, target, cards)
	if not target.is_main:
		return _breaching_scrape(job, target, cards, budget)
	var baseline: int = 0
	var remaining: int = level.runs_left - 1
	var best: Array = []
	var best_clears := false
	var best_value: float = 0.0
	var best_trace: int = 0
	# The first subset is empty: it sets the baseline every purchase has to beat.
	for removed: Array in ScrapeRules.all_subsets(target.ice):
		var cost: int = ScrapeRules.total_cost(job, budget, removed)
		if cost > budget.hand_score:
			continue
		var rest: TargetNode = without(target, removed)
		var comp: RunComputation = RunResolver.compute(job, level, rest, cards)
		var net: int = 0 if comp.severed else maxi(0, comp.hand_score - cost)
		var clears: bool = level.score + net >= level.target_score
		var value: float = float(net)
		if removed.is_empty():
			baseline = comp.hand_score
		else:
			value += float(maxi(0, comp.hand_score - baseline)) * float(remaining) * 0.9
			for ice: IceInstance in removed:
				if ice.may_drop and remaining > 0:
					value += 8.0
		var better: bool = removed.is_empty() or (clears and not best_clears)
		if clears and best_clears:
			better = comp.trace_gain < best_trace or (comp.trace_gain == best_trace and value > best_value)
		elif not clears and not best_clears:
			better = better or value > best_value
		if better:
			best = removed
			best_clears = clears
			best_value = value
			best_trace = comp.trace_gain
	return PlayFinder.uids_of_ice(best)

## The effects are on screen now, so a Script picked blind may need Scrape to breach after all.
func _breaching_scrape(job: JobState, target: TargetNode, cards: Array, budget: RunComputation) -> Array:
	var best: Array = []
	var best_net: int = -1
	for removed: Array in ScrapeRules.all_subsets(target.ice):
		var cost: int = ScrapeRules.total_cost(job, budget, removed)
		if cost > budget.hand_score:
			continue
		var rest: TargetNode = without(target, removed)
		var comp: RunComputation = RunResolver.compute(job, job.level, rest, cards)
		var result: Settlement = ScrapeRules.settle(job, comp, rest, [], cost)
		if not comp.severed and result.breach and result.net > best_net:
			# The first subset is empty: an unscraped breach needs no purchase.
			if removed.is_empty():
				return []
			best = removed
			best_net = result.net
	return PlayFinder.uids_of_ice(best)

func card_score(card: CardInstance, deck: Array) -> float:
	var s: float = float(card.points()) * 0.5
	if card.effect_id != &"":
		s += float(EFFECT_SCORE.get(card.effect_id, 0))
	var same_rank: int = 0
	var same_suit: int = 0
	for c: CardInstance in deck:
		if c.rank == card.rank:
			same_rank += 1
		if c.suit == card.suit:
			same_suit += 1
	if same_rank > 0:
		s += 4.0 + 2.0 * float(same_rank - 1)
	if same_suit >= 6:
		s += 2.0
	if card.points() <= 5 and same_rank == 0 and card.effect_id == &"":
		s -= 3.0
	return s

func choose_data(engine: JobEngine) -> int:
	var job: JobState = engine.job
	var options: Array = job.pending_data["options"]
	var best: int = -1
	var best_score: float = 2.0
	for i in options.size():
		var option: Dictionary = options[i]
		var sc: float = 0.0
		if option.has("card"):
			sc = card_score(option.card, job.deck)
		elif option.has("daemon"):
			sc = _daemon_value(job, option.daemon) if job.daemons.size() < job.ram else 0.0
		elif option.has("script"):
			sc = 40.0
		elif option.has("creds"):
			sc = float(option.creds)
		elif option.has("trace"):
			# Trace relief matters only once the meter is getting high.
			sc = float(job.trace) / 4.0
		if sc > best_score:
			best_score = sc
			best = i
	return best

## Older offers hold one Daemon at most, so its worth never decided anything.
func _daemon_value(job: JobState, id: StringName) -> float:
	if not ScriptUpgrades.active(job):
		return 30.0
	var next_level := mini(job.level_number + 1, LevelTable.FINAL_LEVEL)
	var scores := DaemonValuator.score_sets(job, [job.daemons.duplicate(), job.daemons + [id]], rng, valuation_hands, next_level)
	return 30.0 + 100.0 * (scores[1] / maxf(1.0, scores[0]) - 1.0)

## Scores the current Daemon set against every affordable purchase (and, with RAM full, every swap) on shared
## sampled hands. Returns {slot, sell} for the best option that clears the margin, or an empty dictionary.
func _daemon_plan(job: JobState) -> Dictionary:
	var shop: ShopState = job.shop
	var next_level: int = mini(job.level_number + 1, LevelTable.FINAL_LEVEL)
	var full: bool = job.daemons.size() >= job.ram
	var sets: Array = [job.daemons.duplicate()]
	var options: Array = [{}]
	for i in shop.daemon_slots.size():
		var id: StringName = shop.daemon_slots[i]
		if id == &"":
			continue
		var price: int = int(DaemonCatalogue.DEFS[id]["price"])
		if not full:
			if price <= job.creds:
				var added: Array = job.daemons.duplicate()
				added.append(id)
				sets.append(added)
				options.append({"slot": i, "sell": -1})
			continue
		for j in job.daemons.size():
			if price > job.creds + DaemonCatalogue.sell_price(job.daemons[j]):
				continue
			var swapped: Array = job.daemons.duplicate()
			swapped[j] = id
			sets.append(swapped)
			options.append({"slot": i, "sell": j})
	if sets.size() == 1:
		return {}
	var scores: Array[float] = DaemonValuator.score_sets(job, sets, rng, valuation_hands, next_level)
	var best: int = 0
	for k in range(1, sets.size()):
		if scores[k] > scores[best]:
			best = k
	var gain_pct: float = 100.0 * (scores[best] / maxf(1.0, scores[0]) - 1.0)
	var needed: float = swap_margin if full else min_daemon_value
	if best == 0 or gain_pct < needed:
		return {}
	return options[best]

func shop_turn(engine: JobEngine) -> Command:
	if engine.job.rig:
		var j := engine.job
		if j.trace >= 30 and j.creds >= 4 and j.serviced_level != j.level_number:
			return Command.new(&"CoolTrace")
		if not j.hardware.has("filter") and j.hardware.size() < 2 and j.creds >= 6:
			return Command.new(&"BuyHardware", {"id": "filter"})
	var job: JobState = engine.job
	var shop: ShopState = job.shop
	if _can_buy_upgrade(job):
		return Commands.buy_upgrade()
	var plan: Dictionary = _daemon_plan(job)
	if not plan.is_empty():
		var price: int = int(DaemonCatalogue.DEFS[shop.daemon_slots[int(plan["slot"])]]["price"])
		if int(plan["sell"]) >= 0 and (job.creds < price or job.daemons.size() >= job.ram):
			return Commands.sell_daemon(int(plan["sell"]))
		if job.creds >= price and job.daemons.size() < job.ram:
			return Commands.buy_daemon(int(plan["slot"]))
	var best_card: int = -1
	var best_card_score: float = 7.0
	for i in shop.card_slots.size():
		var id2: StringName = shop.card_slots[i]
		if id2 == &"" or Economy.card_price(id2) > job.creds:
			continue
		var sc2: float = card_score(CardCatalogue.make_card(id2, 0), job.deck)
		if sc2 > best_card_score:
			best_card_score = sc2
			best_card = i
	if best_card >= 0 and (job.daemons.size() >= job.ram or job.creds >= 8):
		return Commands.buy_card(best_card)
	# The demo Market has no data packs.
	if not job.routes and shop.pack_available and job.creds >= Economy.PACK_PRICE and job.daemons.size() >= job.ram:
		return Commands.buy_pack()
	if job.deck.size() > 15 and (job.routes or job.daemons.size() >= job.ram) and job.creds >= ShopGenerator.purge_price(job):
		var worst: CardInstance = null
		# The demo starter pairs every rank, so its low pairs score higher than a stray low card.
		var worst_score: float = 6.0 if job.routes else 3.0
		for c in job.deck:
			var s3: float = card_score(c, job.deck)
			if s3 < worst_score:
				worst_score = s3
				worst = c
		if worst != null:
			return Commands.purge(worst.uid)
	return Commands.next_level()
