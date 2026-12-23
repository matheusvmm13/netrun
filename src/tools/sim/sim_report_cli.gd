extends SceneTree
## Merges shard JSON files and prints the balance report.
## godot --headless --path . -s res://src/tools/sim/sim_report_cli.gd -- --in a.json,b.json --bot heuristic

func _init() -> void:
	var opts: Dictionary = _parse(OS.get_cmdline_user_args())
	var stats: Dictionary = {}
	for path in String(opts["in"]).split(","):
		var f := FileAccess.open(path, FileAccess.READ)
		SimStats.merge(stats, JSON.parse_string(f.get_as_text()))
	if String(opts.get("summary", "")) == "row":
		if float(stats.get("rejected_commands", 0.0)) > 0.0 or not stats.has("extraction"):
			printerr("A Jack Out row needs demo Jobs with no rejected commands.")
			quit(1)
			return
		print("ROW ", SimReport.jack_out_row(stats))
	elif String(opts.get("summary", "")) == "1":
		print("SUMMARY ", SimReport.summary(stats))
	else:
		print(SimReport.render(String(opts.get("bot", "?")), stats))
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
