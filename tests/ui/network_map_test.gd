extends GdUnitTestSuite

var _previous_motion: bool


func before_test() -> void:
	_previous_motion = Juice.reduced_motion
	Juice.reduced_motion = true


func after_test() -> void:
	Juice.reduced_motion = _previous_motion


func _clear_first_server(seed_value: int) -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	TestFixtures.start_past_jack_in(flow, seed_value)
	var job := flow.engine.job
	for _attempt in 6:
		var plays := PlayFinder.best_plays(job, job.level.main, PlayFinder.subsets(job.level.hand, true))
		flow._game._board.set_selection([])
		var indexes: Array[int] = []
		for card in plays[0].cards:
			indexes.append(job.level.hand.find(card))
		flow._game._board.set_selection(indexes)
		await flow._game.resolve_run()
		while flow._reward.visible:
			flow._on_picked(-1)
		if flow._hub.visible:
			break
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.ROUTE)
	assert_str(flow._hub.get_node("%NewJob").text).is_equal("GO DEEPER")
	return flow


func test_go_deeper_skips_the_market_after_the_first_layer() -> void:
	var flow := await _clear_first_server(15)
	var haul := flow._haul
	assert_bool(flow._map.visible).is_false()
	assert_bool(GameEvents.is_rejected(flow.engine.apply(Commands.choose_route("market")))).is_true()
	flow._hub.new_job_pressed.emit()
	await get_tree().process_frame
	assert_int(flow.engine.job.level_number).is_equal(2)
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.LEVEL)
	if flow._relay.visible:
		flow._relay.closed.emit()
		await get_tree().process_frame
	assert_bool(flow._game.visible).is_true()
	assert_bool(flow._relay.visible).is_false()
	assert_array(flow.engine.job.route_history).contains_exactly(["deeper"])
	assert_int(flow._haul).is_equal(haul)
	assert_int(JobEngine.replay(flow.engine.config, flow.engine.job.action_log).digest()).is_equal(flow.engine.digest())


func test_jack_out_still_secures_the_payout() -> void:
	var flow := await _clear_first_server(15)
	var reward := flow._haul
	flow._extract.pressed.emit()
	assert_int(flow._best).is_equal(reward)
	assert_object(flow.engine).is_null()
