extends GdUnitTestSuite
## Phase 1 screens: Jack In and Server-clear offers, the locked Database and the deck view.


func before() -> void:
	GameSettings.timing_games = false


func after() -> void:
	GameSettings.timing_games = true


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


## Clicks the reward itself, so the screen rebuilds while that button or card is still emitting.
func _click_first(flow: RunFlow) -> void:
	var first := flow._reward.get_node("%Row").get_child(0)
	if first is Button:
		(first as Button).pressed.emit()
	else:
		(first.find_children("*", "CardView", true, false)[0] as CardView).activate()


func test_clicking_a_reward_can_open_the_next_offer() -> void:
	for card_first in [true, false]:
		var flow := await _flow()
		var screen := flow._reward
		var cards := Rewards.server_clear(flow.engine.job)
		var creds := Rewards.offer(&"database", [{"creds": 5}])
		screen.picked.disconnect(flow._on_picked)
		var picks: Array[int] = []
		screen.picked.connect(func(index: int) -> void:
			picks.append(index)
			screen.show_pending(creds if card_first else cards))
		screen.show_pending(cards if card_first else creds)
		var clicked := screen.get_node("%Row").get_child(0)
		_click_first(flow)
		assert_bool(is_instance_valid(clicked)).is_true()
		assert_array(picks).contains_exactly([0])
		assert_int(screen.get_node("%Row").get_child_count()).is_equal(1 if card_first else 3)
		await get_tree().process_frame
		assert_bool(is_instance_valid(clicked)).is_false()


func test_offers_without_cards_do_not_ask_for_a_card() -> void:
	var flow := await _flow()
	var sub := flow._reward.get_node("%Sub") as Label
	flow._reward.show_pending(Rewards.offer(&"database", [{"creds": 5}, {"trace": 10}]), "Ledger-X")
	assert_str(sub.text).is_equal("Ledger-X // Take one reward, or skip")
	flow._reward.show_pending(Rewards.server_clear(flow.engine.job).merged({"source": &"database"}, true), "Ledger-X")
	assert_str(sub.text).contains("Pick 1 card")
	# Wide Net adds a card to an offer that has none.
	var card := CardCatalogue.make_card(&"recycler", 900)
	flow._reward.show_pending(Rewards.offer(&"database", [{"creds": 5}, {"card": card}]), "Ledger-X")
	assert_str(sub.text).is_equal("Ledger-X // Take one reward, or skip")


func test_ice_that_fired_on_a_breached_database_is_remembered() -> void:
	var flow := await _flow()
	flow._on_picked(-1)
	flow.profile = DiscoveryProfile.new()
	flow._remember_routines([GameEvent.new(&"RunCommitted", {"target": 999}),
		GameEvent.new(&"SubroutineFired", {"ice_uid": 7, "ice_id": &"tripwire", "sub": &"SCRAMBLE", "broken": true})])
	assert_bool(flow.profile.data.has_section_key("ice_sub", "tripwire")).is_true()


func test_inspect_ice_hides_which_protocol_a_new_barrier_locks() -> void:
	var flow := await _flow()
	flow._on_picked(-1)
	var barrier := IceInstance.new()
	barrier.uid = 9001
	barrier.ice_id = &"barrier"
	barrier.subs = [{"id": &"SUIT_LOCK", "suit": 1}]
	var main := flow.engine.job.level.main
	main.ice.assign([barrier])
	flow.profile = DiscoveryProfile.new()
	flow.profile.remember("ice_sub", "barrier")
	flow._contact(main)
	assert_str(_relay_text(flow)).contains("Encounter it to see which").not_contains("Ghost cards")
	flow._fired_ice[barrier.uid] = true
	flow._contact(main)
	assert_str(_relay_text(flow)).contains("Ghost cards")


func _relay_text(flow: RunFlow) -> String:
	var words := ""
	for line in flow._relay.column.get_children():
		words += str(line.get("text")) + "\n"
	return words


func test_the_locked_notice_goes_away_when_the_database_opens() -> void:
	var flow := await _flow()
	flow._on_picked(-1)
	var level := flow.engine.job.level
	var notice := flow._game._security
	notice.reset()
	notice.forecast(level)
	assert_str(notice._strips[0][0]).is_equal("ENCRYPTED")
	notice._locked(level).locked = false
	notice.forecast(level)
	assert_bool(notice._strips.any(func(strip: Array) -> bool: return strip[0] == "ENCRYPTED")).is_false()


## Shows the tip of the first deck card with an effect and returns the tooltip once it is placed.
func _deck_tip(flow: RunFlow) -> GameTooltip:
	var tip := flow._deck_view.find_children("*", "TipSource", true, false)[0] as TipSource
	tip.grab_focus()
	for i in 4:
		await get_tree().process_frame
	for shown: GameTooltip in flow.find_children("*", "GameTooltip", true, false):
		if shown.source == tip and shown._frame.is_visible_in_tree():
			return shown
	return null


func test_deck_cards_show_their_tip_over_the_deck_view_from_any_screen() -> void:
	var flow := await _flow()
	# The Jack In offer: the board, and its tooltip, are hidden.
	flow._open_deck(flow._reward)
	var shown := await _deck_tip(flow)
	assert_object(shown).is_not_null()
	assert_bool(flow._deck_view.is_ancestor_of(shown)).is_true()
	flow._deck_view.close()
	flow._on_picked(-1)
	if flow._relay.visible:
		flow._relay.closed.emit()
	flow._open_deck(flow._game)
	shown = await _deck_tip(flow)
	assert_bool(flow._deck_view.is_ancestor_of(shown)).is_true()


func test_board_tips_still_work_after_the_deck_view_closes() -> void:
	var flow := await _flow()
	flow._on_picked(-1)
	var board_tip := flow._game.find_child("Tooltip", true, false) as GameTooltip
	assert_bool(board_tip.is_visible_in_tree()).is_true()
	flow._open_deck(flow._game)
	flow._deck_view.close()
	assert_bool(board_tip.is_visible_in_tree()).is_true()


func test_ice_that_fired_on_one_server_does_not_reveal_the_next() -> void:
	var flow := await _flow()
	flow._on_picked(-1)
	flow._fired_ice[100] = true
	flow.engine._start_level(2, [] as Array[GameEvent])
	flow._open_level()
	assert_dict(flow._fired_ice).is_empty()
