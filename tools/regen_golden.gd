extends SceneTree
## Rewrites tests/fixtures/golden_jobs.json. Run after an intended rules or content change:
## godot --headless --path . -s res://tools/regen_golden.gd

const SEEDS: Array[int] = [11, 12, 13, 14]
const BOTS: Array[String] = ["greedy", "heuristic", "novice"]
const DECKS: Array[String] = ["standard_issue", "monochrome", "courier"]

func _init() -> void:
	var entries: Array = []
	for deck in DECKS:
		for bot_name in BOTS:
			for s in SEEDS:
				var config: Dictionary = {"seed": s, "starter_deck": deck, "unlock_all": true}
				var rec: Dictionary = JobRunner.run_job(config, JobRunner.make_bot(bot_name, s * 31 + 5))
				entries.append({"config": config, "bot": bot_name, "digest": rec["digest"], "won": rec["won"],
					"levels_cleared": rec["levels_cleared"], "commands": rec["commands"], "creds_end": rec["creds_end"]})
	var f := FileAccess.open("res://tests/fixtures/golden_jobs.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"engine_rules": "netrun-gdd-v2", "jobs": entries}, "\t"))
	f.close()
	print("wrote %d golden jobs" % entries.size())
	quit()
