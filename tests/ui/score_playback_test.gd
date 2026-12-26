extends GdUnitTestSuite


func before() -> void:
	GameSettings.timing_games = false


func after() -> void:
	GameSettings.timing_games = true


func test_capture_uses_actual_scoring_cards_and_triggered_daemons() -> void:
	var engine := JobEngine.create({"protocols": true, "seed": 12})
	engine.start()
	var job := engine.job
	var level := job.level
	job.daemons.assign([&"duo", &"crowbar", &"overclock", &"black_hat"])
	var cards := [CardInstance.parse("7S", 1), CardInstance.parse("7D", 2), CardInstance.parse("4C", 3)]
	var preview := RunResolver.compute(job, level, level.main, cards)
	var scored := RunResolver.compute(job, level, level.main, cards, true)
	assert_array(preview.steps).is_empty()
	assert_int(scored.hand_score).is_equal(preview.hand_score)
	assert_int(scored.hand_score).is_equal(324)
	assert_array(scored.steps.map(func(s): return s.card_uid)).is_equal([-1, 1, 2, -1, -1, -1, -1])
	assert_array(scored.steps.slice(4).map(func(s): return s.daemon)).is_equal([&"duo", &"overclock", &"black_hat"])
	assert_int(scored.steps.back().points).is_equal(scored.points)
	assert_float(scored.steps.back().mult).is_equal(scored.mult)


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	TestFixtures.start_past_jack_in(flow, 15)
	return flow


func test_skip_and_browse_do_not_spend_another_run() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	game._board.set_selection([0])
	game.begin_live_run()
	assert_bool(game._playing_score).is_true()
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	game._input(key)
	game._input(key)
	assert_bool(game._fast_forward).is_true()
	for frame in 300:
		if not game.action_busy():
			break
		await get_tree().process_frame
	assert_int(level.runs_left).is_equal(level.runs_total - 1)
	assert_int(flow._history.size()).is_equal(1)
	assert_str("\n".join(flow._history[0])).contains("Main +%d" % level.score)
	game._board.set_selection([0])
	await game.resolve_run()
	game._board.set_selection([1])
	var before := game._selected_uids()
	var digest := flow.engine.digest()
	game.history_button.pressed.emit()
	var column := flow._relay.column
	assert_bool(flow._relay.visible).is_true()
	assert_str(column.get_child(1).text).contains("RUN 02")
	column.get_child(0).get_child(1).pressed.emit()
	assert_str(column.get_child(1).text).contains("RUN 01")
	flow._relay._back.pressed.emit()
	assert_array(game._selected_uids()).is_equal(before)
	assert_int(flow.engine.digest()).is_equal(digest)
	assert_int(JobEngine.replay(flow.engine.config, flow.engine.job.action_log).digest()).is_equal(digest)


func test_reduced_motion_preserves_result_history_until_next_job() -> void:
	var flow := await _flow()
	var game := flow._game
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	var job := flow.engine.job
	for _attempt in 6:
		var plays := PlayFinder.best_plays(job, job.level.main, PlayFinder.subsets(job.level.hand, true))
		game._board.set_selection([])
		var indexes: Array[int] = []
		for card in plays[0].cards:
			indexes.append(job.level.hand.find(card))
		game._board.set_selection(indexes)
		await game.resolve_run()
		while flow._reward.visible:
			flow._on_picked(-1)
		if flow._hub.visible:
			break
	Juice.reduced_motion = original
	assert_bool(game._playing_score).is_false()
	assert_bool(flow._hub_history.is_visible_in_tree()).is_true()
	flow._hub_history.pressed.emit()
	assert_bool(flow._relay.visible).is_true()
	flow._relay._back.pressed.emit()
	assert_bool(flow._hub.visible).is_true()
	assert_bool(game.visible).is_false()
	TestFixtures.start_past_jack_in(flow, 12)
	assert_array(flow._history).is_empty()
	assert_bool(game.history_button.disabled).is_true()


func _pulse_engine(server: int, ice_id: StringName) -> JobEngine:
	var engine := JobEngine.create({"protocols": true, "rig": true, "seed": 1780000004})
	engine.start()
	var level := engine.job.level
	level.index = server
	level.runs_left = level.runs_total - 2
	var ice := IceInstance.new()
	ice.ice_id = ice_id
	ice.subs = IceCatalogue.def(ice_id).subs.duplicate(true)
	ice.scrape_cost = 150
	level.main.ice.append(ice)
	return engine


func test_audit_and_siphon_split_losses_in_resolution_order() -> void:
	for credits in [12, 4, 2, 0]:
		var engine := _pulse_engine(4, &"leech")
		var job := engine.job
		job.creds = credits
		var events := engine.apply(Commands.run(0, [job.level.hand[0].uid]))
		var log_text := "\n".join(ScorePlayback.summarize(events))
		assert_str(log_text).contains("ICE   /   Lost %d Cred" % mini(credits, 3))
		assert_str(log_text).contains("Security / Lost %d Cred" % clampi(credits - 3, 0, 3))
		assert_int(job.creds).is_equal(maxi(0, credits - 6))


