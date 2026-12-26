class_name JobEngine
extends RefCounted
## Applies commands to a job and returns the ordered events (GDD 3.3, 17.3).
## The UI never mutates state: it builds Commands, calls apply(), and animates the returned events.

var job: JobState
var config: Dictionary = {}

static func create(p_config: Dictionary) -> JobEngine:
	var eng := JobEngine.new()
	eng.config = p_config.duplicate(true)
	var j := JobState.new()
	j.rig = bool(p_config.get("rig", false))
	j.protocols = bool(p_config.get("protocols", false))
	j.routes = j.rig and j.protocols and bool(p_config.get("routes", false))
	j.route_version = int(p_config.get("route_version", 1))
	j.pilot = j.routes and j.route_version == 12 and bool(p_config.get("pilot", false))
	j.seed_value = int(p_config.get("seed", 1))
	j.rng = SeededRng.new(j.seed_value)
	j.starter_deck = StringName(p_config.get("starter_deck", "standard_issue"))
	var unlock_all: bool = bool(p_config.get("unlock_all", true))
	if Rewards.active(j):
		j.unlocked_cards = DemoPool.cards(j.route_version)
		j.unlocked_daemons = DemoPool.daemons(j.route_version)
	else:
		j.unlocked_cards = Unlocks.cards() if unlock_all else Unlocks.start_cards()
		j.unlocked_daemons = Unlocks.daemons() if unlock_all else Unlocks.start_daemons()
	var deck_def: Dictionary = StarterDecks.DECKS[j.starter_deck]
	j.creds = int(deck_def["creds"])
	j.target_pct = int(deck_def.get("target_pct", 100))
	if Rewards.active(j):
		j.target_pct = Rewards.TARGET_PCT
	if ScriptUpgrades.active(j):
		j.targets = LevelTable.DEMO_TARGETS.duplicate()
		if j.pilot:
			j.targets[1] = 1100
	for entry_id in deck_def["cards"]:
		j.deck.append(CardCatalogue.make_card(StringName(entry_id), j.new_uid()))
	eng.job = j
	return eng

## Deals level 1. Returns the opening events.
func start() -> Array[GameEvent]:
	var events: Array[GameEvent] = []
	events.append(GameEvent.new(&"JobStarted", {"seed": job.seed_value, "deck": String(job.starter_deck), "creds": job.creds}))
	if Rewards.active(job):
		_offer(Rewards.jack_in(job), events)
	else:
		_start_level(1, events)
	return events

static func replay(p_config: Dictionary, commands: Array) -> JobEngine:
	var eng: JobEngine = create(p_config)
	eng.start()
	for d in commands:
		eng.apply(Command.from_dict(d))
	return eng

func reject(reason: String) -> Array[GameEvent]:
	return [GameEvent.new(&"CommandRejected", {"reason": reason})]

func apply(cmd: Command) -> Array[GameEvent]:
	var events: Array[GameEvent] = []
	var err: String = ""
	match cmd.type:
		&"BuyHardware":
			err = _buy_hardware(cmd.args, events)
		&"CoolTrace":
			err = _cool_trace(events)
		Commands.SELECT_TARGET:
			err = _select_target(cmd.args, events)
		Commands.RUN:
			err = _run(cmd.args, events)
		Commands.PAY_SCRAPE:
			err = _pay_scrape(cmd.args, events)
		Commands.DISCARD:
			err = _discard(cmd.args, events)
		Commands.PICK_DATA:
			err = _pick_data(cmd.args, events)
		Commands.BUY_DAEMON:
			err = _buy_daemon(cmd.args, events)
		Commands.BUY_CARD:
			err = _buy_card(cmd.args, events)
		Commands.BUY_PACK:
			err = _buy_pack(events)
		Commands.BUY_UPGRADE:
			err = _buy_upgrade(events)
		Commands.SELL_DAEMON:
			err = _sell_daemon(cmd.args, events)
		Commands.PURGE:
			err = _purge(cmd.args, events)
		Commands.REROLL:
			err = _reroll(events)
		Commands.REORDER_DAEMONS:
			err = _reorder(cmd.args, events)
		Commands.CHOOSE_ROUTE:
			err = _choose_route(cmd.args, events)
		Commands.GO_DEEPER:
			err = _go_deeper(events)
		Commands.NEXT_LEVEL:
			err = _next_level(events)
		Commands.ABANDON:
			err = _abandon(events)
		_:
			err = "unknown command %s" % cmd.type
	if err != "":
		return reject(err)
	job.action_log.append(cmd.to_dict())
	return events

# --- level flow -------------------------------------------------------------------------------

