extends GdUnitTestSuite
## The Points and Mult boxes: the Script's own numbers before the Run, and never the total.


func before() -> void:
	GameSettings.timing_games = false


func after() -> void:
	GameSettings.timing_games = true


func _game() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.profile.path = ""
	TestFixtures.start_past_jack_in(flow, 15)
	return flow


func test_the_boxes_show_only_what_the_script_is_worth() -> void:
	var flow := await _game()
	var job := flow.engine.job
	var shell := flow._game._shell
	flow._game._board.set_selection([0] as Array[int])
	assert_int(shell.points).is_equal(ScriptUpgrades.base_points(job, Combos.HIGH_CARD))
	assert_float(shell.mult).is_equal(float(ScriptUpgrades.base_mult(job, Combos.HIGH_CARD)))
	assert_str(shell.level_tag).is_equal("LV 1")
	assert_int(shell.points).is_less(flow._game._preview.computation.points)
	flow._game._board.set_selection([] as Array[int])
	assert_int(shell.points).is_equal(0)
	assert_str(shell.accessibility_description).is_empty()


func test_nothing_before_the_run_says_how_strong_the_hand_is() -> void:
	var flow := await _game()
	var game := flow._game
	game._board.set_selection([0] as Array[int])
	var power := str(game._preview.computation.hand_score)
	assert_str(game._shell.accessibility_description).contains("Points times").not_contains(power + " ")
	assert_str(game._brief.text).not_contains(power)
	var lit := game._board.signal_cells
	flow.engine.job.level.target_score = 1
	game.preview_scrape()
	assert_int(game._board.signal_cells).is_equal(lit)


func test_the_count_starts_from_the_numbers_already_on_screen() -> void:
	var flow := await _game()
	var game := flow._game
	flow.engine.job.level.target_score = 5000
	game._board.set_selection([0] as Array[int])
	var first := [game._shell.points, game._shell.mult]
	game.begin_live_run()
	while game._shell.stage != &"charge":
		await get_tree().process_frame
	assert_array([game._shell.points, game._shell.mult]).is_equal(first)
	game.settle_score()
	while game.action_busy():
		await get_tree().process_frame


func test_the_boxes_burn_once_one_run_is_enough() -> void:
	var flow := await _game()
	var shell := flow._game._shell
	shell.need = 100
	shell.charge(30, 3.0)
	assert_bool(shell.burning).is_false()
	shell.charge(40, 3.0)
	assert_bool(shell.burning).is_true()
	shell.show_power(90)
	assert_bool(shell.burning).is_false()
	shell.need = 0
	shell.charge(4000, 30.0)
	assert_bool(shell.burning).is_false()
