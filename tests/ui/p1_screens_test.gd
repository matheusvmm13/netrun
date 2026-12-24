extends GdUnitTestSuite
## Step P1 on screen: Daemon and Script upgrade offers, the Market upgrade, Script levels and bigger hits.


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	return flow


func _market(creds := 20) -> RunFlow:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	var job := flow.engine.job
	job.script_plays = {Combos.PAIR: 3}
	job.level_number = 2
	job.phase = JobState.Phase.SHOP
	job.shop = ShopState.new()
	ShopGenerator.fill(job, job.shop)
	job.creds = creds
	flow._game.visible = false
	flow._market()
	await get_tree().process_frame
	return flow


func _button(flow: RunFlow, title: String) -> Button:
	for button: Button in flow._relay.board.offers:
		if button.accessibility_name == title:
			return button
	return null


func _labels(root: Node) -> String:
	var out := PackedStringArray()
	for label: Label in root.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			out.append(label.text)
	return "\n".join(out)


func test_jack_in_shows_three_daemons_and_installs_the_pick() -> void:
	var flow := await _flow()
	flow.start_job(15)
	assert_str(flow._reward.get_node("%Sub").text).is_equal("Install one Daemon for this Job, or skip.")
	var buttons := flow._reward._row.get_children()
	assert_int(buttons.size()).is_equal(3)
	var id: StringName = flow.engine.job.pending_data.options[1].daemon
	assert_str(buttons[1].accessibility_name).is_equal(DaemonCatalogue.def(id).name)
	(buttons[1] as Button).pressed.emit()
	assert_array(flow.engine.job.daemons).contains_exactly([id])
	assert_bool(flow._game.visible).is_true()


func test_the_clear_offer_explains_the_upgrade() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	var job := flow.engine.job
	job.script_plays = {Combos.PAIR: 3}
	flow._reward.show_pending(Rewards.server_clear(job), "", job)
	assert_str(flow._reward.get_node("%Sub").text).is_equal("Add one card, upgrade your Script, or skip.")
	var offer := flow._reward._row.get_child(2) as Button
	assert_str(offer.accessibility_name).is_equal("Upgrade Echo")
	assert_str(offer.accessibility_description).contains("Lv 1 to Lv 2").contains("10 Points × 2 Mult").contains("30 Points × 5 Mult").contains("most played")


func test_the_offer_before_the_market_asks_for_a_daemon() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	flow.engine.job.level_number = 2
	flow._reward.show_pending(Rewards.server_clear(flow.engine.job))
	assert_str(flow._reward.get_node("%Title").text).is_equal("SERVER CLEARED")
	assert_str(flow._reward.get_node("%Sub").text).is_equal("Install one Daemon, or skip.")


func test_the_market_sells_one_upgrade_and_says_so() -> void:
	var flow := await _market()
	var offer := _button(flow, "Upgrade Echo")
	assert_str(offer.accessibility_description).contains("5 Creds").contains("30 Points × 5 Mult")
	offer.pressed.emit()
	assert_dict(flow.engine.job.script_levels).is_equal({Combos.PAIR: 1})
	assert_int(flow.engine.job.creds).is_equal(15)
	assert_object(_button(flow, "Upgrade Echo")).is_null()
	assert_str(_labels(flow._relay.board)).contains("Echo is now Lv 2")


func test_the_market_upgrade_is_off_without_creds() -> void:
	var flow := await _market(3)
	assert_bool(_button(flow, "Upgrade Echo").disabled).is_true()
	assert_str(_button(flow, "Upgrade Echo").accessibility_description).contains("Need 2 more")


func test_the_market_names_the_upgrade_limit() -> void:
	var flow := await _market()
	flow.engine.job.script_levels = {Combos.PAIR: 3}
	flow._market()
	assert_object(_button(flow, "Upgrade Echo")).is_null()
	assert_str(_labels(flow._relay.board)).contains("3 upgrades is the maximum")


