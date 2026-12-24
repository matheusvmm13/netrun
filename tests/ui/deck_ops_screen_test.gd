extends GdUnitTestSuite
## Phase 5a spike on screen: choose a reward, choose a card, confirm or go back.


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow._try_deck_ops.button_pressed = true
	TestFixtures.start_past_jack_in(flow, 15)
	var level := flow.engine.job.level
	for db in level.databases:
		if db.category == TargetNode.VISIBLE:
			db.defense = 0
			db.ice.clear()
			flow._game._select_target(db.uid)
	flow._game._board.set_selection([0])
	await flow._game.resolve_run()
	return flow


func test_back_keeps_the_offer_and_confirm_patches_the_hand_card() -> void:
	var flow := await _flow()
	assert_bool(flow._reward.visible).is_true()
	var button := flow._reward.get_node("%Row").get_child(0) as Button
	button.pressed.emit()
	assert_bool(flow._deck_view.visible).is_true()
	flow._deck_view.close()
	assert_bool(flow._reward.visible).is_true()
	assert_bool(flow.engine.job.pending_data.is_empty()).is_false()
	button.pressed.emit()
	assert_bool(flow._deck_view._confirm.disabled).is_true()
	var card: CardInstance = flow.engine.job.level.hand.filter(func(c: CardInstance) -> bool: return not c.has_effect())[0]
	(flow._deck_view._views[card.uid] as CardView).activate()
	assert_str(flow._deck_view._counts.text).contains("becomes")
	flow._deck_view._confirm.pressed.emit()
	assert_bool(card.has_effect()).is_true()
	assert_bool(flow._deck_view.visible).is_false()
	assert_bool(flow._reward.visible).is_false()
	assert_bool(flow._game.visible).is_true()
	assert_int(flow.engine.job.deck.size()).is_equal(18)
	flow._game.deck_button.pressed.emit()
	assert_bool(flow._deck_view._confirm.visible).is_false()
