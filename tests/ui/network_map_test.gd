extends GdUnitTestSuite

var _previous_motion: bool


func before_test() -> void:
	_previous_motion = Juice.reduced_motion
	Juice.reduced_motion = true


func after_test() -> void:
	Juice.reduced_motion = _previous_motion


func _at_fork() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.start_job(1780000004)
	flow._game._board.set_selection([0, 1, 2, 4, 6])
	await flow._game.resolve_run()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.ROUTE)
	assert_str(flow._hub.get_node("%NewJob").text).is_equal("PLOT ROUTE")
	flow._hub.new_job_pressed.emit()
	await get_tree().process_frame
	return flow


func test_preview_and_cancel_preserve_extraction_and_focus() -> void:
	var flow := await _at_fork()
	var screen := flow._map
	var initial := flow.engine.digest()
	var reward := flow._haul
	assert_bool(screen.visible).is_true()
	assert_bool(screen._options[0].has_focus()).is_true()
	for button in screen._options + [screen._back, screen._confirm]:
		assert_bool(Rect2(0, 0, 1280, 720).encloses(button.get_rect())).is_true()
	assert_bool(screen._options[0].get_rect().intersects(screen._options[1].get_rect())).is_false()
	screen._nodes[1].pressed.emit()
	assert_bool(screen._options[1].has_focus()).is_true()
	assert_str(screen._confirm.text).contains("CACHE")
	assert_str(screen._options[1].text).contains("SELECTED")
	assert_bool(screen._options[0].text.contains("SELECTED")).is_false()
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	get_viewport().push_input(cancel)
	await get_tree().process_frame
	assert_bool(screen.visible).is_false()
	assert_bool(flow._hub._new_job.has_focus()).is_true()
	assert_int(flow.engine.digest()).is_equal(initial)
	flow._hub.new_job_pressed.emit()
	assert_str(screen._confirm.text).contains("BLACK MARKET")
	screen._back.pressed.emit()
	flow._extract.pressed.emit()
	assert_int(flow._best).is_equal(reward)
	assert_object(flow.engine).is_null()
	flow.start_job(42)
	assert_bool(flow.engine.job.route_history.is_empty()).is_true()