func test_the_board_shows_the_script_level() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	var job := flow.engine.job
	assert_str(HandPreview.new(job, job.level.main, TestFixtures.cards(["9H", "9C"])).title).is_equal("Echo")
	job.script_levels = {Combos.PAIR: 2}
	var preview := HandPreview.new(job, job.level.main, TestFixtures.cards(["9H", "9C"]))
	assert_str(preview.title).is_equal("Echo Lv 3")
	assert_str(preview.combo).is_equal("Echo")
	# A Script selected on the real board reaches the banner.
	for combo in Combos.TABLE.size():
		job.script_levels[combo] = 1
	flow._game._board.hand_cards()[0].activate()
	assert_str(flow._game._hand_name._hand_name.text).ends_with("Lv 2")
	assert_str(flow._game._shell.level_tag).is_equal("LV 2")
	job.script_levels.clear()
	flow._game.preview_scrape()
	assert_str(flow._game._shell.level_tag).is_empty()


func test_the_count_up_does_not_cover_the_selected_cards() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	var card := flow._game._board.hand_cards()[0]
	card.activate()
	await get_tree().create_timer(0.5).timeout
	assert_bool(flow._game._cascade.get_global_rect().intersects(card.get_global_rect())).is_false()


func test_the_library_counts_upgrades_in_base_scoring() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	flow.engine.job.script_levels = {Combos.PAIR: 1}
	flow.profile.recognized[Combos.PAIR] = true
	flow._game.guide_requested.emit()
	if not flow.profile.option("math"):
		flow._relay._options.math.pressed.emit()
	flow._relay._describe(Combos.PAIR)
	assert_str(flow._relay._details.text).contains("Base 30 points × 5 Mult")


func test_the_vault_cue_uses_the_upgraded_mult() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	var job := flow.engine.job
	job.level.rule = &"aegis_adaptive"
	job.level.used_combos[Combos.PAIR] = true
	job.script_levels = {Combos.PAIR: 1}
	assert_str(NetworkField._adaptive_cue(job, Combos.PAIR)).is_equal("ECHO   /   BASE MULT 5 -> 4")


func test_bigger_hands_get_a_longer_and_louder_count_up() -> void:
	assert_array([499, 500, 999, 1000, 1999, 2000].map(ScorePlayback.slam_tier)).contains_exactly([0, 1, 1, 2, 2, 3])
	var last := ScorePlayback.slam_seconds(false, 0.5)
	for tier in [1, 2, 3]:
		var seconds := ScorePlayback.slam_seconds(false, 0.5, tier)
		assert_float(seconds).is_greater(last)
		last = seconds
	assert_float(last).is_less(1.5)
	# A big hand against a bigger target still gets its moment.
	assert_float(ScorePlayback.slam_seconds(true, 0.1, 2)).is_greater(ScorePlayback.slam_seconds(true, 0.1))


func test_the_count_up_ends_on_the_real_number() -> void:
	var cascade := auto_free(load("res://src/ui/components/score_cascade.tscn").instantiate()) as ScoreCascade
	add_child(cascade)
	cascade.show_slam(1234, true, 2, true)
	assert_bool(cascade._stamp.visible).is_true()
	assert_str(cascade._stamp.text).is_equal("NEW BEST HAND")
	assert_str(cascade._slam.text).is_not_equal("1234 Power")
	await get_tree().create_timer(ScorePlayback.count_seconds(2) + 0.1).timeout
	assert_str(cascade._slam.text).is_equal("1234 Power")
	cascade.show_slam(80, false)
	assert_bool(cascade._stamp.visible).is_false()
	assert_str(cascade._slam.text).is_equal("80 Power")


func test_a_new_best_hand_needs_an_earlier_one_to_beat() -> void:
	assert_bool(ScorePlayback.is_new_best(700, 0)).is_false()
	assert_bool(ScorePlayback.is_new_best(700, 650)).is_true()
	assert_bool(ScorePlayback.is_new_best(650, 700)).is_false()
	# Small early hands beat each other all the time. Only a real hit is stamped.
	assert_bool(ScorePlayback.is_new_best(120, 80)).is_false()
