extends GdUnitTestSuite
## Phase 2 on the board: the Trace breakdown names every known source and never gives unread ICE away.


func before() -> void:
	GameSettings.timing_games = false


func after() -> void:
	GameSettings.timing_games = true


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.profile = DiscoveryProfile.new()
	flow._game.profile = flow.profile
	TestFixtures.start_past_jack_in(flow, 1780000004)
	return flow


func _guard(flow: RunFlow, ice_id: StringName, hunt := 0) -> IceInstance:
	var ice := TestFixtures.ice(ice_id, 351, 400)
	if hunt > 0:
		ice.subs.append({"id": &"HUNT", "n": hunt})
	flow.engine.job.level.main.ice.append(ice)
	return ice


func test_breakdown_hides_unread_ice_then_names_it_once_read() -> void:
	var flow := await _flow()
	var game := flow._game
	_guard(flow, &"sentry", 2)
	game._board.set_selection([0])
	var unread := game._brief.get_parsed_text()
	assert_str(unread).contains("Trace cost   +4")
	assert_str(unread).contains("Server +4  ·  ICE unread")
	assert_str(unread).not_contains("Sentry +")
	assert_int(game._shell.trace_forecast).is_equal(4)
	assert_str(game._shell.trace_hint).contains("ICE unread")
	game._ice_decoded[TargetNode.MAIN_ID] = true
	game._board.set_selection([])
	game._board.set_selection([0])
	assert_str(game._brief.get_parsed_text()).contains("Trace cost   +8")
	assert_str(game._brief.get_parsed_text()).contains("Server +4  ·  Sentry +4")
	assert_int(game._shell.trace_forecast).is_equal(8)


func test_unread_ice_warning_is_the_same_for_every_ice() -> void:
	var texts: Array[String] = []
	for ice_id in [&"sentry", &"tarpit"]:
		var flow := await _flow()
		_guard(flow, ice_id, 2 if ice_id == &"sentry" else 0)
		# Safe without ICE and with Tarpit. Only the Sentry would end the Job.
		flow.engine.job.trace = RigRules.LIMIT - 8
		flow._game._board.set_selection([0])
		texts.append(flow._game._shell.trace_hint)
		var before := flow.engine.digest()
		flow._game.begin_live_run()
		assert_bool(flow._relay.visible).is_true()
		var words := ""
		for line in flow._relay.column.get_children():
			words += str(line.get("text")) + "\n"
		texts.append(words)
		assert_str(words).contains("Unread ICE")
		assert_int(flow.engine.digest()).is_equal(before)
	assert_str(texts[0]).is_equal(texts[2])
	assert_str(texts[1]).is_equal(texts[3])


func test_encounter_shows_what_scrape_and_interrupts_do_to_trace() -> void:
	var flow := await _flow()
	var game := flow._game
	var job := flow.engine.job
	var guard := _guard(flow, &"sentry", 2)
	guard.scrape_cost = 1
	var encounter := game._encounter
	encounter.choose(job, job.level.main, TestFixtures.cards(["7S"]))
	assert_str(encounter._trace_line).is_equal("Trace +8     +4 if destroyed")
	assert_array(encounter._stopped).contains_exactly([false, false])
	encounter.cancel()
	encounter.choose(job, job.level.main, TestFixtures.cards(["4S", "5D", "6S"]))
	assert_array(encounter._stopped).contains_exactly([true, false])
	assert_str(encounter._trace_line).is_equal("Trace +7     +4 if destroyed")
	encounter.cancel()
	job.trace = RigRules.LIMIT - 5
	encounter.choose(job, job.level.main, TestFixtures.cards(["7S"]))
	assert_str(encounter._trace_line).contains("ENDS THE JOB")
	encounter.cancel()


func test_run_history_says_why_trace_rose() -> void:
	var flow := await _flow()
	_guard(flow, &"sentry", 2)
	var job := flow.engine.job
	var events := flow.engine.apply(Commands.run_with_scrape(TargetNode.MAIN_ID, [job.level.hand[0].uid], []))
	var text := "\n".join(ScorePlayback.summarize(events))
	assert_str(text).contains("Trace +8    /    8 of 100")
	assert_str(text).contains("Server +4  ·  Sentry +4")


func test_breaker_and_shielded_chip_have_one_name_and_one_rule() -> void:
	var breaker := TooltipContent.command_tip(CardCatalogue.make_card(&"breaker", 1))
	assert_str(breaker.caption).is_equal("Breaker")
	assert_str(breaker.body).contains("when this card scores")
	var shield := TooltipContent.command_tip(CardCatalogue.make_card(&"shielded_chip", 2))
	assert_str(shield.caption).is_equal("Shielded Chip")
	assert_str(TooltipContent.command_effect(CardCatalogue.make_card(&"shielded_chip", 2))).is_equal("ICE cannot modify this card.")


func test_encounter_leaves_out_ice_the_player_has_not_met() -> void:
	var flow := await _flow()
	var job := flow.engine.job
	var guard := _guard(flow, &"sentry", 2)
	guard.scrape_cost = 1
	var second := IceInstance.new()
	second.uid = job.new_uid()
	second.ice_id = guard.ice_id
	second.scrape_cost = 1
	second.subs = guard.subs.duplicate(true)
	job.level.main.ice.assign([guard, second])
	var encounter := flow._game._encounter
	# One Sentry adds 4: the first line must not reach the limit because of the second.
	job.trace = RigRules.LIMIT - 10
	encounter.choose(job, job.level.main, TestFixtures.cards(["7S"]))
	assert_str(encounter._trace_line).is_equal("Trace +8 so far     +4 if destroyed")
	encounter.skip.pressed.emit()
	assert_str(encounter._trace_line).is_equal("Trace +12     +8 if destroyed     ENDS THE JOB")
	encounter.cancel()


## Unread ICE that suppresses a Chameleon changes the Script. The name shown before the Run must not show that.
func test_script_name_does_not_give_unread_ice_away() -> void:
	var flow := await _flow()
	var game := flow._game
	var wraith := TestFixtures.ice(&"wraith", 351, 400)
	flow.engine.job.level.main.ice.append(wraith)
	var hand := flow.engine.job.level.hand
	var specs := TestFixtures.cards(["2D", "4D", "6D", "8D", "3C:chameleon"])
	for i in specs.size():
		hand[i].rank = specs[i].rank
		hand[i].suit = specs[i].suit
		hand[i].effect_id = specs[i].effect_id
	game._board.set_selection([0, 1, 2, 3, 4])
	assert_str(game._preview.combo).is_equal("Bandwidth")
	assert_str(game._preview.title).is_equal("Bandwidth")
	assert_int(game.preview_id()).is_equal(Combos.FLUSH)
	game._ice_decoded[TargetNode.MAIN_ID] = true
	game._board.set_selection([])
	game._board.set_selection([0, 1, 2, 3, 4])
	assert_str(game._preview.combo).is_not_equal("Bandwidth")
