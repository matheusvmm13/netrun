class_name JobRunner
extends RefCounted
## Plays one seeded job with a bot and returns a plain-data record for SimStats.

const POLICIES := {
	"safe": ["market", "ghost", "ghost"],
	"cache": ["cache", "cache", "ghost"],
	"profit": ["market", "ghost", "market"],
}

const MAX_COMMANDS: int = 600

static func make_bot(bot_name: String, bot_seed: int) -> Bot:
	match bot_name:
		"greedy":
			return GreedyBot.new(bot_seed)
		"heuristic":
			return HeuristicBot.new(bot_seed)
		"novice":
			return NoviceBot.new(bot_seed)
	push_error("unknown bot %s" % bot_name)
	return null

## Jack Out policies: "never", "after1".."after3" (leave after that Server) or "trace1".."trace100"
## (leave at the first hub where Trace has reached that value), "stakes" (leave when the hub's own numbers
## make going deeper a losing bet) or "careful" (the same, but going deeper must look 25% better).
static func valid_jack_out(policy: String) -> bool:
	if policy in ["never", "stakes", "careful"]:
		return true
	for kind in [["after", LevelTable.FINAL_LEVEL - 1], ["trace", RigRules.LIMIT]]:
		var n := policy.trim_prefix(kind[0])
		if n != policy and n.is_valid_int():
			return int(n) >= 1 and int(n) <= int(kind[1])
	return false

## The hub offers Jack Out after every cleared Server except the last.
static func _jacks_out(job: JobState, policy: String) -> bool:
	if job.phase != JobState.Phase.ROUTE:
		return false
	if policy.begins_with("after"):
		return job.level_number >= int(policy.trim_prefix("after"))
	if policy.begins_with("trace"):
		return job.trace >= int(policy.trim_prefix("trace"))
	if policy in ["stakes", "careful"] and Extraction.active(job):
		var payout := Extraction.payout(job)
		var worth := _clear_odds(job) * (payout + Extraction.next_gain(job))
		return worth < payout * (1.25 if policy == "careful" else 1.0)
	return false

## A player's rough odds of clearing the next Server, from Trace alone: about five Runs at the listed Trace plus 3
## each for ICE. Fitted to the novice bot's clear rate by Trace at the hub (baselines/phase4).
static func _clear_odds(job: JobState) -> float:
	var ahead := job.trace + 5 * (RigRules.base_trace(job, job.level_number + 1) + 3)
	return clampf(1.0 - (ahead - 80) / 50.0, 0.05, 0.95)