func test_interrupted_ice_does_not_consume_the_pulse_budget() -> void:
	var engine := _pulse_engine(4, &"leech")
	var job := engine.job
	job.creds = 3
	var cards := [job.level.hand[0].uid, job.level.hand[1].uid, job.level.hand[2].uid,
		job.level.hand[4].uid, job.level.hand[6].uid]
	var log_text := "\n".join(ScorePlayback.summarize(engine.apply(Commands.run(0, cards))))
	assert_str(log_text).contains("Interrupted   /   Lose 3 Creds")
	assert_str(log_text).not_contains("ICE   /   Lost")
	assert_str(log_text).contains("Security / Lost 3 Creds")


func test_sweep_and_splice_report_only_their_own_penalty() -> void:
	var engine := _pulse_engine(2, &"tarpit")
	var level := engine.job.level
	level.discards_left = 1
	var events := engine.apply(Commands.run(0, [level.hand[0].uid]))
	var log_text := "\n".join(ScorePlayback.summarize(events))
	assert_str(log_text).contains("ICE   /   Lost 1 discard")
	assert_str(log_text).contains("Security / Lost 0 discard")
	assert_int(level.discards_left).is_equal(0)
	engine = _pulse_engine(3, &"scrambler")
	level = engine.job.level
	events = engine.apply(Commands.run(0, [level.hand[0].uid]))
	log_text = "\n".join(ScorePlayback.summarize(events))
	assert_str(log_text).contains("ICE   /   Draw 1 fewer")
	assert_str(log_text).contains("Security / Draw 1 fewer")


func test_history_explains_database_shortfall_and_overflow_after_scrape() -> void:
	# This test is about progression, not balance, so it runs on the unraised level table.
	var targets := LevelTable.DEMO_TARGETS
	LevelTable.DEMO_TARGETS = [300, 520, 950, 1050]
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	var db := level.databases[0]
	game._archive.request_select()
	game._board.set_selection([0])
	await game.resolve_run()
	var log_text := "\n".join(flow._history.back())
	assert_str(log_text).contains("Database")
	assert_str(log_text).not_contains(db.node_name)
	assert_str(log_text).contains("Defended    /    Defense 60    /    48 Power short")
	assert_int(level.score).is_equal(0)
	assert_bool(game._chain.has(game.history_button)).is_true()
	TestFixtures.start_past_jack_in(flow, 1780000004)
	level = flow.engine.job.level
	db = level.databases[0]
	var ice := IceInstance.new()
	ice.ice_id = &"tripwire"
	ice.scrape_cost = 25
	ice.uid = 99
	db.ice.append(ice)
	var plays := PlayFinder.best_plays(flow.engine.job, db, PlayFinder.subsets(level.hand, true))
	var cards: Array = []
	for card in plays[0].cards:
		cards.append(card.uid)
	var events := flow.engine.apply(Commands.run(db.uid, cards))
	assert_bool(GameEvents.has(events, &"PaymentOffered")).is_true()
	events.append_array(flow.engine.apply(Commands.pay_scrape([ice.uid])))
	log_text = "\n".join(ScorePlayback.summarize(events))
	assert_str(log_text).contains("Database")
	assert_str(log_text).not_contains(db.node_name)
	assert_str(log_text).contains("Scrape 25")
	assert_str(log_text).contains("Breached    /    Defense 60    /    Overflow to Main +%d" % level.score)
	assert_int(level.score).is_greater(0)
	LevelTable.DEMO_TARGETS = targets


func test_ice_checkpoint_reports_actual_mult_change_and_security_has_one_heading() -> void:
	var job := JobState.new()
	job.protocols = true
	var level := LevelState.new()
	var target := TargetNode.new()
	var ice := IceInstance.new()
	ice.subs = [{"id": &"THROTTLE"}, {"id": &"THROTTLE"}]
	target.ice.append(ice)
	var cards := [CardInstance.parse("3H", 1)]
	var ping := RunResolver.compute(job, level, target, cards, true)
	assert_str(ping.steps.back().source).is_equal("ICE · Mult at minimum")
	cards.append_array([CardInstance.parse("3C", 2), CardInstance.parse("3S", 3), CardInstance.parse("3S", 4)])
	var swarm := RunResolver.compute(job, level, target, cards, true)
	assert_str(swarm.steps.back().source).is_equal("ICE · -2 Mult")
	assert_str(ScorePlayback.security_banner("Security / Lost 2 Creds")).is_equal("SECURITY TRIGGERED\nLost 2 Creds")