func _start_level(index: int, events: Array[GameEvent]) -> void:
	job.level_number = index
	var level: LevelState = LevelGenerator.generate(job, index)
	if job.rig:
		level.runs_total = 6
		level.runs_left = 6
		if job.hardware.has("buffer"):
			level.discards_total += 1
			level.discards_left += 1
	job.level = level
	job.phase = JobState.Phase.LEVEL
	CardPiles.start_level(job, level)
	if job.pilot:
		PilotRules.setup(level)
		if index == 1:
			PilotRules.force_tens(level)
	var dbs: Array = []
	for d in level.databases:
		dbs.append({
			"id": d.uid, "name": d.node_name, "tier": d.tier, "defense": d.defense, "ice": d.ice.size(),
			"discovered": d.discovered, "category": String(d.category), "locked": d.locked,
		})
	events.append(GameEvent.new(&"LevelStarted", {
		"index": index, "name": level.level_name, "target": level.target_score, "boss": level.boss, "rule": String(level.rule),
		"runs": level.runs_left, "discards": level.discards_left, "databases": dbs, "main_ice": level.main.ice.size()}))
	var drawn: Array[CardInstance] = CardPiles.draw(job, level, level.hand_size)
	events.append(GameEvent.new(&"CardsDrawn", {"cards": _uids(drawn)}))

static func _uids(cards: Array) -> Array:
	var out: Array = []
	for c: CardInstance in cards:
		out.append(c.uid)
	return out

func _in_level_phase() -> bool:
	return job.phase == JobState.Phase.LEVEL

func _select_target(args: Dictionary, events: Array[GameEvent]) -> String:
	if not _in_level_phase():
		return "not in a level"
	var t: TargetNode = job.level.target(int(args["target"]))
	if t == null:
		return "unknown target"
	job.level.selected_target = t.uid
	events.append(GameEvent.new(&"TargetSelected", {"target": t.uid}))
	return ""

func _discard(args: Dictionary, events: Array[GameEvent]) -> String:
	if not _in_level_phase():
		return "not in a level"
	var level: LevelState = job.level
	var uids: Array = args["cards"]
	if level.discards_left <= 0:
		return "no discards left"
	if uids.is_empty() or uids.size() > LevelTable.MAX_DISCARD_CARDS:
		return "discard 1 to 5 cards"
	var chosen: Array[CardInstance] = []
	for uid in uids:
		var found: CardInstance = null
		for c in level.hand:
			if c.uid == int(uid):
				found = c
		if found == null or chosen.has(found):
			return "card not in hand"
		chosen.append(found)
	level.discards_left -= 1
	if job.rig:
		_change_trace(1, events)
	var extra: int = 0
	for c in chosen:
		level.hand.erase(c)
		level.discard_pile.append(c)
		if c.has_effect():
			var fx: Dictionary = CardCatalogue.EFFECTS[c.effect_id]
			if fx["hook"] == &"recycle":
				extra += int(fx["n"])
	events.append(GameEvent.new(&"DiscardUsed", {"cards": _uids(chosen), "extra_draw": extra, "left": level.discards_left}))
	var drawn: Array[CardInstance] = CardPiles.draw(job, level, chosen.size() + extra)
	events.append(GameEvent.new(&"CardsDrawn", {"cards": _uids(drawn)}))
	if DiscoveryRules.active(job):
		_discover_by_condition(null, events)
	return ""

# --- the run ------------------------------------------------------------------------------------

