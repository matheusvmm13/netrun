extends GdUnitTestSuite
## The balance sim must run every bot to completion on real engine rules, without rejected commands.

func _play(bot_name: String, seed_value: int, config: Dictionary = {}) -> Dictionary:
	var cfg: Dictionary = {"seed": seed_value}
	cfg.merge(config)
	return JobRunner.run_job(cfg, JobRunner.make_bot(bot_name, seed_value * 31 + 5))

func test_every_bot_finishes_jobs_with_no_rejected_commands() -> void:
	for bot_name in ["greedy", "heuristic", "novice"]:
		for s in 6:
			var rec: Dictionary = _play(bot_name, s + 1)
			assert_int(rec["rejected"]).is_equal(0)
			assert_int(rec["commands"]).is_less(JobRunner.MAX_COMMANDS)
			assert_int(rec["levels"].size()).is_between(1, 4)

func test_bots_are_deterministic() -> void:
	for bot_name in ["greedy", "heuristic", "novice"]:
		var a: Dictionary = _play(bot_name, 5)
		var b: Dictionary = _play(bot_name, 5)
		assert_str(JSON.stringify(a)).is_equal(JSON.stringify(b))

func test_all_starter_decks_can_be_played() -> void:
	for deck in StarterDecks.DECKS:
		var rec: Dictionary = _play("heuristic", 3, {"starter_deck": String(deck)})
		assert_int(rec["rejected"]).is_equal(0)

func test_stats_aggregate_and_merge_shards() -> void:
	var whole: Dictionary = {}
	var left: Dictionary = {}
	var right: Dictionary = {}
	for s in 8:
		var rec: Dictionary = _play("greedy", s + 1)
		SimStats.add(whole, rec)
		SimStats.add(left if s % 2 == 0 else right, rec)
	var merged: Dictionary = {}
	SimStats.merge(merged, left)
	SimStats.merge(merged, right)
	assert_float(merged["jobs"]).is_equal(8.0)
	assert_float(merged["jobs"]).is_equal(whole["jobs"])
	assert_float(merged.get("wins", 0.0)).is_equal(whole.get("wins", 0.0))
	assert_str(JSON.stringify(merged["cleared"])).is_equal(JSON.stringify(whole["cleared"]))

func test_report_renders_markdown() -> void:
	var stats: Dictionary = {}
	for s in 4:
		SimStats.add(stats, _play("heuristic", s + 1))
	var md: String = SimReport.render("heuristic", stats, {})
	assert_str(md).contains("Job win rate")
	assert_str(md).contains("L1")

func test_tuning_overrides_apply_and_revert() -> void:
	var before: int = int(LevelTable.LEVELS[0]["target"])
	var restore: Array = TuningOverrides.apply("LevelTable.LEVELS.0.target=999")
	assert_int(int(LevelTable.LEVELS[0]["target"])).is_equal(999)
	TuningOverrides.revert(restore)
	assert_int(int(LevelTable.LEVELS[0]["target"])).is_equal(before)


func test_demo_route_policies_and_original_replay_rates() -> void:
	var cfg := {"rig": true, "protocols": true, "routes": true, "unlock_all": false}
	var original := JobEngine.create(cfg).job
	assert_int(NetworkRoutes.credit_bonus(original)).is_equal(3)
	assert_int(NetworkRoutes.cooling(original)).is_equal(15)
	assert_int(NetworkRoutes.trace_delta(original, "cache")).is_equal(5)
	assert_int(RigRules.base_trace(original, 4)).is_equal(7)
	cfg.route_version = 3
	var mapped := JobEngine.create(cfg).job
	for i in 4:
		assert_int(RigRules.base_trace(mapped, i + 1)).is_equal([4, 5, 7, 9][i])
	mapped.hardware.append("filter")
	assert_int(RigRules.base_trace(mapped, 4)).is_equal(8)
	for policy in JobRunner.POLICIES:
		cfg.policy = policy
		var rec := _play("greedy", 15, cfg)
		assert_int(rec.rejected).is_equal(0)
		assert_bool(rec.routes.is_empty()).is_false()
		assert_array(rec.routes).is_equal(JobRunner.POLICIES[policy].slice(0, rec.routes.size()))
	cfg.route_version = NetworkRoutes.VERSION
	var deep := _play("greedy", 15, cfg)
	assert_int(deep.rejected).is_equal(0)
	assert_bool(deep.routes.is_empty()).is_false()


func test_route_digest_distinguishes_balance_without_changing_original_replays() -> void:
	var cfg := {"seed": 7, "rig": true, "protocols": true, "routes": true}
	var original := JobEngine.create(cfg)
	original.start()
	cfg.route_version = 1
	var explicit := JobEngine.create(cfg)
	explicit.start()
	assert_int(explicit.digest()).is_equal(original.digest())
	cfg.route_version = NetworkRoutes.VERSION
	var current := JobEngine.create(cfg)
	current.start()
	assert_int(current.digest()).is_not_equal(original.digest())
