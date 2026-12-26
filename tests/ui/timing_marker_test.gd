extends GdUnitTestSuite
## The marker on the target. Pressing Run stops it, and its zone goes with the Run.


func after_test() -> void:
	GameSettings.timing_games = true


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await await_idle_frame()
	flow.profile.path = ""
	TestFixtures.start_past_jack_in(flow, 15)
	await await_idle_frame()
	flow.engine.job.level.target_score = 99999
	flow._game._board.set_selection([0] as Array[int])
	return flow


func _done(flow: RunFlow) -> void:
	for frame in 1200:
		if not flow._game.action_busy():
			return
		await get_tree().process_frame
	fail("The Run did not finish")


func _put_on(marker: TimingMarker, kind: StringName) -> void:
	for zone in marker.board.zones:
		if zone.kind == kind:
			marker.passes = (zone.from + zone.to) / 2.0


func _sent(flow: RunFlow) -> String:
	return str(flow.engine.job.action_log[-1].args.get("timing", ""))


func test_pressing_run_sends_the_zone_under_the_marker() -> void:
	var flow := await _flow()
	var marker := flow._game._marker
	assert_bool(marker.visible).is_true()
	for kind: StringName in [TimingRules.GOLD, TimingRules.GREEN, TimingRules.RED]:
		flow._game._board.set_selection([0] as Array[int])
		_put_on(marker, kind)
		flow._game._pad.run_button.pressed.emit()
		assert_bool(marker.locked).is_true()
		await _done(flow)
		assert_str(_sent(flow)).is_equal(str(kind))
		assert_bool(marker.locked).is_false()
	assert_int(JobEngine.replay(flow.engine.config, flow.engine.job.action_log).job.trace).is_equal(flow.engine.job.trace)


func test_run_counts_when_it_is_pressed_and_not_when_it_is_let_go() -> void:
	var flow := await _flow()
	assert_int(flow._game._pad.run_button.action_mode).is_equal(BaseButton.ACTION_MODE_BUTTON_PRESS)


func test_each_target_has_its_own_game_and_keeps_its_zones_until_a_run() -> void:
	var flow := await _flow()
	var game := flow._game
	assert_str(str(game._marker.board.game)).is_equal("ring")
	var zones := game._marker.board.zones
	var open: TargetNode = flow.engine.job.level.databases.filter(func(d: TargetNode) -> bool: return d.category == TargetNode.VISIBLE)[0]
	game._select_target(open.uid)
	assert_str(str(game._marker.board.game)).is_equal("packets")
	assert_vector(game._marker.global_position).is_equal(game._marker_anchor(open.uid).round())
	game._select_target(TargetNode.MAIN_ID)
	assert_array(game._marker.board.zones).is_equal(zones)
	game._board.set_selection([1] as Array[int])
	assert_array(game._marker.board.zones).is_equal(zones)
	game.begin_live_run()
	await _done(flow)
	assert_array(game._marker.board.zones).is_not_equal(zones)


func test_a_trace_warning_does_not_give_a_second_try() -> void:
	var flow := await _flow()
	var game := flow._game
	flow.engine.job.trace = RigRules.LIMIT - 1
	game.preview_scrape()
	_put_on(game._marker, TimingRules.RED)
	game.resolve_run()
	assert_bool(game._marker.locked).is_true()
	game.preview_scrape()
	_put_on(game._marker, TimingRules.GOLD)
	assert_str(str(game._timing)).is_equal("red")
	assert_bool(game._marker.locked).is_true()


func test_the_ice_pop_up_opens_after_the_timing_is_set() -> void:
	var flow := await _flow()
	var game := flow._game
	flow.engine.job.level.main.ice.assign([TestFixtures.ice(&"tripwire", 700, 450)])
	game.preview_scrape()
	_put_on(game._marker, TimingRules.GOLD)
	game.begin_live_run()
	assert_bool(game._encounter.visible).is_true()
	assert_str(str(game._timing)).is_equal("gold")
	game.confirm_scrape([] as Array[int])
	await _done(flow)
	assert_str(_sent(flow)).is_equal("gold")


func test_the_setting_and_reduced_motion_remove_the_marker() -> void:
	var flow := await _flow()
	GameSettings.timing_games = false
	flow._game.preview_scrape()
	assert_bool(flow._game._marker.visible).is_false()
	flow._game.begin_live_run()
	await _done(flow)
	assert_str(_sent(flow)).is_empty()
	GameSettings.timing_games = true
	var motion := Juice.reduced_motion
	Juice.reduced_motion = true
	flow._game.preview_scrape()
	assert_bool(flow._game._marker.visible).is_false()
	Juice.reduced_motion = motion