static func run_job(config: Dictionary, bot: Bot) -> Dictionary:
	var engine: JobEngine = JobEngine.create(config)
	var opening: Array[GameEvent] = engine.start()
	var job: JobState = engine.job
	var rec: Dictionary = {"levels": [], "runs": [], "rejected": 0, "commands": 0, "pays": [], "salvage_played": 0, "salvage_drops": 0,
		"demo": job.routes, "haul": 0, "jack_out_level": 0, "fail_cause": "",
		"offers": [], "picks": [], "buys": 0, "db_breached": [], "market_reached": false, "piece_before_market": false,
		"breaks_granted": 0, "breaks_used": 0, "breaks_suppressed": 0, "run_trace": [], "hubs": [], "creds_earned": [0, 0], "creds_spent": 0, "creds_sold": 0, "purges": 0}
	var jack_out := str(config.get("jack_out", "never"))
	var cur: Dictionary = {}
	var pending_context: Dictionary = {}
	for e in opening:
		if e.type == &"DataOffered":
			rec["offers"].append(str(e.data["source"]))
	while not job.is_over() and rec["commands"] < MAX_COMMANDS:
		if cur.is_empty() and job.level != null and not job.level.cleared:
			cur = _begin_level(job)
		if job.phase == JobState.Phase.ROUTE:
			rec["hubs"].append({"level": job.level_number, "trace": job.trace, "payout": Extraction.payout(job),
				"gain": Extraction.next_gain(job), "odds": _clear_odds(job)})
		if _jacks_out(job, jack_out):
			rec["haul"] = Extraction.payout(job)
			rec["jack_out_level"] = job.level_number
			break
		var cmd: Command = _next_command(engine, bot)
		if cmd.type == Commands.RUN and TimingRules.active(job):
			Commands.with_timing(cmd, bot.tap())
		var pre: Dictionary = _snapshot(job, cmd)
		var creds_before: int = job.creds
		var shopping: bool = job.phase == JobState.Phase.SHOP
		var events: Array[GameEvent] = engine.apply(cmd)
		rec["commands"] += 1
		if shopping:
			rec["creds_spent"] += maxi(0, creds_before - job.creds)
			rec["creds_sold"] += maxi(0, job.creds - creds_before)
		else:
			rec["creds_earned"][1 if rec["market_reached"] else 0] += maxi(0, job.creds - creds_before)
		if events.size() == 1 and events[0].type == &"CommandRejected":
			rec["rejected"] += 1
			if rec["rejected"] > 5:
				break
			continue
		_observe(rec, cur, pre, cmd, events, job)
		if job.phase in [JobState.Phase.ROUTE, JobState.Phase.SHOP] or job.is_over():
			if not cur.is_empty():
				_end_level(rec, cur, job)
				cur = {}
	if not cur.is_empty():
		_end_level(rec, cur, job)
	rec["won"] = job.phase == JobState.Phase.WON
	# The Payout is secured by Jacking Out or winning, and lost with the Job otherwise.
	if not rec["won"] and rec["jack_out_level"] == 0:
		rec["haul"] = 0
		if job.rig and job.trace >= RigRules.LIMIT:
			rec["fail_cause"] = "trace"
		elif job.level != null and job.level.runs_left <= 0:
			rec["fail_cause"] = "runs"
		else:
			rec["fail_cause"] = "other"
	rec["levels_cleared"] = job.levels_cleared
	rec["death_level"] = job.level_number
	rec["daemons"] = job.daemons.map(func(d: StringName) -> String: return String(d))
	rec["special_cards"] = job.deck.filter(func(c: CardInstance) -> bool: return c.effect_id != &"").map(func(c: CardInstance) -> String: return String(c.entry_id))
	rec["deck_size"] = job.deck.size()
	rec["creds_end"] = job.creds
	rec["unspent"] = Extraction.unspent(job)
	rec["trace"] = job.trace
	rec["routes"] = job.route_history.duplicate()
	rec["hardware"] = job.hardware.duplicate()
	rec["script_levels"] = job.script_levels.duplicate()
	rec["digest"] = engine.digest()
	return rec

static func _next_command(engine: JobEngine, bot: Bot) -> Command:
	var job: JobState = engine.job
	if not job.pending_data.is_empty():
		return Commands.pick_data(bot.choose_data(engine))
	match job.phase:
		JobState.Phase.LEVEL:
			return _demo_turn(engine, bot) if job.protocols else bot.level_turn(engine)
		JobState.Phase.AWAITING_PAYMENT:
			return Commands.pay_scrape(bot.choose_payment(engine))
		JobState.Phase.ROUTE:
			if NetworkRoutes.deep_dive(job):
				return Commands.go_deeper()
			var fork := job.level_number - 1
			var id: String = POLICIES[engine.config.get("policy", "safe")][fork]
			if not NetworkRoutes.available(job, id):
				id = NetworkRoutes.FORKS[fork][0]
			return Commands.choose_route(id)
		JobState.Phase.SHOP:
			return bot.shop_turn(engine)
	return Commands.abandon()

