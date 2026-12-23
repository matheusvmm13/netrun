extends GdUnitTestSuite


func _job() -> JobState:
	var engine := JobEngine.create({"seed": 17, "protocols": true, "unlock_all": false})
	engine.start()
	return engine.job


func _play(job: JobState, labels: Array) -> RunComputation:
	var cards: Array = []
	for label in labels:
		cards.append(CardInstance.parse(label, cards.size() + 1))
	return RunResolver.compute(job, job.level, job.level.main, cards)


func test_short_scripts_have_exact_lengths() -> void:
	var job := _job()
	var chain := _play(job, ["6D", "4S", "5H"])
	assert_int(chain.combo).is_equal(Protocols.CHAIN)
	assert_int(chain.hand_score).is_equal(56)
	assert_int(chain.breaks_available).is_equal(1)
	assert_int(_play(job, ["3S", "6S", "9S", "JS"]).combo).is_equal(Protocols.STREAM)
	assert_int(_play(job, ["3S", "4S", "5S", "6S", "7S"]).combo).is_equal(Combos.STRAIGHT_FLUSH)
	assert_int(_play(job, ["3S", "4S", "6S"]).combo).is_equal(Combos.HIGH_CARD)


func test_protocol_triggers_distinguish_scoring_and_selected_cards() -> void:
	var job := _job()
	assert_int(_play(job, ["7S"]).points).is_equal(15)
	assert_int(_play(job, ["7H", "5H"]).breaks_available).is_equal(1)
	assert_float(_play(job, ["3D", "4D", "5S"]).mult).is_equal(3.0)
	assert_int(_play(job, ["3C", "4C", "5S"]).cache_gain).is_equal(1)
	assert_int(_play(job, ["3C", "7C", "7D"]).cache_gain).is_equal(0)
	assert_int(_play(job, ["3C", "7H", "7D", "2S"]).breaks_available).is_equal(1)


func test_breaker_cards_and_chain_stack_but_cannot_stop_network_pulse() -> void:
	var job := _job()
	var level := job.level
	level.index = 3
	level.runs_left = 2
	var ice := IceInstance.new()
	ice.subs = [{"id": &"LOCKOUT"}, {"id": &"THROTTLE"}, {"id": &"DRAIN"}]
	level.main.ice.append(ice)
	var cards := [CardCatalogue.make_card(&"shielded_chip", 1), CardInstance.parse("9D", 2), CardCatalogue.make_card(&"breaker", 3)]
	var comp := RunResolver.compute(job, level, level.main, cards)
	assert_int(comp.breaks_available).is_equal(3)
	assert_int(comp.lockout).is_equal(0)
	assert_int(comp.drain).is_equal(1)
	for row in comp.fired:
		assert_bool(row.broken).is_true()
	assert_int(level.main.ice.size()).is_equal(1)
	level.runs_left = 3
	assert_int(RunResolver.compute(job, level, level.main, cards).drain).is_equal(0)


func test_protocol_job_replays_from_config() -> void:
	var config := {"seed": 1780000004, "protocols": true, "unlock_all": false}
	var engine := JobEngine.create(config)
	engine.start()
	var level := engine.job.level
	var chosen := []
	for i in [0, 1, 2, 4, 6]:
		chosen.append(level.hand[i].uid)
	var preview := PreviewBuilder.build(engine.job, 0, chosen)
	engine.apply(Commands.run(0, chosen))
	assert_int(level.score).is_equal(preview.options[0].settlement.main_gain)
	assert_int(JobEngine.replay(config, engine.job.action_log).digest()).is_equal(engine.digest())


func test_demo_simulation_records_short_scripts_and_unbreakable_pulses() -> void:
	var stats := {}
	var config := {"seed": 38, "protocols": true, "unlock_all": false}
	SimStats.add(stats, JobRunner.run_job(config, GreedyBot.new()))
	assert_int(int(stats.rejected_commands)).is_zero()
	assert_int(int(stats.get("wins", 0))).is_equal(1)
	for index in range(1, 4):
		assert_int(int(stats.pulses.get(Protocols.ALERTS[index], 0))).is_equal(1)
	assert_int(int(stats.scripts.get("Chain", 0)) + int(stats.scripts.get("Stream", 0))).is_greater(0)