func _run(args: Dictionary, events: Array[GameEvent]) -> String:
	if not _in_level_phase():
		return "not in a level"
	var level: LevelState = job.level
	var target: TargetNode = level.target(int(args["target"]))
	if target == null:
		return "unknown target"
	var uids: Array = args["cards"]
	if uids.is_empty() or uids.size() > LevelTable.MAX_PLAY_CARDS:
		return "play 1 to 5 cards"
	var cards: Array = []
	for uid in uids:
		var c: CardInstance = level.find_play_card(int(uid))
		if c == null or cards.has(c):
			return "card not playable"
		cards.append(c)
	var upfront := args.has("pre_scrape")
	var removed: Array[IceInstance] = []
	var prepaid := 0
	if upfront:
		if not args["pre_scrape"] is Array:
			return "invalid ICE selection"
		for uid in args["pre_scrape"]:
			# JSON decodes numeric IDs as floats.
			if not (uid is int or (uid is float and is_finite(uid) and uid == floor(uid))):
				return "invalid ICE id"
			var guard := target.find_ice(int(uid))
			if guard == null or removed.has(guard):
				return "unknown ICE"
			removed.append(guard)
		if not removed.is_empty():
			var budget := ScrapeRules.budget(job, target, cards)
			prepaid = ScrapeRules.total_cost(job, budget, removed)
			if prepaid > budget.hand_score:
				return "payment exceeds the Hand Score"
	var timing := StringName(str(args.get("timing", TimingRules.NONE)))
	if job.pilot:
		if not target.sync_ready and timing != TimingRules.NONE:
			return "SYNC unavailable"
		if timing == TimingRules.RED:
			return "no red zone in pilot"
	if not TimingRules.RESULTS.has(timing) and not (job.pilot and timing == PilotRules.AUTO):
		return "unknown timing result"
	# Validate the entire purchase before changing any state. Removed guards consume no interrupts.
	level.selected_target = target.uid
	var guarded := not target.ice.is_empty()
	target.sync_ready = false
	for guard in removed:
		target.ice.erase(guard)
	var comp: RunComputation = RunResolver.compute(job, level, target, cards, job.protocols, guarded)
	if TimingRules.active(job):
		TimingRules.apply(job, comp, timing)
	events.append(GameEvent.new(&"RunCommitted", {
		"target": target.uid, "target_name": target.node_name, "cards": _uids(comp.cards),
		"combo": comp.combo, "combo_name": Protocols.SCRIPTS[comp.combo] if job.protocols else Combos.combo_name(comp.combo),
		"scoring": comp.scoring.duplicate()}))
	for guard in removed:
		_destroyed_ice(guard, target, events)
	for f in comp.fired:
		events.append(GameEvent.new(&"SubroutineFired", f.duplicate()))
	if not comp.pulse.is_empty():
		events.append(GameEvent.new(&"SecurityPulse", {"name": comp.pulse, "loss": comp.pulse_loss,
			"report": RigRules.pulse_report(level.index, comp)}))
	var lost_creds: int = mini(comp.siphon, job.creds)
	job.creds -= lost_creds
	if comp.cache_gain > 0:
		job.creds += comp.cache_gain
		events.append(GameEvent.new(&"CachePaid", {"amount": comp.cache_gain}))
	var actual_lockout := mini(level.discards_left, comp.lockout)
	level.discards_left = maxi(0, level.discards_left - comp.lockout)
	level.drain_pending += comp.drain
	if lost_creds > 0 or comp.lockout > 0 or comp.drain > 0:
		events.append(GameEvent.new(&"PenaltiesApplied", {"creds_lost": lost_creds, "discards_lost": actual_lockout, "draw_penalty": comp.drain}))
	level.used_combos[comp.combo] = true
	job.script_plays[comp.combo] = int(job.script_plays.get(comp.combo, 0)) + 1
	events.append(GameEvent.new(&"HandScored", {
		"points": comp.points, "mult": comp.mult, "hand_score": comp.hand_score, "unguarded": comp.unguarded_score,
		"force_points": comp.force_points, "ghost_interrupt": comp.ghost_interrupt,
		"logic_bonus": comp.logic_bonus, "cache_gain": comp.cache_gain,
		"breaks": comp.breaks_available, "breaks_suppressed": comp.breaks_suppressed,
		"combo": comp.combo, "lost_combo": comp.lost_combo,
		"floor_applied": comp.floor_applied, "steps": comp.steps, "feedback_loss": comp.feedback_loss}))
	if comp.severed:
		events.append(GameEvent.new(&"RunCancelled", {"threshold": comp.sever_threshold, "cost": prepaid, "hand_score": comp.hand_score}))
		_finish_run(comp, target, null, events)
		return ""
	if upfront:
		var result := ScrapeRules.settle(job, comp, target, [], prepaid)
		_apply_settlement(comp, target, result, events)
		_finish_run(comp, target, result, events)
		return ""
	var payable: Array[IceInstance] = ScrapeRules.payable_ice(job, comp, target)
	if payable.is_empty():
		var st: Settlement = ScrapeRules.settle(job, comp, target, [])
		_apply_settlement(comp, target, st, events)
		_finish_run(comp, target, st, events)
		return ""
	var costs: Dictionary = {}
	var uids_payable: Array = []
	for ice in payable:
		uids_payable.append(ice.uid)
		costs[ice.uid] = ScrapeRules.ice_cost(job, ice)
	job.pending_run = {"computation": comp, "target_id": target.uid}
	job.phase = JobState.Phase.AWAITING_PAYMENT
	events.append(GameEvent.new(&"PaymentOffered", {"ice": uids_payable, "costs": costs, "hand_score": comp.hand_score}))
	return ""

func _pay_scrape(args: Dictionary, events: Array[GameEvent]) -> String:
	if job.phase != JobState.Phase.AWAITING_PAYMENT:
		return "no payment pending"
	var comp: RunComputation = job.pending_run["computation"]
	var target: TargetNode = job.level.target(int(job.pending_run["target_id"]))
	var paid: Array[IceInstance] = []
	for uid in args["ice"]:
		var ice: IceInstance = target.find_ice(int(uid))
		if ice == null or paid.has(ice):
			return "unknown ICE"
		paid.append(ice)
	var st: Settlement = ScrapeRules.settle(job, comp, target, paid)
	if not st.valid:
		return "payment exceeds the Hand Score"
	job.pending_run = {}
	job.phase = JobState.Phase.LEVEL
	_apply_settlement(comp, target, st, events)
	_finish_run(comp, target, st, events)
	return ""

