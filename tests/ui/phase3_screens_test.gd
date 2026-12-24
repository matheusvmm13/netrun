extends GdUnitTestSuite
## Phase 3 on screen: the mark, the first explanation, and the short notices after it.


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.profile = DiscoveryProfile.new()
	flow._game.profile = flow.profile
	TestFixtures.start_past_jack_in(flow, 15)
	var level := flow.engine.job.level
	level.score = level.target_score - 1
	flow.engine.apply(Commands.run(TargetNode.MAIN_ID, [level.hand[0].uid]))
	flow.engine.apply(Commands.pick_data(-1))
	flow._go_deeper()
	return flow


func _words(flow: RunFlow) -> String:
	var words := ""
	for line in flow._relay.column.get_children():
		words += str(line.get("text")) + "\n"
	return words


func test_first_server_explains_the_counterplay_then_keeps_it_short() -> void:
	var flow := await _flow()
	assert_int(flow.engine.job.level.index).is_equal(2)
	assert_bool(flow._relay.visible).is_true()
	assert_str(_words(flow)).contains("Breach it with Run 1 or Run 2")
	flow._relay.closed.emit()
	flow._contact(flow.engine.job.level.main)
	assert_str(_words(flow)).not_contains("Breach it with Run 1 or Run 2")
	assert_str(_words(flow)).contains("Breach the marked Database before Run 3")


func test_board_marks_one_database_until_it_no_longer_helps() -> void:
	var flow := await _flow()
	flow._relay.closed.emit()
	var game := flow._game
	var level := flow.engine.job.level
	var marked := game._database_nodes().filter(func(node: DatabaseNode) -> bool: return node.visible and node.security_alert != "")
	assert_int(marked.size()).is_equal(1)
	assert_str(TooltipContent.for_database(10, [], marked[0].security_alert).body).contains("Breach before Run 3")
	assert_int(game._security._strips.size()).is_equal(2)
	assert_str(game._security._strips[1][1]).is_equal("2 RUNS LEFT")
	level.security_cancelled = true
	game.resume_after_data()
	assert_str(marked[0].security_alert).is_empty()
	assert_str(game._security._strips[0][1]).is_equal("CANCELLED")
	assert_str(Protocols.forecast(level)).is_equal("Security cancelled")