## A protocol Job (the live demo) turn: Scrape is chosen before the Run, and the warning that a Run or
## Discard would take Trace to the limit is heeded whenever something else survives.
static func _demo_turn(engine: JobEngine, bot: Bot) -> Command:
	var job: JobState = engine.job
	var cmd := bot.level_turn(engine)
	if cmd.type == Commands.DISCARD and job.rig and job.trace + 1 >= RigRules.LIMIT:
		var play: Dictionary = PlayFinder.best_plays(job, bot.as_read(job, job.level.main),
			PlayFinder.subsets(PlayFinder.pool(job.level), true, Protocols.scoring_only(job), job))[0]
		cmd = Commands.run(TargetNode.MAIN_ID, PlayFinder.uids(play["cards"]))
	if cmd.type != Commands.RUN:
		return cmd
	var target: TargetNode = job.level.target(int(cmd.args["target"]))
	if target == null:
		return cmd
	var cards: Array = cmd.args["cards"]
	var scrape: Array = bot.choose_scrape(engine, target, cards) if not target.ice.is_empty() else []
	if job.rig and job.trace + _trace_of(job, target, cards, scrape) >= RigRules.LIMIT:
		var safer: Dictionary = _surviving_run(job, target, cards)
		if not safer.is_empty():
			target = safer["target"]
			cards = safer["cards"]
			scrape = safer["scrape"]
	bot.mark_read(job, target)
	if target.ice.is_empty():
		return Commands.run(target.uid, cards)
	return Commands.run_with_scrape(target.uid, cards, scrape)

static func _trace_of(job: JobState, target: TargetNode, card_uids: Array, scrape: Array) -> int:
	var cards: Array = card_uids.map(func(uid: int) -> CardInstance: return job.level.find_play_card(uid))
	var removed: Array = target.ice.filter(func(i: IceInstance) -> bool: return scrape.has(i.uid))
	return RunResolver.compute(job, job.level, Bot.without(target, removed), cards).trace_gain

## The affordable Scrape that keeps Trace under the limit with the most net Power, or an empty dictionary.
static func _surviving_scrape(job: JobState, target: TargetNode, card_uids: Array) -> Dictionary:
	var cards: Array = card_uids.map(func(uid: int) -> CardInstance: return job.level.find_play_card(uid))
	var budget: RunComputation = ScrapeRules.budget(job, target, cards)
	var best: Dictionary = {}
	for removed: Array in ScrapeRules.all_subsets(target.ice):
		var cost: int = ScrapeRules.total_cost(job, budget, removed)
		if cost > budget.hand_score:
			continue
		var comp: RunComputation = RunResolver.compute(job, job.level, Bot.without(target, removed), cards)
		var net: int = 0 if comp.severed else maxi(0, comp.hand_score - cost)
		if job.trace + comp.trace_gain < RigRules.LIMIT and (best.is_empty() or net > best["net"]):
			best = {"target": target, "cards": card_uids, "scrape": PlayFinder.uids_of_ice(removed), "net": net}
	return best

## Keeps the chosen Script if some Scrape saves it; otherwise looks through every other Script and target.
static func _surviving_run(job: JobState, chosen: TargetNode, chosen_cards: Array) -> Dictionary:
	var found: Dictionary = _surviving_scrape(job, chosen, chosen_cards)
	if not found.is_empty():
		return found
	var plays: Array = PlayFinder.subsets(PlayFinder.pool(job.level), true, Protocols.scoring_only(job), job)
	plays.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["estimate"] > b["estimate"])
	var targets: Array = [job.level.main] + job.level.live_databases()
	for play: Dictionary in plays:
		for target: TargetNode in targets:
			found = _surviving_scrape(job, target, PlayFinder.uids(play["cards"]))
			if not found.is_empty():
				return found
	return {}