func _destroyed_ice(ice: IceInstance, target: TargetNode, events: Array[GameEvent]) -> void:
	var level := job.level
	events.append(GameEvent.new(&"IceDestroyed", {"ice": ice.uid, "ice_id": ice.ice_id, "target": target.uid}))
	if ice.salvage_card != null:
		if level.salvage.size() >= LevelTable.SALVAGE_SLOTS:
			level.salvage.remove_at(0)
		level.salvage.append(ice.salvage_card)
		events.append(GameEvent.new(&"SalvageDropped", {"ice": ice.uid, "card": ice.salvage_card.uid, "label": ice.salvage_card.label()}))

func _apply_settlement(comp: RunComputation, target: TargetNode, st: Settlement, events: Array[GameEvent]) -> void:
	var level: LevelState = job.level
	for uid in st.paid_uids:
		var ice: IceInstance = target.find_ice(uid)
		target.ice.erase(ice)
		_destroyed_ice(ice, target, events)
	events.append(GameEvent.new(&"ScoreApplied", {"cost": st.cost, "net": st.net, "main_gain": st.main_gain, "target": target.uid}))
	level.score += st.main_gain
	if st.is_database:
		if st.breach:
			var vanished: Array = []
			for ice in target.ice:
				vanished.append(ice.uid)
			target.ice.clear()
			var counters := Protocols.security_node(level) == target
			target.consumed = true
			level.breaches += 1
			job.creds += st.creds_gain
			events.append(GameEvent.new(&"DatabaseBreached", {
				"target": target.uid, "defense": st.defense, "overflow": st.overflow, "ice_vanished": vanished, "creds": st.creds_gain}))
			if counters:
				level.security_cancelled = true
				events.append(GameEvent.new(&"SecurityCancelled", {"target": target.uid, "alert": Protocols.ALERTS[level.index - 1]}))
			if target.kind != &"database":
				pass # Utility targets resolve after card cleanup and Trace.
			elif Rewards.active(job):
				job.pending_data = Rewards.database(job, target, st.extra_data)
			else:
				var tdef: Dictionary = LevelTable.DB_TIERS[target.tier]
				var entries: Array[StringName] = OfferGenerator.generate(job, int(tdef["shown"]) + st.extra_data,
					int(tdef["special_pct"]), tdef["rarity_weights"], &"data")
				job.pending_data = Rewards.offer(&"database", Rewards.card_options(job, entries))
		else:
			events.append(GameEvent.new(&"BreachFailed", {"target": target.uid, "defense": st.defense, "net": st.net}))
	if DiscoveryRules.active(job):
		_discover_by_condition(comp, events)
	elif st.main_gain > 0 or st.breach:
		_discover_next(events)

## Reveal the next offline Database (generation order). At most one call should run per settlement.
func _discover_next(events: Array[GameEvent]) -> void:
	var node: TargetNode = job.level.next_undiscovered()
	if node == null:
		return
	node.discovered = true
	events.append(GameEvent.new(&"DatabaseDiscovered", {
		"target": node.uid, "name": node.node_name, "tier": node.tier, "defense": node.defense,
		"condition": node.discover_when, "label": DiscoveryRules.label(node.discover_when),
	}))


func _discover_by_condition(comp: RunComputation, events: Array[GameEvent]) -> void:
	for node in job.level.databases:
		if (node.discovered and not node.locked) or node.consumed or node.discover_when == "":
			continue
		if not DiscoveryRules.met(node.discover_when, job, comp):
			continue
		node.discovered = true
		node.locked = false
		events.append(GameEvent.new(&"DatabaseDiscovered", {
			"target": node.uid, "name": node.node_name, "tier": node.tier, "defense": node.defense,
			"condition": node.discover_when, "label": DiscoveryRules.label(node.discover_when),
			"category": String(node.category),
		}))


