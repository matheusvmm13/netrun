extends GdUnitTestSuite
## Phase 1 screens: Jack In and Server-clear offers, the locked Database and the deck view.


func _flow(seed_value: int = 15) -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.start_job(seed_value)
	await get_tree().process_frame
	return flow


func _locked_node(flow: RunFlow) -> DatabaseNode:
	for node in flow._game._database_nodes():
		if node.visible and node.is_locked():
			return node
	return null


func test_jack_in_opens_the_reward_screen_then_the_first_server() -> void:
	var flow := await _flow()
	assert_bool(flow._reward.visible).is_true()
	assert_bool(flow._game.visible).is_false()
	assert_str((flow._reward.get_node("%Title") as Label).text).is_equal("JACK IN")
	assert_int(flow._reward.get_node("%Row").get_child_count()).is_equal(3)
	flow._on_picked(1)
	assert_bool(flow._reward.visible).is_false()
	assert_bool(flow._game.visible).is_true()
	assert_int(flow.engine.job.daemons.size()).is_equal(1)


func test_clearing_a_server_shows_the_offer_before_the_extraction_hub() -> void:
	var flow := await _flow()
	flow._on_picked(-1)
	var level := flow.engine.job.level
	level.score = level.target_score - 1
	level.main.ice.clear()
	flow._game._board.set_selection([0])
	await flow._game.resolve_run()
	assert_bool(flow._reward.visible).is_true()
	assert_bool(flow._hub.visible).is_false()
	assert_str((flow._reward.get_node("%Title") as Label).text).is_equal("SERVER CLEARED")
	flow._on_picked(0)
	assert_bool(flow._hub.visible).is_true()
	assert_str(flow._hub.get_node("%NewJob").text).is_equal("GO DEEPER")
	assert_int(flow.engine.job.deck.size()).is_equal(19)


func test_the_encrypted_database_is_drawn_locked_and_cannot_be_selected() -> void:
	var flow := await _flow()
	flow._on_picked(-1)
	var node := _locked_node(flow)
	assert_object(node).is_not_null()
	assert_str((node.get_node("Defense") as Label).text).is_equal("LOCKED")
	node.request_select()
	assert_int(flow.engine.job.level.selected_target).is_equal(TargetNode.MAIN_ID)


func test_the_deck_view_lists_every_card_and_returns_to_the_board() -> void:
	var flow := await _flow()
	flow._on_picked(-1)
	var before := flow.engine.digest()
	flow._game.deck_button.pressed.emit()
	assert_bool(flow._deck_view.visible).is_true()
	assert_int(flow._game.process_mode).is_equal(Node.PROCESS_MODE_DISABLED)
	assert_int(flow._deck_view.find_children("*", "CardView", true, false).size()).is_equal(18)
	flow._deck_view.close()
	assert_bool(flow._deck_view.visible).is_false()
	assert_int(flow._game.process_mode).is_equal(Node.PROCESS_MODE_INHERIT)
	assert_int(flow.engine.digest()).is_equal(before)
