extends GdUnitTestSuite
## Demo-mode sim: bots must play by the live demo's rules and be able to Jack Out.

const BOTS := ["greedy", "heuristic", "novice"]

func _config(seed_value: int, jack_out := "never") -> Dictionary:
	return {"seed": seed_value, "protocols": true, "rig": true, "routes": true, "unlock_all": false,
		"route_version": NetworkRoutes.VERSION, "jack_out": jack_out}

func _play(bot_name: String, seed_value: int, jack_out := "never") -> Dictionary:
	return JobRunner.run_job(_config(seed_value, jack_out), JobRunner.make_bot(bot_name, seed_value * 31 + 7))

## Every command a bot sends over one demo Job.
func _commands(bot_name: String, seed_value: int) -> Array:
	var engine := JobEngine.create(_config(seed_value))
	engine.start()
	var bot := JobRunner.make_bot(bot_name, seed_value * 31 + 7)
	var out: Array = []
	while not engine.job.is_over() and out.size() < JobRunner.MAX_COMMANDS:
		var cmd: Command = JobRunner._next_command(engine, bot)
		out.append(cmd)
		engine.apply(cmd)
	return out

func test_demo_bots_choose_scrape_before_the_run() -> void:
	var scraped := 0
	for s in 12:
		for cmd: Command in _commands("heuristic", s + 1):
			assert_str(String(cmd.type)).is_not_equal(String(Commands.PAY_SCRAPE))
			if cmd.type == Commands.RUN:
				scraped += (cmd.args.get("pre_scrape", []) as Array).size()
	assert_int(scraped).is_greater(0)

func test_demo_bots_only_buy_what_the_demo_market_sells() -> void:
	for bot_name in BOTS:
		for s in 12:
			for cmd: Command in _commands(bot_name, s + 1):
				assert_str(String(cmd.type)).is_not_equal(String(Commands.BUY_PACK))

func test_the_heuristic_bot_purges_a_weak_card_and_the_sim_counts_it() -> void:
	var engine := JobEngine.create(_config(1))
	engine.start()
	engine.apply(Commands.pick_data(-1))
	var job := engine.job
	job.phase = JobState.Phase.SHOP
	job.shop = ShopState.new()
	job.creds = 5
	var cmd := (JobRunner.make_bot("heuristic", 1) as HeuristicBot).shop_turn(engine)
	assert_str(String(cmd.type)).is_equal(String(Commands.PURGE))
	var card: CardInstance = job.deck.filter(func(c: CardInstance) -> bool: return c.uid == cmd.args.card)[0]
	assert_int(card.rank).is_less_equal(3)
	var rec := {"buys": 0, "purges": 0}
	JobRunner._observe(rec, {}, {}, cmd, engine.apply(cmd), job)
	assert_dict(rec).is_equal({"buys": 1, "purges": 1})

func test_jack_out_stops_after_the_chosen_server_and_secures_the_payout() -> void:
	var exits := 0
	for bot_name in BOTS:
		for s in 6:
			var rec := _play(bot_name, s + 1, "after2")
			assert_int(rec.rejected).is_equal(0)
			if rec.levels_cleared < 2:
				assert_int(rec.jack_out_level).is_equal(0)
				continue
			exits += 1
			assert_int(rec.jack_out_level).is_equal(2)
			assert_int(rec.levels.size()).is_equal(2)
			assert_bool(rec.won).is_false()
			assert_str(rec.fail_cause).is_empty()
			assert_int(rec.haul).is_greater(0)
	assert_int(exits).is_greater(0)

func test_payout_is_lost_on_failure_and_kept_on_a_win() -> void:
	var wins := 0
	var losses := 0
	for bot_name in BOTS:
		for s in 12:
			var rec := _play(bot_name, s + 1)
			assert_int(rec.jack_out_level).is_equal(0)
			if rec.won:
				wins += 1
				assert_int(rec.haul).is_greater(0)
				assert_str(rec.fail_cause).is_empty()
			else:
				losses += 1
				assert_int(rec.haul).is_equal(0)
				assert_array(["trace", "runs"]).contains([rec.fail_cause])
	assert_int(wins).is_greater(0)
	assert_int(losses).is_greater(0)

func test_stakes_policy_leaves_only_when_going_deeper_looks_worse() -> void:
	var stayed := 0
	var left := 0
	for s in 40:
		var rec := _play("novice", s + 1, "stakes")
		assert_int(rec.rejected).is_equal(0)
		if rec.jack_out_level > 0:
			left += 1
			assert_int(rec.haul).is_equal(rec.hubs.back().payout)
		elif rec.levels_cleared >= 3:
			stayed += 1
	assert_int(left).is_greater(0)
	assert_int(stayed).is_greater(0)

func test_trace_policy_jacks_out_once_trace_is_high() -> void:
	var rec := _play("heuristic", 1, "trace1")
	assert_int(rec.jack_out_level).is_equal(1)

func test_policy_names_are_validated() -> void:
	for ok in ["never", "after1", "after3", "trace50"]:
		assert_bool(JobRunner.valid_jack_out(ok)).is_true()
	for bad in ["", "after0", "after4", "after", "trace0", "trace101", "sometimes"]:
		assert_bool(JobRunner.valid_jack_out(bad)).is_false()

func test_report_shows_extraction_outcomes_for_demo_jobs_only() -> void:
	var stats: Dictionary = {}
	for s in 6:
		SimStats.add(stats, _play("heuristic", s + 1, "after1"))
	var md: String = SimReport.render("heuristic", stats, {})
	assert_str(md).contains("**Extraction**")
	assert_str(md).contains("after L1")
	assert_str(SimReport.summary(stats)).contains("secured")
	var legacy: Dictionary = {}
	SimStats.add(legacy, JobRunner.run_job({"seed": 1}, JobRunner.make_bot("heuristic", 38)))
	assert_str(SimReport.render("heuristic", legacy, {})).not_contains("**Extraction**")