func _finish_run(comp: RunComputation, target: TargetNode, st: Settlement, events: Array[GameEvent]) -> void:
	var level: LevelState = job.level
	var destroyed: Array[int] = []
	if st != null:
		for uid in comp.glass_uids:
			if job.rng.chance(&"effects", comp.glass_pct):
				destroyed.append(uid)
	for c: CardInstance in comp.cards:
		if c.salvage:
			level.salvage.erase(c)
			continue
		level.hand.erase(c)
		if destroyed.has(c.uid):
			job.deck.erase(c)
			events.append(GameEvent.new(&"CardDestroyed", {"card": c.uid}))
		elif c.uid == comp.quarantine_uid:
			level.exiled.append(c)
			events.append(GameEvent.new(&"CardExiled", {"card": c.uid}))
		else:
			level.discard_pile.append(c)
	level.runs_left -= 1
	if job.pilot and level.runs_left == level.runs_total - 2:
		for node in level.databases:
			if node.kind == PilotRules.SWITCH:
				node.consumed = true
	if job.rig:
		_change_trace(comp.trace_gain, events, RigRules.trace_parts(job, level, comp))
		if job.is_over():
			return
		if st != null and st.breach and target.kind == PilotRules.RELAY:
			var relief := mini(PilotRules.COOL, job.trace)
			_change_trace(-relief, events, [{"source": "Relay", "amount": -relief, "interrupted": false}])
		if DiscoveryRules.active(job):
			_discover_by_condition(null, events)
	var cleared: bool = level.score >= level.target_score
	if st != null and st.breach and target.kind == PilotRules.COMPILER and (cleared or level.runs_left > 0):
		# The player edits after cleanup, before seeing replacement cards.
		_offer(PilotRules.compiler_offer(job), events)
		return
	if cleared and job.pilot and level.index == 2:
		job.pending_data = {}
	if cleared:
		job.pending_run = {}
		if not job.pending_data.is_empty():
			_offer(job.pending_data, events)
		else:
			_complete_level(events)
		return
	# Step 8 draws back to hand size before the lose check.
	_refill_after_run(level, events)
	if level.runs_left <= 0:
		job.pending_data = {}
		job.phase = JobState.Phase.LOST
		events.append(GameEvent.new(&"JobLost", {"level": level.index, "score": level.score, "rep": job.rep_earned()}))
		return
	if not job.pending_data.is_empty():
		_offer(job.pending_data, events)

func _refill_after_run(level: LevelState, events: Array[GameEvent]) -> void:
	var n: int = maxi(0, level.hand_size - level.hand.size() - level.drain_pending)
	level.drain_pending = 0
	var drawn: Array[CardInstance] = CardPiles.draw(job, level, n)
	events.append(GameEvent.new(&"CardsDrawn", {"cards": _uids(drawn)}))


func _complete_level(events: Array[GameEvent]) -> void:
	var level: LevelState = job.level
	level.cleared = true
	var reward: int = Extraction.base_reward(job, level.index) + LevelTable.REWARD_PER_UNUSED_RUN * (maxi(0, level.runs_left - 2) if job.rig else level.runs_left)
	for daemon_id in job.daemons:
		var d: Dictionary = DaemonCatalogue.for_job(job, daemon_id)
		if d["hook"] == &"level_creds":
			reward += int(d["n"])
	job.creds += reward
	job.clear_rewards += reward
	job.levels_cleared += 1
	events.append(GameEvent.new(&"LevelCleared", {"level": level.index, "reward": reward, "unused_runs": level.runs_left, "score": level.score}))
	if level.index >= LevelTable.FINAL_LEVEL or (job.pilot and level.index == 2):
		job.phase = JobState.Phase.WON
		events.append(GameEvent.new(&"JobWon", {"rep": job.rep_earned()}))
		return
	if Rewards.active(job):
		_offer(Rewards.server_clear(job), events)
		return
	_leave_level(events)


func _offer(pending: Dictionary, events: Array[GameEvent]) -> void:
	job.pending_data = pending
	job.phase = JobState.Phase.AWAITING_DATA
	events.append(GameEvent.new(&"DataOffered", {"cards": _uids(pending["cards"]),
		"source": String(pending["source"]), "operation": String(pending["operation"])}))


## The extraction choice (or the older route map and shop) after a cleared Server.
func _leave_level(events: Array[GameEvent]) -> void:
	if job.routes:
		job.phase = JobState.Phase.ROUTE
		var links: Array = ["deeper"] if NetworkRoutes.deep_dive(job) else NetworkRoutes.FORKS[job.level_number - 1].duplicate()
		events.append(GameEvent.new(&"RoutesOffered", {"level": job.level_number, "links": links}))
		return
	_open_shop(events)


func _go_deeper(events: Array[GameEvent]) -> String:
	if job.phase != JobState.Phase.ROUTE or not NetworkRoutes.deep_dive(job):
		return "cannot go deeper"
	job.route_history.append("deeper")
	events.append(GameEvent.new(&"WentDeeper", {"level": job.level_number}))
	if job.level_number == NetworkRoutes.MARKET_AFTER_LEVEL:
		_open_shop(events)
	else:
		_start_level(job.level_number + 1, events)
	return ""