static func _begin_level(job: JobState) -> Dictionary:
	var level: LevelState = job.level
	var ice_main: Array = level.main.ice.map(func(i: IceInstance) -> String: return String(i.ice_id))
	var ice_db: Array = []
	for d in level.databases:
		for i in d.ice:
			ice_db.append(String(i.ice_id))
	return {"index": level.index, "target": level.target_score, "runs_total": level.runs_total, "main_ice": ice_main, "db_ice": ice_db,
		"db_count": level.databases.size(), "daemons": job.daemons.size(), "security": "", "hand_scores": [], "main_scores": [], "breaches": 0, "main_runs": 0, "db_runs": 0,
		"paid_main": false, "ice_runs": 0, "floor_runs": 0, "loss_sum": 0.0}

static func _snapshot(job: JobState, cmd: Command) -> Dictionary:
	var pre: Dictionary = {}
	if cmd.type == Commands.RUN and job.level != null:
		var t: TargetNode = job.level.target(int(cmd.args["target"]))
		if t != null:
			pre["target_main"] = t.is_main
			var removed: Array = cmd.args.get("pre_scrape", [])
			pre["ice"] = t.ice.filter(func(i: IceInstance) -> bool: return not removed.has(i.uid)).map(
				func(i: IceInstance) -> String: return String(i.ice_id))
			pre["runs_left"] = job.level.runs_left
			var n_salvage: int = 0
			for uid in cmd.args["cards"]:
				for c in job.level.salvage:
					if c.uid == int(uid):
						n_salvage += 1
			pre["salvage_played"] = n_salvage
			if job.rig and t.is_main:
				pre["credit"] = _credit(job, t, cmd.args["cards"], removed)
	elif cmd.type == Commands.PAY_SCRAPE and not job.pending_run.is_empty():
		var t2: TargetNode = job.level.target(int(job.pending_run["target_id"]))
		pre["target_main"] = t2.is_main
		pre["runs_left"] = job.level.runs_left
		pre["ice"] = t2.ice.map(func(i: IceInstance) -> String: return String(i.ice_id))
	return pre

## Daemons and Script upgrades that back the kind of Script this Job plays most.
static func _build_pieces(job: JobState) -> int:
	var played := {}
	for combo: int in job.script_plays:
		var family := BuildFit.family_of(combo)
		if family != &"":
			played[family] = int(played.get(family, 0)) + int(job.script_plays[combo])
	var main := &""
	for family: StringName in played:
		if played[family] > int(played.get(main, 0)):
			main = family
	if main == &"":
		return 0
	var pieces := 0
	for id in job.daemons:
		pieces += int(DaemonCatalogue.def(id).get("family", &"") == main)
	for combo: int in job.script_levels:
		if BuildFit.family_of(combo) == main:
			pieces += int(job.script_levels[combo])
	return pieces


## What the same hand would score without Daemons, and without Script upgrades.
static func _credit(job: JobState, target: TargetNode, card_uids: Array, removed: Array) -> Dictionary:
	var rest := Bot.without(target, target.ice.filter(func(i: IceInstance) -> bool: return removed.has(i.uid)))
	var cards: Array = card_uids.map(func(uid: int) -> CardInstance: return job.level.find_play_card(uid))
	var daemons := job.daemons.duplicate()
	var levels := job.script_levels
	var full := RunResolver.compute(job, job.level, rest, cards)
	job.daemons.clear()
	var no_daemons := RunResolver.compute(job, job.level, rest, cards).hand_score
	job.daemons.assign(daemons)
	job.script_levels = {}
	var no_upgrades := RunResolver.compute(job, job.level, rest, cards).hand_score
	job.script_levels = levels
	var counts := ProtocolPower.counts(job, full.cards, full.scoring)
	return {"full": full.hand_score, "no_daemons": no_daemons, "no_upgrades": no_upgrades,
		"protocol": int(ProtocolPower.active(job) and counts.max() >= ProtocolPower.FROM), "pieces": _build_pieces(job), "big": int(counts.max() >= 3)}

