class_name DatabaseRewards
extends RefCounted
## Demo Database rewards: special cards, Daemons, Creds, and Trace recovery.

const TRACE_RECOVER := 10
const KINDS: Array[StringName] = [&"specials", &"daemon", &"creds", &"trace"]


static func assign(job: JobState, level: LevelState) -> void:
	for db in level.databases:
		db.reward_kind = _kind_for(db)


static func offer(job: JobState, target: TargetNode, extra_data: int) -> Dictionary:
	var kind: StringName = target.reward_kind if target.reward_kind != &"" else &"specials"
	if kind == &"daemon" and not _can_install_daemon(job):
		kind = &"creds"
	if kind == &"trace" and job.trace <= 0:
		kind = &"creds"
	match kind:
		&"daemon":
			return {"source": &"database", "kind": "daemon", "cards": [], "daemon": _pick_daemon(job), "amount": 0}
		&"creds":
			return {"source": &"database", "kind": "creds", "cards": [], "amount": 4 + target.tier}
		&"trace":
			return {"source": &"database", "kind": "trace", "cards": [], "amount": TRACE_RECOVER}
		_:
			var tdef: Dictionary = LevelTable.DB_TIERS[target.tier]
			var shown: int = int(tdef["shown"]) + extra_data
			var entries: Array[StringName] = OfferGenerator.generate(job, shown, 100, tdef["rarity_weights"], &"data")
			var cards: Array[CardInstance] = []
			for id in entries:
				cards.append(CardCatalogue.make_card(id, job.new_uid()))
			return {"source": &"database", "kind": "specials", "cards": cards, "amount": 0}


static func take(job: JobState, pending: Dictionary, index: int, events: Array[GameEvent]) -> String:
	var kind := str(pending.get("kind", "specials"))
	if kind in ["daemon", "creds", "trace"]:
		if index < -1 or index > 0:
			return "bad data index"
		if index < 0:
			events.append(GameEvent.new(&"DataPicked", {"card": -1, "kind": kind}))
			return ""
		match kind:
			"daemon":
				var daemon_id: StringName = pending.get("daemon", &"")
				if daemon_id == &"" or not DaemonCatalogue.DEFS.has(daemon_id):
					return "no Daemon offered"
				if job.daemons.size() >= job.ram:
					return "RAM full"
				if job.daemons.has(daemon_id):
					return "Daemon already installed"
				job.daemons.append(daemon_id)
				events.append(GameEvent.new(&"DataPicked", {"card": -1, "kind": kind, "daemon": String(daemon_id)}))
			"creds":
				var amount: int = int(pending.get("amount", 0))
				job.creds += amount
				events.append(GameEvent.new(&"DataPicked", {"card": -1, "kind": kind, "amount": amount}))
			"trace":
				var recover: int = int(pending.get("amount", TRACE_RECOVER))
				job.trace = clampi(job.trace - recover, 0, RigRules.LIMIT)
				events.append(GameEvent.new(&"TraceChanged", {"amount": -recover, "trace": job.trace}))
				events.append(GameEvent.new(&"DataPicked", {"card": -1, "kind": kind, "amount": recover}))
		return ""
	return ""


static func _kind_for(db: TargetNode) -> StringName:
	match db.category:
		TargetNode.VISIBLE:
			return &"specials"
		TargetNode.ENCRYPTED:
			return &"daemon"
		TargetNode.HIDDEN:
			return &"trace" if db.uid % 2 == 0 else &"creds"
		_:
			return &"specials"


static func _can_install_daemon(job: JobState) -> bool:
	return job.daemons.size() < job.ram and _pick_daemon(job) != &""


static func _pick_daemon(job: JobState) -> StringName:
	var pool: Array[StringName] = []
	for id in DaemonCatalogue.ids():
		if job.unlocked_daemons.has(id) and not job.daemons.has(id):
			pool.append(id)
	if pool.is_empty():
		return &""
	return pool[job.rng.randi_range(&"data", 0, pool.size() - 1)]