func _choose_route(args: Dictionary, events: Array[GameEvent]) -> String:
	var id := str(args.get("id", ""))
	if not NetworkRoutes.available(job, id):
		return "route unavailable"
	var delta := NetworkRoutes.trace_delta(job, id)
	var bonus := NetworkRoutes.credit_bonus(job) if id == NetworkRoutes.MARKET else 0
	job.route_history.append(id)
	job.creds += bonus
	events.append(GameEvent.new(&"RouteChosen", {"level": job.level_number, "id": id,
		"creds": bonus, "trace_delta": delta}))
	if delta != 0:
		_change_trace(delta, events)
	if id == NetworkRoutes.CACHE:
		# Independent stream per fork. Opening a cache cannot reroll the next market or ICE.
		var stream := StringName("route_cache_%d" % job.level_number)
		var entries := OfferGenerator.generate(job, NetworkRoutes.OFFER_SIZE, 100,
			Economy.SHOP_CARD_RARITY_WEIGHTS, stream)
		var cards: Array[CardInstance] = []
		for entry in entries:
			cards.append(CardCatalogue.make_card(entry, job.new_uid()))
		_offer(Rewards.offer(&"cache", cards.map(func(c: CardInstance) -> Dictionary: return {"card": c})), events)
	else:
		_open_shop(events)
	return ""


func _open_shop(events: Array[GameEvent]) -> void:
	job.phase = JobState.Phase.SHOP
	job.shop = ShopState.new()
	ShopGenerator.fill(job, job.shop)
	events.append(GameEvent.new(&"ShopOpened", {"daemons": job.shop.daemon_slots.duplicate(), "cards": job.shop.card_slots.duplicate()}))

func _pick_data(args: Dictionary, events: Array[GameEvent]) -> String:
	if job.pending_data.is_empty():
		return "no data offered"
	var index: int = int(args["index"])
	var options: Array = job.pending_data["options"]
	if index < -1 or index >= options.size():
		return "bad data index"
	var source: StringName = job.pending_data["source"]
	var compile_chip: bool = job.pilot and job.pending_data.get("operation", &"") == PilotRules.COMPILER
	if index < 0:
		events.append(GameEvent.new(&"DataPicked", {"card": -1, "source": String(source)}))
	else:
		_take(options[index], source, events)
	job.pending_data = {}
	match source:
		&"cache":
			_open_shop(events)
		&"jack_in":
			_start_level(1, events)
		&"clear":
			_leave_level(events)
		&"database":
			if job.level.score >= job.level.target_score:
				_complete_level(events)
			else:
				if compile_chip:
					_refill_after_run(job.level, events)
				job.phase = JobState.Phase.LEVEL
	return ""


func _take(option: Dictionary, source: StringName, events: Array[GameEvent]) -> void:
	if job.pilot and job.pending_data.get("operation", &"") == PilotRules.COMPILER:
		PilotRules.edit(option)
		events.append(GameEvent.new(&"DataPicked", {"card": option.dest.uid, "entry": String(option.dest.entry_id), "source": "compiler"}))
		return
	if option.has("card"):
		var card: CardInstance = option["card"]
		job.deck.append(card)
		if source == &"database" and job.level != null:
			job.level.discard_pile.append(card)
		events.append(GameEvent.new(&"DataPicked", {"card": card.uid, "label": card.label(),
			"entry": String(card.entry_id), "source": String(source)}))
		return
	var picked := {"card": -1, "source": String(source)}
	if option.has("daemon"):
		job.daemons.append(option["daemon"])
		picked["daemon"] = String(option["daemon"])
	elif option.has("script"):
		picked["script"] = int(option["script"])
		picked["level"] = ScriptUpgrades.apply(job, picked["script"])
	elif option.has("creds"):
		job.creds += int(option["creds"])
		picked["creds"] = int(option["creds"])
	elif option.has("trace"):
		picked["trace"] = int(option["trace"])
		_change_trace(-int(option["trace"]), events)
	events.append(GameEvent.new(&"DataPicked", picked))

# --- shop -----------------------------------------------------------------------------------------

func _in_shop() -> bool:
	return job.phase == JobState.Phase.SHOP and job.pending_data.is_empty()

func _buy_daemon(args: Dictionary, events: Array[GameEvent]) -> String:
	if not _in_shop():
		return "shop closed"
	var slot: int = int(args["slot"])
	if slot < 0 or slot >= job.shop.daemon_slots.size() or job.shop.daemon_slots[slot] == &"":
		return "empty slot"
	var id: StringName = job.shop.daemon_slots[slot]
	var price: int = int(DaemonCatalogue.def(id)["price"])
	if job.creds < price:
		return "not enough Creds"
	if job.daemons.size() >= job.ram:
		return "RAM full"
	job.creds -= price
	job.daemons.append(id)
	job.shop.daemon_slots[slot] = &""
	events.append(GameEvent.new(&"DaemonBought", {"daemon": String(id), "price": price}))
	return ""