static func _observe(rec: Dictionary, cur: Dictionary, pre: Dictionary, cmd: Command, events: Array[GameEvent], job: JobState) -> void:
	for e in events:
		match e.type:
			&"SecurityCancelled":
				cur["security"] = "cancelled"
			&"SecurityPulse":
				cur["security"] = "fired"
				rec.get_or_add("pulses", []).append(e.data.name)
			&"RunCommitted":
				if job.protocols:
					rec.get_or_add("scripts", []).append(e.data.combo_name)
				if pre.get("target_main", true):
					cur["main_runs"] += 1
				else:
					cur["db_runs"] += 1
				rec["salvage_played"] += int(pre.get("salvage_played", 0))
			&"HandScored":
				cur["hand_scores"].append(int(e.data["hand_score"]))
				if pre.get("target_main", true):
					cur["main_scores"].append(int(e.data["hand_score"]))
				if pre.has("credit") and int(pre.credit.full) > 0:
					cur.get_or_add("credit", []).append(pre.credit)
				if not (pre.get("ice", []) as Array).is_empty():
					cur["ice_runs"] += 1
					var ung: int = int(e.data["unguarded"])
					if ung > 0:
						cur["loss_sum"] += float(ung - int(e.data["hand_score"])) / float(ung)
					if e.data["floor_applied"]:
						cur["floor_runs"] += 1
					for ice_id in pre["ice"]:
						rec["runs"].append({"ice": ice_id, "main": pre["target_main"], "kind": "fire"})
				rec["breaks_granted"] += int(e.data.get("breaks", 0))
				rec["breaks_suppressed"] += int(e.data.get("breaks_suppressed", 0))
			&"TraceChanged":
				if not e.data.parts.is_empty():
					rec["run_trace"].append({"level": job.level_number, "parts": e.data.parts})
			&"SubroutineFired":
				rec["breaks_used"] += int(e.data["broken"])
				rec["runs"].append({"sub": String(e.data["sub"]), "broken": e.data["broken"], "kind": "sub"})
			&"RunCancelled":
				rec["runs"].append({"kind": "sever"})
			&"IceDestroyed":
				var last: bool = int(pre.get("runs_left", 2)) <= 1
				rec["pays"].append({"ice": String(e.data["ice_id"]), "main": bool(pre.get("target_main", true)), "last": last})
				if pre.get("target_main", true):
					cur["paid_main"] = true
			&"SalvageDropped":
				rec["salvage_drops"] += 1
			&"DatabaseBreached":
				cur["breaches"] += 1
				for db in job.level.databases:
					if db.uid == int(e.data["target"]) and db.category != &"":
						rec["db_breached"].append("L%d %s" % [job.level.index, db.category])
			&"DataOffered":
				rec["offers"].append(str(e.data["source"]))
			&"DataPicked":
				if e.data.get("card", -1) != -1 or e.data.has("daemon") or e.data.has("creds") or e.data.has("trace") or e.data.has("script"):
					rec["picks"].append(str(e.data.get("source", "")))
			&"ScriptUpgraded":
				rec["buys"] += 1
			&"DaemonBought", &"CardBought", &"HardwareInstalled":
				rec["buys"] += 1
			&"CardPurged":
				rec["buys"] += 1
				rec["purges"] += 1
			&"ShopOpened":
				if not rec["market_reached"]:
					rec["market_reached"] = true
					rec["piece_before_market"] = not job.daemons.is_empty() or job.deck.any(
						func(c: CardInstance) -> bool: return c.effect_id != &"")
			&"LevelCleared":
				rec["haul"] = Extraction.payout(job)

static func _end_level(rec: Dictionary, cur: Dictionary, job: JobState) -> void:
	var level: LevelState = job.level
	cur["trace_end"] = job.trace
	cur["cleared"] = level.cleared
	cur["runs_used"] = level.runs_total - level.runs_left
	cur["final_score"] = level.score
	cur["daemons_end"] = job.daemons.size()
	rec["levels"].append(cur)
