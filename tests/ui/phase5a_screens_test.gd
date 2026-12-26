extends GdUnitTestSuite
## Phase 5a on screen: Purge in the Market, and what a suppressed Chameleon did to the Script.


func _market(creds := 20) -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	TestFixtures.start_past_jack_in(flow, 15)
	var job := flow.engine.job
	job.level_number = 2
	job.phase = JobState.Phase.SHOP
	job.shop = ShopState.new()
	ShopGenerator.fill(job, job.shop)
	job.creds = creds
	flow._game.visible = false
	flow._market()
	await get_tree().process_frame
	return flow


func _purge_button(flow: RunFlow) -> Button:
	for button: Button in flow._relay.board.offers:
		if button.accessibility_name == "Purge a card":
			return button
	return null


func test_market_purge_asks_for_a_card_and_removes_it() -> void:
	var flow := await _market()
	var job := flow.engine.job
	var size := job.deck.size()
	_purge_button(flow).pressed.emit()
	assert_bool(flow._deck_view.visible).is_true()
	assert_bool(flow._deck_view._confirm.disabled).is_true()
	assert_int(job.deck.size()).is_equal(size)
	var card := job.deck[3]
	flow._deck_view._views[card.uid].activate()
	assert_str(flow._deck_view._counts.text).contains(TooltipContent.command_title(card)).contains("4 Creds")
	flow._deck_view._confirm.pressed.emit()
	assert_bool(flow._deck_view.visible).is_false()
	assert_bool(job.deck.has(card)).is_false()
	assert_int(job.deck.size()).is_equal(size - 1)
	assert_int(job.creds).is_equal(16)
	assert_bool(flow._relay.can_process()).is_true()
	assert_bool(_purge_button(flow).has_focus()).is_true()
	assert_str(_purge_button(flow).accessibility_description).contains("6 Creds")


func test_backing_out_of_a_purge_costs_nothing() -> void:
	var flow := await _market()
	var job := flow.engine.job
	var size := job.deck.size()
	_purge_button(flow).pressed.emit()
	flow._deck_view._views[job.deck[0].uid].activate()
	flow._deck_view._close.pressed.emit()
	assert_int(job.deck.size()).is_equal(size)
	assert_int(job.creds).is_equal(20)
	assert_bool(_purge_button(flow).has_focus()).is_true()
	# Looking at the deck afterwards is not a purchase.
	flow._market_deck.pressed.emit()
	assert_bool(flow._deck_view._confirm.visible).is_false()
	assert_dict(flow._deck_view._views).is_empty()


func test_purge_is_off_without_creds_or_at_the_minimum_deck() -> void:
	var poor := await _market(3)
	assert_bool(_purge_button(poor).disabled).is_true()
	assert_str(_purge_button(poor).accessibility_description).contains("Need 1 more")
	var flow := await _market()
	flow.engine.job.deck.resize(Economy.MIN_DECK_SIZE)
	flow._market()
	assert_bool(_purge_button(flow).disabled).is_true()
	assert_str(_purge_button(flow).accessibility_description).contains("12 cards is the minimum")


func test_the_run_history_says_when_ice_broke_a_wild_script() -> void:
	var job := JobEngine.create({"seed": 1, "protocols": true, "rig": true, "routes": true,
		"route_version": NetworkRoutes.VERSION, "unlock_all": false})
	job.start()
	job.apply(Commands.pick_data(-1))
	var level := job.job.level
	var cards := TestFixtures.cards(["2S", "6S", "9S", "JS", "3D:chameleon"])
	level.hand.assign(cards)
	var ice := IceInstance.new()
	ice.uid = 500
	ice.ice_id = &"wraith"
	ice.subs.assign([{"id": &"PURGE"}])
	level.main.ice.assign([ice])
	var events := job.apply(Commands.run(TargetNode.MAIN_ID, cards.map(func(c: CardInstance) -> int: return c.uid)))
	assert_array(Array(ScorePlayback.summarize(events))).contains(["ICE suppressed Chameleon   /   Bandwidth became Ping"])


func test_a_mouse_click_picks_the_card_to_purge() -> void:
	var flow := await _market()
	_purge_button(flow).pressed.emit()
	await get_tree().process_frame
	var uid := flow.engine.job.deck[2].uid
	var view := flow._deck_view._views[uid] as CardView
	var at := view.get_global_transform_with_canvas() * (CardView.CELL / 2.0)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
	assert_bool(view.selected).is_true()
	assert_int(flow._deck_view._choice).is_equal(uid)


func test_the_deck_view_dims_quarantined_cards() -> void:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	TestFixtures.start_past_jack_in(flow, 15)
	var level := flow.engine.job.level
	var gone: CardInstance = level.draw_pile.pop_back()
	level.exiled.append(gone)
	flow._deck_view.open(flow.engine.job)
	assert_float(flow._deck_view._shown[gone.uid].view.modulate.a).is_less(1.0)
	assert_str(flow._deck_view._counts.text).contains("Quarantined 1")
