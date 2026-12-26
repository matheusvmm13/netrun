extends GdUnitTestSuite
## The timing game between pressing RUN and the scoring sequence.


func after_test() -> void:
	GameSettings.timing_games = true


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await await_idle_frame()
	TestFixtures.start_past_jack_in(flow, 15)
	await await_idle_frame()
	flow.engine.job.level.target_score = 99999
	return flow


func _until(check: Callable) -> bool:
	for frame in 1200:
		if check.call():
			return true
		await get_tree().process_frame
	return false


func _begin(flow: RunFlow) -> TimingGame:
	flow._game._board.set_selection([0])
	flow._game.begin_live_run()
	return flow._game._timing


func _timing_sent(flow: RunFlow) -> Variant:
	return flow.engine.job.action_log[-1].args.get("timing")


## Moves the marker to the middle of a zone.
func _aim(timing: TimingGame, gold: bool) -> void:
	timing.set_process(false)
	for zone in timing.board.zones:
		if zone.gold == gold:
			timing.clock = (zone.from + zone.to) / 2.0 * timing.board.pass_seconds
	timing.set_process(true)


func test_a_tap_sends_its_result_with_the_run() -> void:
	var flow := await _flow()
	var level := flow.engine.job.level
	var timing := _begin(flow)
	assert_bool(timing.waiting()).is_true()
	assert_int(level.runs_left).is_equal(level.runs_total)
	_aim(timing, true)
	flow._game.tap_timing()
	assert_str(timing.result_text).starts_with("GOLD HIT  +")
	assert_bool(await _until(func() -> bool: return not flow._game.action_busy())).is_true()
	assert_int(level.runs_left).is_equal(level.runs_total - 1)
	assert_str(str(_timing_sent(flow))).is_equal("gold")
	assert_bool(timing.visible).is_false()
	assert_int(JobEngine.replay(flow.engine.config, flow.engine.job.action_log).digest()).is_equal(flow.engine.digest())


func test_a_click_anywhere_is_the_tap() -> void:
	var flow := await _flow()
	var timing := _begin(flow)
	_aim(timing, false)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	flow._game._input(click)
	assert_str(str(timing.result)).is_equal("green")
	assert_bool(await _until(func() -> bool: return not flow._game.action_busy())).is_true()


func test_a_tap_before_the_marker_moves_does_nothing() -> void:
	var flow := await _flow()
	var timing := _begin(flow)
	timing.clock = -0.1
	flow._game.tap_timing()
	assert_bool(timing.waiting()).is_true()
	assert_bool(await _until(func() -> bool: return not flow._game.action_busy())).is_true()


func test_no_tap_lets_the_run_go_on() -> void:
	var flow := await _flow()
	var timing := _begin(flow)
	timing.clock = timing.board.seconds()
	assert_bool(await _until(func() -> bool: return not flow._game.action_busy())).is_true()
	assert_str(str(_timing_sent(flow))).is_equal("none")


func test_the_setting_skips_the_game() -> void:
	GameSettings.timing_games = false
	var flow := await _flow()
	var timing := _begin(flow)
	assert_bool(timing.visible).is_false()
	assert_bool(await _until(func() -> bool: return not flow._game.action_busy())).is_true()
	assert_object(_timing_sent(flow)).is_null()


func test_the_text_of_the_last_game_does_not_stay() -> void:
	var flow := await _flow()
	var timing := _begin(flow)
	_aim(timing, true)
	flow._game.tap_timing()
	assert_bool(await _until(func() -> bool: return not flow._game.action_busy())).is_true()
	_begin(flow)
	assert_str(timing.result_text).is_empty()
	timing.clock = timing.board.seconds()
	assert_bool(await _until(func() -> bool: return not flow._game.action_busy())).is_true()
