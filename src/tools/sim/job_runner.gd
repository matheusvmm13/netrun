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
## (leave at the first hub where Trace has reached that value).
static func valid_jack_out(policy: String) -> bool:
	if policy == "never":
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
	return false

static func run_job(config: Dictionary, bot: Bot) -> Dictionary:
	var engine: JobEngine = JobEngine.create(config)
	var opening: Array[GameEvent] = engine.start()
	var job: JobState = engine.job
	var rec: Dictionary = {"levels": [], "runs": [], "rejected": 0, "commands": 0, "pays": [], "salvage_played": 0, "salvage_drops": 0,
		"demo": job.routes, "haul": 0, "jack_out_level": 0, "fail_cause": "",
		"offers": [], "picks": [], "buys": 0, "db_breached": [], "market_reached": false, "piece_before_market": false}
	var jack_out := str(config.get("jack_out", "never"))
	var cur: Dictionary = {}
	var pending_context: Dictionary = {}
	for e in opening:
		if e.type == &"DataOffered":
			rec["offers"].append(str(e.data["source"]))
	while not job.is_over() and rec["commands"] < MAX_COMMANDS:
		if cur.is_empty() and job.level != null and not job.level.cleared:
			cur = _begin_level(job)
		if _jacks_out(job, jack_out):
			rec["jack_out_level"] = job.level_number
			break
		var cmd: Command = _next_command(engine, bot)
		var pre: Dictionary = _snapshot(job, cmd)
		var events: Array[GameEvent] = engine.apply(cmd)
		rec["commands"] += 1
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
	rec["trace"] = job.trace
	rec["routes"] = job.route_history.duplicate()
	rec["hardware"] = job.hardware.duplicate()
	rec["digest"] = engine.digest()
	return rec

static func _next_command(engine: JobEngine, bot: Bot) -> Command:
	var job: JobState = engine.job
	if not job.pending_data.is_empty():
		return Commands.pick_data(bot.choose_data(engine))
	match job.phase:
		JobState.Phase.LEVEL:
			var cmd := bot.level_turn(engine)
			# Protocol Jobs (the live demo) choose Scrape before the Run, without seeing the result.
			if job.protocols and cmd.type == Commands.RUN:
				var target: TargetNode = job.level.target(int(cmd.args["target"]))
				if target != null and not target.ice.is_empty():
					return Commands.run_with_scrape(target.uid, cmd.args["cards"],
						bot.choose_scrape(engine, target, cmd.args["cards"]))
			return cmd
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

static func _begin_level(job: JobState) -> Dictionary:
	var level: LevelState = job.level
	var ice_main: Array = level.main.ice.map(func(i: IceInstance) -> String: return String(i.ice_id))
	var ice_db: Array = []
	for d in level.databases:
		for i in d.ice:
			ice_db.append(String(i.ice_id))
	return {"index": level.index, "target": level.target_score, "runs_total": level.runs_total, "main_ice": ice_main, "db_ice": ice_db,
		"db_count": level.databases.size(), "daemons": job.daemons.size(), "hand_scores": [], "breaches": 0, "main_runs": 0, "db_runs": 0,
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
	elif cmd.type == Commands.PAY_SCRAPE and not job.pending_run.is_empty():
		var t2: TargetNode = job.level.target(int(job.pending_run["target_id"]))
		pre["target_main"] = t2.is_main
		pre["runs_left"] = job.level.runs_left
		pre["ice"] = t2.ice.map(func(i: IceInstance) -> String: return String(i.ice_id))
	return pre

static func _observe(rec: Dictionary, cur: Dictionary, pre: Dictionary, cmd: Command, events: Array[GameEvent], job: JobState) -> void:
	for e in events:
		match e.type:
			&"SecurityPulse":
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
				if not (pre.get("ice", []) as Array).is_empty():
					cur["ice_runs"] += 1
					var ung: int = int(e.data["unguarded"])
					if ung > 0:
						cur["loss_sum"] += float(ung - int(e.data["hand_score"])) / float(ung)
					if e.data["floor_applied"]:
						cur["floor_runs"] += 1
					for ice_id in pre["ice"]:
						rec["runs"].append({"ice": ice_id, "main": pre["target_main"], "kind": "fire"})
			&"SubroutineFired":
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
				if e.data.get("card", -1) != -1 or e.data.has("daemon") or e.data.has("creds") or e.data.has("trace"):
					rec["picks"].append(str(e.data.get("source", "")))
			&"DaemonBought", &"CardBought", &"HardwareInstalled":
				rec["buys"] += 1
			&"ShopOpened":
				if not rec["market_reached"]:
					rec["market_reached"] = true
					rec["piece_before_market"] = not job.daemons.is_empty() or job.deck.any(
						func(c: CardInstance) -> bool: return c.effect_id != &"")
			&"LevelCleared":
				rec["haul"] += int(e.data["reward"])

static func _end_level(rec: Dictionary, cur: Dictionary, job: JobState) -> void:
	var level: LevelState = job.level
	cur["trace_end"] = job.trace
	cur["cleared"] = level.cleared
	cur["runs_used"] = level.runs_total - level.runs_left
	cur["final_score"] = level.score
	cur["daemons_end"] = job.daemons.size()
	rec["levels"].append(cur)
