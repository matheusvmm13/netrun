extends GdUnitTestSuite
## Demo bots may only use what a player can see, and heed the lethal-Trace warning.

const BOTS := ["greedy", "heuristic", "novice"]

func _engine(seed_value: int) -> JobEngine:
	var engine := JobEngine.create({"seed": seed_value, "protocols": true, "rig": true, "routes": true,
		"unlock_all": false, "route_version": NetworkRoutes.VERSION})
	engine.start()
	return engine

## A fresh Job moved to the second Server, whose Main Server is guarded.
func _guarded(seed_value: int) -> JobEngine:
	var engine := _engine(seed_value)
	engine._start_level(2, [] as Array[GameEvent])
	return engine

## The lowest Trace a Run of these cards into this target can gain, over every affordable Scrape.
func _least_trace(job: JobState, target: TargetNode, cards: Array) -> int:
	var budget := ScrapeRules.budget(job, target, cards)
	var best := RigRules.LIMIT * 2
	for removed: Array in ScrapeRules.all_subsets(target.ice):
		if ScrapeRules.total_cost(job, budget, removed) > budget.hand_score:
			continue
		var rest := TargetNode.new()
		rest.uid = target.uid
		rest.is_main = target.is_main
		rest.ice.assign(target.ice.filter(func(i: IceInstance) -> bool: return not removed.has(i)))
		best = mini(best, RunResolver.compute(job, job.level, rest, cards).trace_gain)
	return best

func _sent_trace(job: JobState, cmd: Command) -> int:
	var target := job.level.target(int(cmd.args["target"]))
	var removed: Array = cmd.args.get("pre_scrape", [])
	var rest := TargetNode.new()
	rest.uid = target.uid
	rest.is_main = target.is_main
	rest.ice.assign(target.ice.filter(func(i: IceInstance) -> bool: return not removed.has(i.uid)))
	var cards: Array = cmd.args["cards"].map(func(uid: int) -> CardInstance: return job.level.find_play_card(uid))
	return RunResolver.compute(job, job.level, rest, cards).trace_gain

func _any_surviving_run(job: JobState) -> bool:
	var targets: Array = [job.level.main] + job.level.live_databases()
	for play in PlayFinder.subsets(PlayFinder.pool(job.level), true):
		for target: TargetNode in targets:
			if job.trace + _least_trace(job, target, play.cards) < RigRules.LIMIT:
				return true
	return false

func test_unread_ice_has_no_known_effects_until_a_run_reaches_it() -> void:
	var job := _guarded(3).job
	var bot := JobRunner.make_bot("heuristic", 1)
	var seen: TargetNode = bot.as_read(job, job.level.main)
	assert_int(seen.ice.size()).is_equal(job.level.main.ice.size())
	assert_int(seen.ice[0].scrape_cost).is_equal(job.level.main.ice[0].scrape_cost)
	assert_array(seen.ice[0].subs).is_empty()
	assert_array(job.level.main.ice[0].subs).is_not_empty()
	bot.mark_read(job, job.level.main)
	assert_array(bot.as_read(job, job.level.main).ice[0].subs).is_not_empty()

func test_the_heuristic_picks_its_script_without_reading_hidden_effects() -> void:
	for s in 8:
		var plain := _guarded(s + 1)
		var harsh := _guarded(s + 1)
		harsh.job.level.main.ice[0].subs = [{"id": &"PURGE"}, {"id": &"SCRAMBLE"}, {"id": &"FEEDBACK"}]
		var a: Command = JobRunner.make_bot("heuristic", 9).level_turn(plain)
		var b: Command = JobRunner.make_bot("heuristic", 9).level_turn(harsh)
		assert_str(JSON.stringify(b.to_dict())).is_equal(JSON.stringify(a.to_dict()))

## Replays whole Jobs at a high starting Trace: a lethal Run is only sent when no Run survives.
func test_bots_never_take_a_lethal_run_when_a_safer_one_exists() -> void:
	var lethal_checks := 0
	for bot_name in BOTS:
		for s in 30:
			var engine := _engine(s + 1)
			var bot := JobRunner.make_bot(bot_name, s * 31 + 7)
			engine.job.trace = 70
			var commands := 0
			while not engine.job.is_over() and commands < JobRunner.MAX_COMMANDS:
				var cmd: Command = JobRunner._next_command(engine, bot)
				commands += 1
				var job := engine.job
				if cmd.type == Commands.RUN and job.trace + _sent_trace(job, cmd) >= RigRules.LIMIT:
					lethal_checks += 1
					assert_bool(_any_surviving_run(job)).is_false()
				if cmd.type == Commands.DISCARD:
					assert_int(job.trace + 1).is_less(RigRules.LIMIT)
				engine.apply(cmd)
	assert_int(lethal_checks).is_greater(0)

func test_the_heuristic_scrapes_a_database_when_that_is_what_breaches_it() -> void:
	var engine := _guarded(1)
	var job := engine.job
	var bot := JobRunner.make_bot("heuristic", 1)
	var db: TargetNode = job.level.live_databases()[0]
	var guard: IceInstance = job.level.main.ice[0]
	guard.subs = [{"id": &"FEEDBACK"}, {"id": &"FEEDBACK"}, {"id": &"FEEDBACK"}]
	guard.scrape_cost = 5
	db.ice.assign([guard])
	var cards: Array = PlayFinder.best_plays(job, db, PlayFinder.subsets(job.level.hand, true))[0].cards
	var open := RunResolver.compute(job, job.level, Bot.without(db, [guard]), cards)
	# Only the unguarded score, less the Scrape cost, reaches this Defense.
	db.defense = open.hand_score - 5
	assert_array(bot.choose_scrape(engine, db, PlayFinder.uids(cards))).contains_exactly([guard.uid])
	db.defense = 0
	assert_array(bot.choose_scrape(engine, db, PlayFinder.uids(cards))).is_empty()

func test_jack_out_row_carries_exit_layers_and_noise_ranges() -> void:
	var stats: Dictionary = {}
	for s in 6:
		var cfg: Dictionary = _engine(s + 1).config.duplicate()
		cfg["jack_out"] = "after2"
		SimStats.add(stats, JobRunner.run_job(cfg, JobRunner.make_bot("heuristic", s + 1)))
	var row: String = SimReport.jack_out_row(stats)
	assert_int(row.split("|").size()).is_equal(SimReport.JACK_OUT_COLUMNS.size())
	assert_str(row).contains("±")
	var md: String = SimReport.render("heuristic", stats, {})
	assert_str(md).contains("±")
