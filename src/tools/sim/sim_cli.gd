extends SceneTree
## Runs one shard of the balance simulation and writes mergeable JSON.
## godot --headless --path . -s res://src/tools/sim/sim_cli.gd -- --bot heuristic --jobs 1000 --seed 1 --shard 0/4 --out /tmp/x.json

func _init() -> void:
	var opts: Dictionary = _parse(OS.get_cmdline_user_args())
	var bot_name: String = opts.get("bot", "heuristic")
	var jobs: int = int(opts.get("jobs", 200))
	var base_seed: int = int(opts.get("seed", 1))
	var shard: PackedStringArray = String(opts.get("shard", "0/1")).split("/")
	var shard_i: int = int(shard[0])
	var shard_n: int = int(shard[1])
	var config: Dictionary = {"unlock_all": String(opts.get("unlock", "all")) == "all", "starter_deck": String(opts.get("deck", "standard_issue"))}
	if opts.get("mode", "legacy") == "demo":
		config = {"protocols": true, "rig": true, "routes": true, "unlock_all": false, "starter_deck": "standard_issue"}
		var balance := str(opts.get("balance", "current"))
		if balance not in ["original", "current"]:
			printerr("Unknown demo balance. Choose original or current.")
			quit(1)
			return
		config.route_version = 1 if balance == "original" else NetworkRoutes.VERSION
		config.policy = opts.get("policy", "safe")
		config.jack_out = str(opts.get("jack_out", "never"))
		if not JobRunner.valid_jack_out(config.jack_out):
			printerr("Unknown Jack Out policy. Choose never, after1-after3, trace1-trace100, stakes or careful.")
			quit(1)
			return
		if not JobRunner.POLICIES.has(config.policy):
			printerr("Unknown demo policy. Choose safe, cache or profit.")
			quit(1)
			return
	if opts.has("set") and String(opts["set"]) != "":
		TuningOverrides.apply(String(opts["set"]))
	var stats: Dictionary = {}
	var t0: int = Time.get_ticks_msec()
	for i in range(shard_i, jobs, shard_n):
		var cfg: Dictionary = config.duplicate()
		cfg["seed"] = base_seed + i
		var bot: Bot = JobRunner.make_bot(bot_name, (base_seed + i) * 31 + 7)
		for pair in String(opts.get("bot_opts", "")).split(",", false):
			var kv: PackedStringArray = pair.split("=")
			bot.set(kv[0], float(kv[1]) if "." in kv[1] else int(kv[1]) if kv[1].is_valid_int() else kv[1] == "true")
		SimStats.add(stats, JobRunner.run_job(cfg, bot))
	stats["elapsed_ms"] = Time.get_ticks_msec() - t0
	var out: String = String(opts.get("out", ""))
	if out == "":
		print(JSON.stringify(stats))
	else:
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(stats))
		f.close()
	quit()

func _parse(args: PackedStringArray) -> Dictionary:
	var d: Dictionary = {}
	var i: int = 0
	while i < args.size():
		if args[i].begins_with("--") and i + 1 < args.size():
			d[args[i].substr(2)] = args[i + 1]
			i += 2
		else:
			i += 1
	return d
