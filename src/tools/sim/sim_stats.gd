class_name SimStats
extends RefCounted
## Mergeable aggregation of JobRunner records. Everything is a number, a string-keyed dictionary or an array,
## so shard results can be written as JSON and merged.

static func _inc(d: Dictionary, key: Variant, n: float = 1.0) -> void:
	d[str(key)] = d.get(str(key), 0.0) + n

static func _sub(d: Dictionary, key: String) -> Dictionary:
	if not d.has(key):
		d[key] = {}
	return d[key]

static func _arr(d: Dictionary, key: String) -> Array:
	if not d.has(key):
		d[key] = []
	return d[key]

static func add(stats: Dictionary, rec: Dictionary) -> void:
	_inc(stats, "jobs")
	if rec.get("trace", 0) >= RigRules.LIMIT:
		_inc(stats, "traced")
	_arr(stats, "trace_end").append(rec.get("trace", 0))
	for id in rec.get("hardware", []):
		_inc(_sub(stats, "hardware"), id)
	for key in ["pulses", "scripts", "routes"]:
		for value in rec.get(key, []):
			_inc(_sub(stats, key), value)
	if rec["won"]:
		_inc(stats, "wins")
	var exit_level: int = rec.get("jack_out_level", 0)
	_inc(_sub(stats, "death_level"), "won" if rec["won"] else ("out" if exit_level > 0 else str(rec["death_level"])))
	if rec.get("demo", false):
		var extraction: Dictionary = _sub(stats, "extraction")
		_inc(extraction, "jobs")
		_inc(extraction, "haul", rec["haul"])
		_inc(extraction, "haul_sq", float(rec["haul"]) * float(rec["haul"]))
		if rec["won"]:
			_inc(extraction, "won")
		elif exit_level > 0:
			_inc(extraction, "out_%d" % exit_level)
		else:
			_inc(extraction, "lost_%s" % rec["fail_cause"])
		_inc(extraction, "creds_before_market", rec["creds_earned"][0])
		_inc(extraction, "creds_after_market", rec["creds_earned"][1])
		_inc(extraction, "creds_spent", rec["creds_spent"])
		_inc(extraction, "creds_sold", rec["creds_sold"])
		if rec["won"] or exit_level > 0:
			_inc(extraction, "unspent", rec["unspent"])
		for hub: Dictionary in rec["hubs"]:
			if exit_level == hub["level"]:
				continue
			var odds: Dictionary = _sub(_sub(stats, "hubs"), "%d|%d" % [hub["level"], mini(int(hub["trace"]) / 15, 4)])
			_inc(odds, "went")
			_inc(odds, "cleared", int(rec["levels_cleared"] > hub["level"]))
	if rec.get("demo", false) and not rec.get("offers", []).is_empty():
		var builds: Dictionary = _sub(stats, "builds")
		_inc(builds, "jobs")
		var decisions: int = rec["offers"].size() + int(rec["buys"])
		_inc(builds, "decisions", decisions)
		_inc(builds, "purges", rec.get("purges", 0))
		for combo: int in rec.get("script_levels", {}):
			_inc(_sub(builds, "upgraded"), Protocols.SCRIPTS[combo], rec["script_levels"][combo])
			if rec["won"]:
				_inc(_sub(builds, "upgraded_won"), Protocols.SCRIPTS[combo])
		if rec["levels"].size() >= LevelTable.FINAL_LEVEL:
			_inc(builds, "vault_jobs")
			_inc(builds, "vault_decisions", decisions)
			if decisions >= 8:
				_inc(builds, "vault_eight")
		if rec["market_reached"]:
			_inc(builds, "market_jobs")
			if rec["piece_before_market"]:
				_inc(builds, "market_piece")
		if rec["db_breached"].has("L1 visible"):
			_inc(builds, "l1_visible")
		for breach: String in rec["db_breached"]:
			_inc(_sub(builds, "breached"), breach.get_slice(" ", 1))
		for source in rec["offers"]:
			_inc(_sub(builds, "offered"), source)
		for source in rec["picks"]:
			_inc(_sub(builds, "taken"), source)
	if rec.get("demo", false):
		var intrusion: Dictionary = _sub(stats, "intrusion")
		_inc(intrusion, "jobs")
		for key in ["breaks_granted", "breaks_used", "breaks_suppressed"]:
			_inc(intrusion, key, rec.get(key, 0))
		for run: Dictionary in rec.get("run_trace", []):
			_inc(_sub(intrusion, "runs"), run["level"])
			for part: Dictionary in run["parts"]:
				_inc(_sub(intrusion, "trace_by_source"), part["source"], part["amount"])
				_inc(_sub(intrusion, "trace_by_level"), run["level"], part["amount"])
	if rec.get("demo", false):
		var power: Dictionary = _sub(stats, "power")
		for lv: Dictionary in rec["levels"]:
			if not (lv["main_scores"] as Array).is_empty():
				_arr(_sub(power, "best"), str(lv["index"])).append(lv["main_scores"].max())
			for credit: Dictionary in lv.get("credit", []):
				var share: Dictionary = _sub(_sub(power, "credit"), str(lv["index"]))
				_inc(share, "hands")
				_inc(share, "daemons", 1.0 - float(credit.no_daemons) / float(credit.full))
				_inc(share, "built", float(int(credit.get("pieces", 0)) >= 2))
				_inc(share, "protocol", float(credit.get("protocol", 0)))
				_inc(share, "protocol3", float(credit.get("big", 0)))
				_inc(share, "upgrades", 1.0 - float(credit.no_upgrades) / float(credit.full))
			if lv["cleared"] and lv["runs_used"] == 1:
				_inc(_sub(power, "one_run"), str(lv["index"]))
		for step in [500, 1000, 2000]:
			if rec["levels"].any(func(lv: Dictionary) -> bool: return lv["hand_scores"].any(func(n: int) -> bool: return n >= step)):
				_inc(_sub(power, "reached"), str(step))
	_inc(stats, "rejected_commands", rec["rejected"])
	_inc(stats, "commands", rec["commands"])
	var win_scores: Array = []
	var all_scores: Array = []
	for lv: Dictionary in rec["levels"]:
		var li: String = str(lv["index"])
		_arr(_sub(stats, "trace_by_server"), li).append(lv.get("trace_end", 0))
		_inc(_sub(stats, "reached"), li)
		if rec.get("demo", false) and lv["index"] > 1:
			var outcome: String = lv.get("security", "")
			_inc(_sub(_sub(stats, "security"), li), outcome if outcome != "" else "ended_early")
		if lv["cleared"]:
			_inc(_sub(stats, "cleared"), li)
			_inc(_sub(_sub(stats, "runs_used_cleared"), li), lv["runs_used"])
			_inc(_sub(stats, "unused_runs_cleared_sum"), li, lv["runs_total"] - lv["runs_used"])
		_inc(_sub(stats, "runs_used_all"), li, lv["runs_used"])
		_arr(_sub(stats, "hand_scores"), li).append_array(lv["hand_scores"])
		_arr(_sub(stats, "score_ratio"), li).append(float(lv["final_score"]) / float(lv["target"]))
		all_scores.append_array(lv["hand_scores"])
		if lv["breaches"] > 0:
			_inc(_sub(stats, "level_with_breach"), li)
		_inc(_sub(stats, "breaches"), li, lv["breaches"])
		_inc(_sub(stats, "main_runs"), li, lv["main_runs"])
		_inc(_sub(stats, "db_runs"), li, lv["db_runs"])
		_inc(_sub(stats, "ice_runs"), li, lv["ice_runs"])
		_inc(_sub(stats, "floor_runs"), li, lv["floor_runs"])
		_inc(_sub(stats, "loss_sum"), li, lv["loss_sum"])
		if not (lv["main_ice"] as Array).is_empty():
			_inc(_sub(stats, "main_ice_levels"), li)
			if lv["paid_main"]:
				_inc(_sub(stats, "main_ice_levels_paid"), li)
			for ice_id in lv["main_ice"]:
				_inc(_sub(_sub(stats, "main_ice_present"), ice_id), "levels")
				if lv["cleared"]:
					_inc(_sub(_sub(stats, "main_ice_present"), ice_id), "cleared")
		for ice_id in lv["db_ice"]:
			_inc(_sub(_sub(stats, "db_ice_present"), ice_id), "levels")
			if lv["cleared"]:
				_inc(_sub(_sub(stats, "db_ice_present"), ice_id), "cleared")
		if lv["index"] == LevelTable.FINAL_LEVEL:
			_inc(_sub(stats, "boss_daemons"), lv["daemons"])
	for e: Dictionary in rec["runs"]:
		match e["kind"]:
			"fire":
				_inc(_sub(_sub(stats, "ice"), e["ice"]), "runs")
				_inc(_sub(_sub(stats, "ice"), e["ice"]), "runs_main" if e["main"] else "runs_db")
			"sub":
				_inc(_sub(stats, "subs"), e["sub"])
				if e["broken"]:
					_inc(_sub(stats, "subs_broken"), e["sub"])
			"sever":
				_inc(stats, "severs")
	for p: Dictionary in rec["pays"]:
		_inc(_sub(_sub(stats, "ice"), p["ice"]), "paid")
		_inc(stats, "pays")
		_inc(stats, "pays_main" if p["main"] else "pays_db")
		if p["last"]:
			_inc(stats, "pays_last_run")
	_inc(stats, "salvage_played", rec["salvage_played"])
	_inc(stats, "salvage_drops", rec["salvage_drops"])
	var seen_daemons: Dictionary = {}
	for d in rec["daemons"]:
		_inc(_sub(stats, "daemon_end"), d)
		if rec["won"]:
			_inc(_sub(stats, "daemon_end_won"), d)
	var seen_cards: Dictionary = {}
	for c in rec["special_cards"]:
		if seen_cards.has(c):
			continue
		seen_cards[c] = true
		_inc(_sub(stats, "card_end"), c)
		if rec["won"]:
			_inc(_sub(stats, "card_end_won"), c)
	if rec["won"]:
		var has_rare: bool = false
		for c in seen_cards:
			if CardCatalogue.rarity_of(StringName(c)) == 2:
				has_rare = true
		if has_rare:
			_inc(stats, "won_with_rare_card")
		var sorted_scores: Array = all_scores.duplicate()
		sorted_scores.sort()
		if not sorted_scores.is_empty():
			var median: float = float(sorted_scores[sorted_scores.size() / 2])
			_arr(stats, "peak_over_median").append(float(sorted_scores[sorted_scores.size() - 1]) / maxf(1.0, median))
		_inc(stats, "won_deck_size_sum", rec["deck_size"])

static func merge(into: Dictionary, other: Dictionary) -> void:
	for k in other:
		var v: Variant = other[k]
		if v is Dictionary:
			if not into.has(k):
				into[k] = {}
			merge(into[k], v)
		elif v is Array:
			if not into.has(k):
				into[k] = []
			into[k].append_array(v)
		else:
			into[k] = into.get(k, 0.0) + float(v)
