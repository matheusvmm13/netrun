extends GdUnitTestSuite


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
	flow.start_job(1780000004)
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
	game._board.set_selection([0, 1, 2, 4, 6])
	await game.resolve_run()
	Juice.reduced_motion = original
	assert_bool(game._playing_score).is_false()
	assert_bool(flow._hub_history.is_visible_in_tree()).is_true()
	flow._hub_history.pressed.emit()
	assert_bool(flow._relay.visible).is_true()
	flow._relay._back.pressed.emit()
	assert_bool(flow._hub.visible).is_true()
	assert_bool(game.visible).is_false()
	flow.start_job(12)
	assert_array(flow._history).is_empty()
	assert_bool(game.history_button.disabled).is_true()
