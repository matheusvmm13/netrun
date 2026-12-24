extends GdUnitTestSuite
## The signal meter: a rough read of the selected Script against its target, before the Run. Never a number.


func _game() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	TestFixtures.start_past_jack_in(flow, 15)
	return flow


## Sets how much Main still needs, as a multiple of the selected Script's Power.
func _need(flow: RunFlow, need: float) -> void:
	var level := flow.engine.job.level
	level.score = 0
	level.target_score = maxi(1, roundi(flow._game._preview.computation.hand_score * need))
	flow._game.preview_scrape()


func _guard(flow: RunFlow, subs: Array) -> void:
	var ice := IceInstance.new()
	ice.uid = 500
	ice.ice_id = &"wraith"
	ice.ice_name = "Wraith"
	ice.subs.assign(subs)
	flow.engine.job.level.main.ice.assign([ice])


func test_the_meter_reads_the_script_against_what_the_target_still_needs() -> void:
	var flow := await _game()
	var shell := flow._game._shell
	assert_str(shell.signal_word()).is_empty()
	flow._game._board.set_selection([0] as Array[int])
	for row in [[5.0, "WEAK"], [3.5, "STEADY"], [1.5, "CLOSE"], [1.0, "STRONG"], [0.5, "OVERLOAD"]]:
		_need(flow, row[0])
		assert_str(shell.signal_word()).is_equal(row[1])
	flow._game._board.set_selection([] as Array[int])
	assert_str(shell.signal_word()).is_empty()


func test_the_meter_never_reacts_to_unread_ice() -> void:
	var flow := await _game()
	var shell := flow._game._shell
	flow._game._board.set_selection([0] as Array[int])
	_need(flow, 1.0)
	assert_bool(shell.signal_unread).is_false()
	for subs in [[{"id": &"SCRAMBLE"}], [{"id": &"HUNT", "n": 2}]]:
		_guard(flow, subs)
		flow._game._rebuild_preview()
		flow._game.preview_scrape()
		assert_str(shell.signal_word()).is_equal("STRONG")
		assert_bool(shell.signal_unread).is_true()


func test_once_the_ice_is_read_the_meter_counts_it() -> void:
	var flow := await _game()
	var shell := flow._game._shell
	flow._game._board.set_selection([0] as Array[int])
	_need(flow, 1.0)
	_guard(flow, [{"id": &"SCRAMBLE"}])
	flow._game._ice_decoded[TargetNode.MAIN_ID] = true
	flow._game._rebuild_preview()
	flow._game.preview_scrape()
	assert_bool(shell.signal_unread).is_false()
	assert_str(shell.signal_word()).is_not_equal("STRONG")


func test_the_board_says_the_strength_once_and_without_a_number() -> void:
	var flow := await _game()
	flow._game._board.set_selection([0] as Array[int])
	_need(flow, 1.0)
	var power := str(flow._game._preview.computation.hand_score)
	for word in ScorePlayback.STRENGTH_WORDS:
		assert_str(flow._game._brief.text).not_contains(word)
	assert_str(flow._game._shell.signal_word()).not_contains(power)
	assert_str(flow._game._shell.accessibility_description).is_equal("Signal: Strong. Reaches the target before ICE.")
