extends GdUnitTestSuite
## Golden seeded jobs: bots replayed on fixed seeds must reproduce the recorded final state exactly.
## An intended rules or content change regenerates them with tools/regen_golden.gd.

const GOLDEN_PATH: String = "res://tests/fixtures/golden_jobs.json"

func _golden() -> Array:
	var f := FileAccess.open(GOLDEN_PATH, FileAccess.READ)
	assert_object(f).is_not_null()
	return JSON.parse_string(f.get_as_text())["jobs"]

func test_golden_jobs_reproduce_their_final_state() -> void:
	var jobs: Array = _golden()
	assert_int(jobs.size()).is_equal(36)
	for entry: Dictionary in jobs:
		var config: Dictionary = entry["config"]
		var seed_value: int = int(config["seed"])
		var rec: Dictionary = JobRunner.run_job(config, JobRunner.make_bot(entry["bot"], seed_value * 31 + 5))
		var label: String = "%s/%s/%d" % [config["starter_deck"], entry["bot"], seed_value]
		assert_str("%s %d" % [label, rec["digest"]]).is_equal("%s %d" % [label, int(entry["digest"])])
		assert_bool(rec["won"]).is_equal(entry["won"])
		assert_int(rec["levels_cleared"]).is_equal(int(entry["levels_cleared"]))
		assert_int(rec["commands"]).is_equal(int(entry["commands"]))
		assert_int(rec["creds_end"]).is_equal(int(entry["creds_end"]))

func test_golden_set_contains_wins_and_losses() -> void:
	var wins: int = 0
	for entry: Dictionary in _golden():
		if entry["won"]:
			wins += 1
	assert_int(wins).is_between(1, 30)