func _buy_card(args: Dictionary, events: Array[GameEvent]) -> String:
	if not _in_shop():
		return "shop closed"
	var slot: int = int(args["slot"])
	if slot < 0 or slot >= job.shop.card_slots.size() or job.shop.card_slots[slot] == &"":
		return "empty slot"
	var id: StringName = job.shop.card_slots[slot]
	var price: int = Economy.card_price(id)
	if job.creds < price:
		return "not enough Creds"
	job.creds -= price
	var card: CardInstance = CardCatalogue.make_card(id, job.new_uid())
	job.deck.append(card)
	job.shop.card_slots[slot] = &""
	events.append(GameEvent.new(&"CardBought", {"card": card.uid, "entry": String(id), "price": price}))
	return ""

func _buy_upgrade(events: Array[GameEvent]) -> String:
	if not _in_shop():
		return "shop closed"
	if not ScriptUpgrades.can_upgrade(job) or not job.shop.upgrade_available:
		return "no Script upgrade for sale"
	if job.creds < ScriptUpgrades.PRICE:
		return "not enough Creds"
	job.creds -= ScriptUpgrades.PRICE
	job.shop.upgrade_available = false
	var combo := ScriptUpgrades.favourite(job)
	events.append(GameEvent.new(&"ScriptUpgraded", {"script": combo, "level": ScriptUpgrades.apply(job, combo), "price": ScriptUpgrades.PRICE}))
	return ""

func _buy_pack(events: Array[GameEvent]) -> String:
	if not _in_shop():
		return "shop closed"
	if not job.shop.pack_available:
		return "pack sold"
	if job.creds < Economy.PACK_PRICE:
		return "not enough Creds"
	job.creds -= Economy.PACK_PRICE
	job.shop.pack_available = false
	var tdef: Dictionary = LevelTable.DB_TIERS[Economy.PACK_TIER]
	var entries: Array[StringName] = OfferGenerator.generate(job, Economy.PACK_SHOWN, int(tdef["special_pct"]), tdef["rarity_weights"], &"data")
	var offer: Array[CardInstance] = []
	for id in entries:
		offer.append(CardCatalogue.make_card(id, job.new_uid()))
	job.pending_data = Rewards.offer(&"pack", offer.map(func(c: CardInstance) -> Dictionary: return {"card": c}))
	events.append(GameEvent.new(&"DataOffered", {"cards": _uids(offer), "source": "pack"}))
	return ""

func _sell_daemon(args: Dictionary, events: Array[GameEvent]) -> String:
	if not _in_shop():
		return "shop closed"
	var i: int = int(args["index"])
	if i < 0 or i >= job.daemons.size():
		return "no such Daemon"
	var id: StringName = job.daemons[i]
	var price: int = DaemonCatalogue.sell_price(id)
	job.daemons.remove_at(i)
	job.creds += price
	events.append(GameEvent.new(&"DaemonSold", {"daemon": String(id), "price": price}))
	return ""

func _purge(args: Dictionary, events: Array[GameEvent]) -> String:
	if not _in_shop():
		return "shop closed"
	if not ShopGenerator.purge_block(job).is_empty():
		return "deck at minimum size"
	var price: int = ShopGenerator.purge_price(job)
	if job.creds < price:
		return "not enough Creds"
	for c in job.deck:
		if c.uid == int(args["card"]):
			job.creds -= price
			job.purge_count += 1
			job.deck.erase(c)
			events.append(GameEvent.new(&"CardPurged", {"card": c.uid, "price": price}))
			return ""
	return "card not in deck"

func _reroll(events: Array[GameEvent]) -> String:
	if not _in_shop():
		return "shop closed"
	var price: int = job.shop.reroll_price()
	if job.creds < price:
		return "not enough Creds"
	job.creds -= price
	job.shop.rerolls_this_visit += 1
	ShopGenerator.reroll(job, job.shop)
	events.append(GameEvent.new(&"ShopRerolled", {"price": price, "daemons": job.shop.daemon_slots.duplicate(), "cards": job.shop.card_slots.duplicate()}))
	return ""

func _reorder(args: Dictionary, events: Array[GameEvent]) -> String:
	if not _in_shop() and not _in_level_phase():
		return "cannot reorder now"
	var order: Array = args["order"]
	var sorted_order: Array = order.duplicate()
	sorted_order.sort()
	for i in job.daemons.size():
		if i >= sorted_order.size() or int(sorted_order[i]) != i:
			return "order must be a permutation of the installed Daemons"
	if sorted_order.size() != job.daemons.size():
		return "order must be a permutation of the installed Daemons"
	var reordered: Array[StringName] = []
	for idx in order:
		reordered.append(job.daemons[int(idx)])
	job.daemons = reordered
	events.append(GameEvent.new(&"DaemonsReordered", {"order": order}))
	return ""