func test_cache_commits_once_then_picks_a_special_before_market() -> void:
	var flow := await _at_fork()
	var job := flow.engine.job
	var initial := job.trace
	var count := job.deck.size()
	var haul := flow._haul
	assert_bool(GameEvents.is_rejected(flow.engine.apply(Commands.next_level()))).is_true()
	assert_bool(GameEvents.is_rejected(flow.engine.apply(Commands.choose_route("ghost")))).is_true()
	flow._map._options[1].pressed.emit()
	flow._map._confirm.pressed.emit()
	assert_bool(flow._reward.visible).is_true()
	assert_int(job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	assert_int(job.trace).is_equal(initial + 2)
	assert_array(job.route_history).contains_exactly(["cache"])
	assert_str(flow._reward.get_node("%Title").text).is_equal("ENCRYPTED CACHE")
	var offers: Array = job.pending_data.cards
	assert_int(offers.size()).is_equal(3)
	var seen := {}
	for card in offers:
		assert_bool(card.has_effect()).is_true()
		assert_bool(seen.has(card.entry_id)).is_false()
		seen[card.entry_id] = true
	assert_bool(GameEvents.is_rejected(flow.engine.apply(Commands.choose_route("cache")))).is_true()
	flow._reward._choose(3)
	assert_bool(flow._reward.visible).is_true()
	flow._reward._choose(1)
	assert_bool(flow._reward.visible).is_false()
	assert_bool(flow._game.visible).is_false()
	assert_bool(flow._relay.visible).is_true()
	assert_int(job.phase).is_equal(JobState.Phase.SHOP)
	assert_int(job.deck.size()).is_equal(count + 1)
	assert_str(flow._relay._receipt.text).contains("+2 Trace")
	assert_str(flow._relay._receipt.text).contains(TooltipContent.command_title(offers[1]))
	assert_str(flow._relay._receipt.text).not_contains(CardCatalogue.entry(offers[1].entry_id).name)
	assert_int(job.deck.back().uid).is_equal(offers[1].uid)
	assert_int(flow._haul).is_equal(haul)
	flow._relay.transaction.emit(Commands.next_level())
	assert_bool(flow._relay._receipt.visible).is_false()
	assert_int(job.level_number).is_equal(2)
	assert_bool(flow._relay.visible).is_true()
	assert_int(JobEngine.replay(flow.engine.config, job.action_log).digest()).is_equal(flow.engine.digest())


func test_skip_keeps_trace_cost_and_market_stock_stable() -> void:
	var flow := await _at_fork()
	var job := flow.engine.job
	var other := JobEngine.replay(flow.engine.config, job.action_log)
	other.apply(Commands.choose_route("market"))
	var initial := job.trace
	var count := job.deck.size()
	flow._map._options[1].pressed.emit()
	flow._map._confirm.pressed.emit()
	flow._reward._skip.pressed.emit()
	assert_int(job.phase).is_equal(JobState.Phase.SHOP)
	assert_int(job.trace).is_equal(initial + 2)
	assert_int(job.deck.size()).is_equal(count)
	assert_str(flow._relay._receipt.text).contains("+2 Trace    ·    Card skipped")
	assert_array(job.shop.card_slots).is_equal(other.job.shop.card_slots)
	assert_array(job.shop.daemon_slots).is_equal(other.job.shop.daemon_slots)
	assert_bool(GameEvents.is_rejected(flow.engine.apply(Commands.choose_route("market")))).is_true()


func test_lethal_cache_is_locked_on_the_map_and_in_the_engine() -> void:
	var flow := await _at_fork()
	var job := flow.engine.job
	job.trace = 97
	assert_bool(NetworkRoutes.available(job, "cache")).is_true()
	job.trace = 98
	flow._map.open(job, flow._haul)
	assert_bool(flow._map._options[1].disabled).is_true()
	assert_bool(flow._map._nodes[1].disabled).is_true()
	assert_str(flow._map._options[1].text).contains("end the job")
	assert_bool(GameEvents.is_rejected(flow.engine.apply(Commands.choose_route("cache")))).is_true()
	assert_int(job.trace).is_equal(98)
	var wallet := job.creds
	var haul := flow._haul
	flow._map._confirm.pressed.emit()
	flow._map._confirm.pressed.emit()
	assert_int(job.creds).is_equal(wallet + 1)
	assert_int(flow._haul).is_equal(haul)
	assert_array(job.route_history).contains_exactly(["market"])
	assert_int(job.phase).is_equal(JobState.Phase.SHOP)


func test_later_forks_offer_only_their_links_and_ghost_cooling_is_clamped() -> void:
	var flow := await _at_fork()
	var job := flow.engine.job
	job.level_number = 3
	job.trace = 6
	assert_bool(NetworkRoutes.available(job, "market")).is_true()
	assert_bool(NetworkRoutes.available(job, "cache")).is_false()
	job.level_number = 2
	assert_bool(NetworkRoutes.available(job, "market")).is_false()
	assert_bool(NetworkRoutes.available(job, "cache")).is_true()
	job.route_history.append("market")
	flow._map.open(job, flow._haul)
	flow._map._confirm.pressed.emit()
	assert_str(flow._relay._receipt.text).contains("-6 Trace")
	assert_int(job.trace).is_equal(0)
	assert_int(job.phase).is_equal(JobState.Phase.SHOP)


func test_receipt_stays_above_market_after_purchase() -> void:
	var flow := await _at_fork()
	flow._map._confirm.pressed.emit()
	var receipt := flow._relay._receipt
	assert_str(receipt.text).contains("+1 Cred")
	flow._relay.transaction.emit(Command.new(&"BuyHardware", {"id": "filter"}))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(flow.engine.job.hardware.has("filter")).is_true()
	assert_bool(receipt.is_visible_in_tree()).is_true()
	assert_str(receipt.text).contains("+1 Cred")
	assert_bool(receipt.get_global_rect().intersects(flow._relay._scroll.get_global_rect())).is_false()
	assert_bool(Rect2(0, 0, 1280, 720).encloses(receipt.get_global_rect())).is_true()


func test_cache_keyboard_inspection_keeps_skip_and_details_clear() -> void:
	var flow := await _at_fork()
	flow._map._options[1].pressed.emit()
	flow._map._confirm.pressed.emit()
	var offer := flow._reward
	var cards: Array = flow.engine.job.pending_data.cards
	for i in cards.size():
		var slot := offer._row.get_child(i) as Control
		var tip := slot.find_child("Tip", true, false) as TipSource
		tip.grab_focus()
		await get_tree().process_frame
		await get_tree().process_frame
		assert_bool(tip.inline_details).is_true()
		assert_str(offer._trait.text).contains(Protocols.TRAITS[cards[i].suit])
		assert_bool(slot.get_global_rect().intersects(offer._trait.get_global_rect())).is_false()
	assert_bool(offer._trait.get_global_rect().intersects(offer._skip.get_global_rect())).is_false()
	offer._skip.grab_focus()
	assert_str(offer._trait.text).contains("Skip")


func test_market_keeps_wallet_and_exit_visible_while_shopping() -> void:
	var flow := await _at_fork()
	flow._map._confirm.pressed.emit()
	var market := flow._relay
	await get_tree().process_frame
	await get_tree().process_frame
	var canvas := Rect2(0, 0, 1280, 720)
	for item in [market._wallet, market._connect, market._receipt]:
		assert_bool(canvas.encloses(item.get_global_rect())).is_true()
		assert_bool(item.get_global_rect().intersects(market._scroll.get_global_rect())).is_false()
	var wallet := flow.engine.job.creds
	var board := market.column.get_child(0)
	assert_float(market._scroll.get_v_scroll_bar().max_value).is_less_equal(market._scroll.size.y)
	assert_int(board.offers.size()).is_equal(5)
	for child in board.offers:
		if child.accessibility_name == "Signal Filter":
			child.grab_focus()
			child.pressed.emit()
			break
	await get_tree().process_frame
	assert_int(flow.engine.job.creds).is_equal(wallet - 6)
	assert_str(market._wallet.text).contains("%d Creds" % (wallet - 6))
	assert_bool(market._connect.has_focus()).is_false()


func test_market_stock_grows_by_visit_and_refresh_keeps_the_limits() -> void:
	var flow := await _at_fork()
	flow._map._confirm.pressed.emit()
	var job := flow.engine.job
	assert_array(ShopGenerator.hardware_offers(job)).contains_exactly(["filter"])
	assert_int(job.shop.daemon_slots.size()).is_equal(1)
	assert_int(job.shop.card_slots.size()).is_equal(1)
	var before := job.creds
	for command in [Commands.buy_card(1), Commands.buy_daemon(1), Command.new(&"BuyHardware", {"id": "buffer"})]:
		assert_bool(GameEvents.is_rejected(flow.engine.apply(command))).is_true()
	assert_int(job.creds).is_equal(before)
	assert_bool(GameEvents.is_rejected(flow.engine.apply(Commands.reroll()))).is_false()
	assert_int(job.shop.daemon_slots.size()).is_equal(1)
	assert_int(job.shop.card_slots.size()).is_equal(1)
	assert_int(JobEngine.replay(flow.engine.config, job.action_log).digest()).is_equal(flow.engine.digest())
	for visit in [2, 3]:
		job.level_number = visit
		ShopGenerator.fill(job, job.shop)
		assert_int(ShopGenerator.hardware_offers(job).size()).is_equal(visit)
		assert_int(job.shop.daemon_slots.size()).is_equal(2)
		assert_int(job.shop.card_slots.size()).is_equal(visit - 1)
	job.level_number = 1
	job.route_version = 2
	ShopGenerator.fill(job, job.shop)
	assert_int(ShopGenerator.hardware_offers(job).size()).is_equal(3)
	assert_int(job.shop.daemon_slots.size()).is_equal(2)
	assert_int(job.shop.card_slots.size()).is_equal(2)


func test_briefing_hides_ice_effects_until_run_and_keeps_help_optional() -> void:
	var flow := await _at_fork()
	flow._map._confirm.pressed.emit()
	flow._relay.transaction.emit(Commands.next_level())
	var relay := flow._relay
	var level := flow.engine.job.level
	var copy := PackedStringArray()
	for child in relay.column.get_children():
		if child is Label and child.visible:
			copy.append(child.text)
	var visible_text := "\n".join(copy)
	assert_str(visible_text).contains("Run 3")
	assert_str(visible_text).contains("Subroutines hidden until you Run.")
	for ice in level.main.ice:
		assert_str(visible_text).not_contains(ice.ice_name)
		for effect in ice.subs:
			assert_str(visible_text).not_contains(TooltipContent.routine(effect, level.target_score))
	var help := relay.column.get_child(-3) as Button
	var instructions := relay.column.get_child(-2) as Label
	assert_bool(instructions.visible).is_false()
	help.button_pressed = true
	assert_bool(instructions.visible).is_true()
	assert_bool(relay._back.has_focus()).is_true()


func test_crowded_market_fits_the_canvas() -> void:
	var flow := await _at_fork()
	flow._map._confirm.pressed.emit()
	var job := flow.engine.job
	var relay := flow._relay
	job.ram = 4
	job.level_number = 3
	ShopGenerator.fill(job, job.shop)
	job.daemons.assign([&"ghost_protocol", &"black_hat", &"overdrive", &"spillway"])
	job.shop.card_slots.assign([&"chameleon", &"glass_cannon"])
	relay.market(job, "+2 Trace    ·    Added Cache   /   2")
	for frame in 4:
		await get_tree().process_frame
	var canvas := Rect2(0, 0, 1280, 720)
	assert_bool(canvas.encloses(relay._connect.get_global_rect())).is_true()
	var board := relay.column.get_child(0)
	assert_int(board.offers.size()).is_equal(13)
	for button in board.offers:
		assert_bool(relay._scroll.get_global_rect().encloses(button.get_global_rect())).is_true()
		for label in button.get_children():
			assert_bool(button.get_global_rect().encloses(label.get_global_rect())).override_failure_message(label.text).is_true()


func test_market_repeat_accept_cannot_sell_refresh_or_connect_after_card_purchase() -> void:
	var flow := await _at_fork()
	flow._map._confirm.pressed.emit()
	var job := flow.engine.job
	var relay := flow._relay
	job.daemons.assign([&"overclock"])
	job.shop.daemon_slots.assign([&""])
	job.shop.card_slots.assign([&"bonus_packet"])
	job.trace = 22
	var remaining := job.shop.reroll_price()
	job.creds = Economy.card_price(&"bonus_packet") + remaining
	relay.market(job)
	await get_tree().process_frame
	var board := relay.column.get_child(0)
	var visible_text := PackedStringArray()
	for label in board.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			visible_text.append(label.text)
	assert_bool(visible_text.has("Cards and Daemons only")).is_true()
	assert_bool(visible_text.has("Once per visit")).is_true()
	var title := TooltipContent.command_title(CardCatalogue.make_card(&"bonus_packet", 0))
	for button in board.purchases:
		if button.accessibility_name == title:
			button.grab_focus()
			break
	for press in 2:
		for down in [true, false]:
			var event := InputEventAction.new()
			event.action = &"ui_accept"
			event.pressed = down
			get_viewport().push_input(event)
			await get_tree().process_frame
	assert_int(job.phase).is_equal(JobState.Phase.SHOP)
	assert_int(job.creds).is_equal(remaining)
	assert_array(job.daemons).contains_exactly([&"overclock"])
	assert_bool(relay._wallet.has_focus()).is_true()
