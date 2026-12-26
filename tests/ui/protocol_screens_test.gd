extends GdUnitTestSuite
## What a player sees of protocols and builds: the line under the cards, lit hand cards, tags on offers and the beats.


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	return flow


func _board(specs: Array) -> RunFlow:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	var hand := flow.engine.job.level.hand
	for i in hand.size():
		if i < specs.size():
			hand[i] = CardInstance.parse(specs[i], hand[i].uid)
	flow._open_level()
	await get_tree().process_frame
	return flow


func _select(flow: RunFlow, picks: Array[int]) -> String:
	flow._game._board.set_selection(picks)
	return (flow._game.get_node("HUD/ProtocolLine") as RichTextLabel).get_parsed_text()


func _lit(flow: RunFlow) -> int:
	return flow._game._board.cards().filter(func(card: CardView) -> bool:
		return card.get_node("Protocol").boost >= 0).size()


func test_the_line_shows_the_effect_and_one_more_card() -> void:
	var flow := await _board(["3S", "4S", "5S", "9S", "9D", "KD", "KC", "2H"])
	var text := _select(flow, [0, 1, 2])
	assert_str(text).contains("FORCE x3 +30 POINTS")
	assert_str(text).contains("1 MORE: +50 POINTS")
	assert_int(_lit(flow)).is_equal(1)
	assert_str(_select(flow, [])).is_empty()
	assert_int(_lit(flow)).is_equal(0)


func test_the_line_explains_cards_that_do_not_score() -> void:
	var flow := await _board(["3S", "7S", "5D", "9H", "9D", "KD", "KC", "2H"])
	assert_str(_select(flow, [0, 1])).is_equal("FORCE COUNTS ONLY FOR CARDS THAT SCORE")


func test_offers_that_fit_carry_the_tag() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	var job := flow.engine.job
	job.script_plays = {Combos.PAIR: 3}
	flow._reward.show_pending(Rewards.server_clear(job), "", job)
	assert_int(flow._reward._row.find_children("Fits", "Label", true, false).size()).is_greater(0)


func test_a_protocol_beat_starts_at_its_cards() -> void:
	var beats := ScorePlayback.cascade_beats([
		{"source": "Script base", "points": 10, "mult": 2.0},
		{"source": "Force x2", "points": 25, "mult": 2.0, "protocol": CardInstance.SPADES}])
	assert_int(beats[1].protocol).is_equal(CardInstance.SPADES)
	assert_int(beats[0].protocol).is_equal(-1)


func test_every_live_daemon_has_an_icon() -> void:
	var icon: Control = auto_free(load("res://src/ui/components/equipment_icon.gd").new())
	for id in DemoPool.daemons(NetworkRoutes.VERSION):
		icon.display(id, false)
		assert_object(icon.icon).is_not_null()