func _next_level(events: Array[GameEvent]) -> String:
	if not _in_shop():
		return "shop closed"
	_start_level(job.level_number + 1, events)
	return ""

func _abandon(events: Array[GameEvent]) -> String:
	if job.is_over():
		return "job over"
	job.phase = JobState.Phase.LOST
	job.pending_data = {}
	job.pending_run = {}
	events.append(GameEvent.new(&"JobLost", {"level": job.level_number, "abandoned": true, "rep": job.rep_earned()}))
	return ""

## Stable fingerprint of the whole job state, for golden replays.
func digest() -> int:
	var parts: PackedStringArray = []
	parts.append("%d|%d|%d|%d" % [job.phase, job.level_number, job.creds, job.levels_cleared])
	if job.pilot:
		parts.append("pilot")
	var deck_ids: PackedStringArray = []
	for c in job.deck:
		deck_ids.append("%d:%s" % [c.uid, c.entry_id])
	parts.append(",".join(deck_ids))
	parts.append(",".join(PackedStringArray(job.daemons.map(func(d: StringName) -> String: return String(d)))))
	var lv: LevelState = job.level
	if lv != null:
		parts.append("%d|%d|%d|%d|%d" % [lv.score, lv.runs_left, lv.discards_left, lv.selected_target, lv.breaches])
		parts.append(",".join(PackedStringArray(lv.hand.map(func(c: CardInstance) -> String: return str(c.uid)))))
		parts.append(",".join(PackedStringArray(lv.draw_pile.map(func(c: CardInstance) -> String: return str(c.uid)))))
		parts.append(",".join(PackedStringArray(lv.salvage.map(func(c: CardInstance) -> String: return str(c.uid)))))
		for t in [lv.main] + lv.databases:
			parts.append("%d:%d:%d:%s" % [
				t.uid, 1 if t.consumed else 0, 1 if t.discovered else 0,
				",".join(PackedStringArray(t.ice.map(func(i: IceInstance) -> String: return str(i.uid)))),
			])
			if job.pilot:
				parts.append("%s|%s" % [t.kind, t.sync_ready])
			if t.discover_when != "":
				parts.append("discover|%d|%s" % [t.uid, t.discover_when])
			if t.category != &"":
				parts.append("category|%d|%s|%d" % [t.uid, t.category, 1 if t.locked else 0])
		if lv.security_cancelled:
			parts.append("security_cancelled")
	if job.rig:
		parts.append("rig|%d|%s|%d" % [job.trace, str(job.hardware), job.serviced_level])
	if job.routes:
		if job.route_version >= 2:
			parts.append("route_version|%d" % job.route_version)
		if Extraction.active(job):
			parts.append("clear_rewards|%d" % job.clear_rewards)
		if ScriptUpgrades.active(job):
			parts.append("scripts|%s|%s" % [job.script_levels, job.script_plays])
		parts.append("routes|" + ",".join(job.route_history))
	parts.append(JSON.stringify(job.rng.to_dict()))
	return "\n".join(parts).hash()


func _change_trace(amount: int, events: Array[GameEvent], parts: Array = []) -> void:
	job.trace = clampi(job.trace + amount, 0, RigRules.LIMIT)
	events.append(GameEvent.new(&"TraceChanged", {"amount": amount, "trace": job.trace, "parts": parts}))
	if job.trace >= RigRules.LIMIT:
		job.phase = JobState.Phase.LOST
		job.pending_data = {}
		job.pending_run = {}
		events.append(GameEvent.new(&"JobLost", {"level": job.level_number, "score": job.level.score, "rep": job.rep_earned(), "reason": "Trace reached 100"}))

func _buy_hardware(args: Dictionary, events: Array[GameEvent]) -> String:
	var id := str(args.get("id", ""))
	if not job.rig or job.phase != JobState.Phase.SHOP or not ShopGenerator.hardware_offers(job).has(id):
		return "hardware unavailable"
	var item: Dictionary = RigRules.HARDWARE[id]
	if job.hardware.size() >= 2 or job.hardware.has(id) or job.creds < int(item.price):
		return "hardware needs a free slot and enough Creds"
	job.creds -= int(item.price)
	job.hardware.append(id)
	if id == "ram":
		job.ram += 1
	events.append(GameEvent.new(&"HardwareInstalled", {"id": id}))
	return ""

func _cool_trace(events: Array[GameEvent]) -> String:
	if not job.rig or job.phase != JobState.Phase.SHOP or job.creds < 4 or job.serviced_level == job.level_number or job.trace == 0:
		return "relay cooling unavailable"
	job.creds -= 4
	job.serviced_level = job.level_number
	_change_trace(-15, events)
	return ""
