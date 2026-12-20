extends GdUnitTestSuite
## Hub → Level 1 on the Open Board → database reward → hub. Uses the real scenes and JobEngine.

const FLOW := "res://src/game/run_flow.tscn"


func _flow() -> RunFlow:
	var flow := auto_free(load(FLOW).instantiate()) as RunFlow
	flow.enable_rig = false
	add_child(flow)
	await get_tree().process_frame
	return flow


func test_the_slice_opens_on_the_hub() -> void:
	var flow := await _flow()
	assert_bool(flow.get_node("Hub").visible).is_true()
	assert_bool(flow.get_node("Game").visible).is_false()
	assert_bool((flow.get_node("Game") as GameplayScreen).use_sample).is_false()
	var new_job := flow.get_node("Hub/Center/Box/NewJob") as Button
	assert_str(new_job.text).is_equal("JACK IN")
	assert_str((flow.get_node("Hub/Center/Box/RunnerTag") as Label).text).is_equal("RUNNER // KESTREL")
	assert_str((flow.get_node("Hub/Center/Box/NextTarget") as Label).text).contains("Corner Ledger")
	new_job.pressed.emit()
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_str(flow.engine.job.level.level_name).is_equal("Corner Ledger")


func test_a_run_refills_the_hand_and_banks_score_against_the_target() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	assert_str(level.level_name).is_equal("Corner Ledger")
	assert_int(level.target_score).is_equal(300)
	assert_int(level.hand.size()).is_equal(8)
	assert_int(level.runs_left).is_equal(4)
	var board := flow.get_node("Game").get_node("%Board") as HandBoard
	var screen := flow.get_node("Game") as GameplayScreen
	board.set_selection([0])
	var shown: Array = screen.selected_instances()
	assert_int(shown.size()).is_equal(1)
	assert_object(shown[0]).is_same(level.find_play_card(board.uid_of(board.selected_cards()[0])))
	await screen.resolve_run()
	assert_int(level.runs_left).is_equal(3)
	assert_str((screen.get_node("%Actions/Run") as Button).text).is_equal(">> RUN            3/4")
	assert_str((screen.get_node("%Actions/Discard") as Button).text).is_equal("DISCARD           3/3")
	assert_int(level.score).is_greater(0)
	assert_int(level.score).is_less(level.target_score)
	assert_int(level.hand.size()).is_equal(8)
	assert_int(board.cards().size()).is_equal(8)
	assert_str((screen.get_node("%TerminalTarget/Draw") as Label).text).is_equal("DRAW %d" % level.draw_pile.size())
	assert_str((screen.get_node("%TerminalTarget/Discard") as Label).text).is_equal("DISC %d" % level.discard_pile.size())
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_bool(flow.get_node("Hub").visible).is_false()


func test_corner_ledger_starts_with_one_online_database_and_one_offline_probe() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	assert_int(level.databases.size()).is_equal(2)
	assert_int(level.live_databases().size()).is_equal(1)
	var screen := flow.get_node("Game") as GameplayScreen
	var online := 0
	var offline := 0
	for node_name in ["Database1", "Database2", "Database3"]:
		var node := screen.get_node("%NodeZone/" + node_name) as DatabaseNode
		if not node.visible or node.target_uid == 0:
			continue
		if node.is_offline():
			offline += 1
			assert_str(node.get_node("Name").text).is_equal("???")
			assert_str(node.get_node("Defense").text).is_equal("OFFLINE")
		else:
			online += 1
	assert_int(online).is_equal(1)
	assert_int(offline).is_equal(1)
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([0])
	await screen.resolve_run()
	assert_int(level.live_databases().size()).is_equal(2)
	assert_object(level.next_undiscovered()).is_null()
	var log := (screen.get_node("%TerminalTarget") as TerminalTarget).log_text()
	assert_str(log[log.size() - 1]).starts_with("PROBE // ")
	assert_str(log[log.size() - 1]).ends_with(" mapped.")
	offline = 0
	online = 0
	for node_name in ["Database1", "Database2"]:
		var node := screen.get_node("%NodeZone/" + node_name) as DatabaseNode
		if not node.visible:
			continue
		if node.is_offline():
			offline += 1
		else:
			online += 1
	assert_int(online).is_equal(2)
	assert_int(offline).is_equal(0)


func test_clearing_the_server_returns_to_the_hub_with_the_level_reward() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	level.score = level.target_score - 1
	var plays: Array = PlayFinder.best_plays(flow.engine.job, level.main, PlayFinder.subsets(level.hand))
	_select(flow.get_node("Game") as GameplayScreen, plays[0]["cards"])
	await (flow.get_node("Game") as GameplayScreen).resolve_run()
	assert_bool(level.cleared).is_true()
	assert_bool(flow.get_node("Hub").visible).is_true()
	assert_bool(flow.get_node("Game").visible).is_false()
	assert_str(_result_head(flow)).is_equal("ACCESS GRANTED")
	assert_str(_verdict(flow)).is_equal("SERVER CLEARED")
	var status := (flow.get_node("Hub/Center/Box/Status") as Label).text
	assert_str(status).starts_with("KESTREL:")
	assert_str(status).contains("Corner Ledger")
	assert_str(status).contains("+10 Creds")


func test_running_out_of_runs_returns_connection_lost() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	level.runs_left = 1
	var board := flow.get_node("Game").get_node("%Board") as HandBoard
	board.set_selection([0])
	await (flow.get_node("Game") as GameplayScreen).resolve_run()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.LOST)
	assert_int(level.hand.size()).is_equal(8)
	assert_bool(flow.get_node("Hub").visible).is_true()
	assert_str(_result_head(flow)).is_equal("CONNECTION LOST")
	assert_str(_verdict(flow)).is_equal("JOB LOST")
	var status := (flow.get_node("Hub/Center/Box/Status") as Label).text
	assert_str(status).starts_with("CORNER LEDGER:")
	assert_str(status).contains("%d / %d" % [level.score, level.target_score])


func test_a_discard_refills_the_hand_and_moves_the_piles() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	var board := flow.get_node("Game").get_node("%Board") as HandBoard
	var draw_before := level.draw_pile.size()
	var discard_before := level.discard_pile.size()
	assert_int(level.discards_left).is_equal(3)
	assert_int(draw_before).is_greater_equal(2)
	board.set_selection([0, 1])
	var spent: Array[int] = []
	for card in board.selected_cards():
		spent.append(board.uid_of(card))
	await (flow.get_node("Game") as GameplayScreen).resolve_discard()
	assert_int(spent.size()).is_equal(2)
	assert_int(level.discards_left).is_equal(2)
	assert_str((flow.get_node("Game").get_node("%Actions/Discard") as Button).text).is_equal("DISCARD           2/3")
	assert_str((flow.get_node("Game").get_node("%Actions/Run") as Button).text).is_equal(">> RUN            4/4")
	assert_int(level.hand.size()).is_equal(8)
	assert_int(board.cards().size()).is_equal(8)
	assert_int(level.draw_pile.size()).is_equal(draw_before - spent.size())
	assert_int(level.discard_pile.size()).is_equal(discard_before + spent.size())
	for uid in spent:
		assert_bool(_pile_has(level.hand, uid)).is_false()
		assert_bool(_pile_has(level.discard_pile, uid)).is_true()
	var dock := flow.get_node("Game").get_node("%DrawDock")
	assert_str((dock.get_node("Deck/Count") as Label).text).is_equal("[ %d ]" % level.draw_pile.size())
	assert_str((dock.get_node("Discard/Count") as Label).text).is_equal("[ %d ]" % level.discard_pile.size())
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_bool(flow.get_node("Hub").visible).is_false()


func test_breaching_the_open_database_offers_a_pick_that_joins_the_deck() -> void:
	var flow := await _breach_flow()
	if flow == null:
		return
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var play := _aim_open_breach(flow)
	if play.is_empty():
		return
	_select(screen, play["cards"])
	await screen.resolve_run()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	var offer: Array = flow.engine.job.pending_data["cards"]
	assert_int(offer.size()).is_equal(3)
	assert_bool(flow.get_node("Reward").visible).is_true()
	assert_bool(screen.get_node("%NodeZone/TargetRing").visible).is_false()
	var breached := screen.last_breach_name
	assert_str(breached).is_not_empty()
	assert_str((flow.get_node("Reward/Sub") as Label).text).starts_with(breached + " //")
	assert_str((screen.get_node("%MainServerHUD/Pair/ScoreValue") as Label).text).is_equal(str(level.score))
	var log := (screen.get_node("%TerminalTarget") as TerminalTarget).log_text()
	assert_bool(log.has("KESTREL // %s breached." % breached)).is_true()
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([0])
	var picked: CardInstance = offer[0]
	(flow.get_node("Reward") as RewardPickScreen)._choose(0)
	assert_int(flow.engine.job.deck.size()).is_equal(19)
	assert_bool(flow.engine.job.deck.has(picked)).is_true()
	assert_bool(level.discard_pile.has(picked)).is_true()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.LEVEL)
	assert_bool(flow.get_node("Reward").visible).is_false()
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_int(level.hand.size()).is_equal(8)


func test_a_breach_that_clears_offers_a_pick_then_pays_the_level_reward() -> void:
	var flow := await _breach_flow()
	if flow == null:
		return
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var play := _aim_open_breach(flow)
	if play.is_empty():
		return
	level.score = level.target_score - int(play["overflow"])
	_select(screen, play["cards"])
	await screen.resolve_run()
	assert_bool(level.cleared).is_false()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	assert_bool(flow.get_node("Reward").visible).is_true()
	assert_bool(flow.get_node("Hub").visible).is_false()
	var creds_at_offer := flow.engine.job.creds
	var picked: CardInstance = flow.engine.job.pending_data["cards"][0]
	(flow.get_node("Reward") as RewardPickScreen)._choose(0)
	var expected := level.base_reward + LevelTable.REWARD_PER_UNUSED_RUN * level.runs_left
	assert_bool(level.cleared).is_true()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.SHOP)
	assert_int(flow.engine.job.creds).is_equal(creds_at_offer + expected)
	assert_bool(flow.engine.job.deck.has(picked)).is_true()
	assert_bool(flow.get_node("Hub").visible).is_true()
	assert_bool(flow.get_node("Game").visible).is_false()
	assert_bool(flow.get_node("Reward").visible).is_false()
	assert_str(_result_head(flow)).is_equal("ACCESS GRANTED")
	var status := (flow.get_node("Hub/Center/Box/Status") as Label).text
	assert_str(status).contains("Corner Ledger")
	assert_str(status).contains("+%d Creds" % expected)


func test_skipping_the_reward_leaves_the_deck_and_resumes() -> void:
	var flow := await _breach_flow()
	if flow == null:
		return
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var play := _aim_open_breach(flow)
	if play.is_empty():
		return
	_select(screen, play["cards"])
	await screen.resolve_run()
	var offer: Array = flow.engine.job.pending_data["cards"]
	var deck_size := flow.engine.job.deck.size()
	var discard_size := level.discard_pile.size()
	assert_bool(flow.get_node("Reward").visible).is_true()
	var skip := flow.get_node("Reward/Skip") as Button
	assert_str(skip.text).is_equal("SKIP")
	skip.pressed.emit()
	assert_int(flow.engine.job.deck.size()).is_equal(deck_size)
	assert_int(level.discard_pile.size()).is_equal(discard_size)
	for card in offer:
		assert_bool(flow.engine.job.deck.has(card)).is_false()
		assert_bool(level.discard_pile.has(card)).is_false()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.LEVEL)
	assert_bool(flow.get_node("Reward").visible).is_false()
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_bool(flow.get_node("Hub").visible).is_false()
	assert_int(level.hand.size()).is_equal(8)


func test_a_bad_reward_index_keeps_the_offer_open() -> void:
	var flow := await _breach_flow()
	if flow == null:
		return
	var screen := flow.get_node("Game") as GameplayScreen
	var play := _aim_open_breach(flow)
	if play.is_empty():
		return
	_select(screen, play["cards"])
	await screen.resolve_run()
	var deck_size := flow.engine.job.deck.size()
	(flow.get_node("Reward") as RewardPickScreen)._choose(9)
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	assert_bool(flow.get_node("Reward").visible).is_true()
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_int(flow.engine.job.deck.size()).is_equal(deck_size)
	assert_int(flow.engine.job.pending_data["cards"].size()).is_equal(3)


func test_ice_firing_on_a_run_is_logged_in_the_corp_voice() -> void:
	var seed := -1
	for s in range(1, 80):
		var probe := JobEngine.create({"seed": s, "starter_deck": &"standard_issue", "unlock_all": false})
		probe.start()
		var next := probe.job.level.next_undiscovered()
		if next != null and not next.ice.is_empty():
			seed = s
			break
	assert_int(seed).override_failure_message("no seed whose Probe reveals a guarded Database").is_greater(0)
	if seed < 0:
		return
	var flow := await _flow()
	flow.start_job(seed, false)
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var board := screen.get_node("%Board") as HandBoard
	var guarded := level.next_undiscovered()
	board.set_selection([0])
	await screen.resolve_run()
	assert_bool(guarded.discovered).is_true()
	for node_name in ["Database1", "Database2"]:
		var node := screen.get_node("%NodeZone/" + node_name) as DatabaseNode
		if node.target_uid == guarded.uid:
			node.request_select()
	assert_bool(flow._relay.visible).is_true()
	flow._relay.closed.emit()
	assert_int(level.selected_target).is_equal(guarded.uid)
	board.set_selection([0])
	var ice: IceInstance = guarded.ice[0]
	var ice_name := ice.ice_name
	var sub := String(IceCatalogue.def(ice.ice_id)["subs"][0]["id"])
	await _finish_run(screen)
	var log := (screen.get_node("%TerminalTarget") as TerminalTarget).log_text()
	assert_bool(log.has("ICE // %s fires %s." % [ice_name, sub])).override_failure_message(str(log)).is_true()


func test_discard_counter_moves_before_the_hand_refills_including_a_reshuffle() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var board := screen.get_node("%Board") as HandBoard
	# Leave one card in the draw pile so the refill has to reshuffle the discard.
	var keep: CardInstance = level.draw_pile[0]
	for card in level.draw_pile:
		if card != keep:
			level.discard_pile.append(card)
	level.draw_pile.clear()
	level.draw_pile.append(keep)
	screen._refresh_draw_dock()
	board.set_selection([0, 1])
	screen.begin_live_discard()
	var saw_short_hand := false
	for _i in 30:
		await get_tree().process_frame
		if level.discards_left == 2 and board.cards().size() < 8:
			saw_short_hand = true
			assert_str((screen.get_node("%Actions/Discard") as Button).text).is_equal("DISCARD           2/3")
			break
	assert_bool(saw_short_hand).is_true()
	await _wait_until_idle(screen)
	assert_int(level.hand.size()).is_equal(8)
	assert_int(board.cards().size()).is_equal(8)
	assert_int(level.draw_pile.size() + level.discard_pile.size() + level.hand.size()).is_equal(18)
	var dock := screen.get_node("%DrawDock")
	assert_str((dock.get_node("Deck/Count") as Label).text).is_equal("[ %d ]" % level.draw_pile.size())
	assert_str((dock.get_node("Discard/Count") as Label).text).is_equal("[ %d ]" % level.discard_pile.size())
	assert_str((screen.get_node("%TerminalTarget/Draw") as Label).text).is_equal("DRAW %d" % level.draw_pile.size())
	assert_str((screen.get_node("%TerminalTarget/Discard") as Label).text).is_equal("DISC %d" % level.discard_pile.size())


func test_an_affordable_ice_opens_the_scrape_prompt_and_pay_nothing_keeps_it() -> void:
	var flow := await _scrape_flow()
	if flow == null:
		return
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var guarded := _guarded_database(level)
	var ice_before := guarded.ice.size()
	var runs_before := level.runs_left
	screen.begin_live_run()
	assert_bool(await _wait_for_scrape(screen)).override_failure_message("scrape prompt did not open").is_true()
	var prompt := screen.get_node("%PayScrapePrompt") as PayScrapePrompt
	assert_str((prompt.get_node("Slide/Header") as Label).text).is_equal("PAY SCRAPE?")
	assert_str((prompt.get_node("Slide/Row1/Name") as Label).text).is_equal(guarded.ice[0].ice_name)
	assert_str((prompt.get_node("Slide/Row1/Cost") as Label).text).is_equal("-%d" % guarded.ice[0].scrape_cost)
	var sub_ids: PackedStringArray = []
	for subroutine in guarded.ice[0].subs:
		sub_ids.append(String(subroutine.get("id", "")))
	assert_str((prompt.get_node("Slide/Row1/Sub") as Label).text).is_equal(" ".join(sub_ids))
	assert_bool((prompt.get_node("Slide/Row1/SubA") as CanvasItem).visible).is_false()
	assert_int((prompt.get_node("Slide/Row1/Check") as CheckBox).focus_mode).is_equal(Control.FOCUS_ALL)
	assert_str((prompt.get_node("Slide/RunsLeft") as Label).text).is_equal("RUNS LEFT %d" % runs_before)
	assert_str((screen.get_node("%Actions/Run") as Button).text).is_equal(">> RUN            %d/%d" % [level.runs_left, level.runs_total])
	assert_str((screen.get_node("%Actions/Discard") as Button).text).is_equal("DISCARD           %d/%d" % [level.discards_left, level.discards_total])
	assert_str((screen.get_node("%TerminalTarget/Draw") as Label).text).is_equal("DRAW %d" % level.draw_pile.size())
	assert_str((screen.get_node("%TerminalTarget/Discard") as Label).text).is_equal("DISC %d" % level.discard_pile.size())
	assert_int(level.runs_left).is_equal(runs_before)
	screen.confirm_scrape([] as Array[int])
	await _wait_until_idle(screen)
	assert_bool(guarded.consumed).is_false()
	assert_int(guarded.ice.size()).is_equal(ice_before)
	assert_int(level.runs_left).is_equal(runs_before - 1)
	assert_str((screen.get_node("%Actions/Run") as Button).text).is_equal(">> RUN            %d/%d" % [level.runs_left, level.runs_total])
	assert_int(level.hand.size()).is_equal(8)


func test_scrape_rows_toggle_from_the_keyboard_and_escape_pays_nothing() -> void:
	var flow := await _scrape_flow()
	if flow == null:
		return
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var guarded := _guarded_database(level)
	var ice_before := guarded.ice.size()
	screen.begin_live_run()
	assert_bool(await _wait_for_scrape(screen)).is_true()
	var prompt := screen.get_node("%PayScrapePrompt") as PayScrapePrompt
	var right := InputEventAction.new()
	right.action = &"ui_right"
	right.pressed = true
	prompt._input(right)
	var check := prompt.get_node("Slide/Row1/Check") as CheckBox
	assert_bool(check.has_focus()).is_true()
	var space := InputEventKey.new()
	space.pressed = true
	space.keycode = KEY_SPACE
	prompt._input(space)
	assert_bool(check.button_pressed).is_true()
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	prompt._input(cancel)
	await _wait_until_idle(screen)
	assert_int(guarded.ice.size()).is_equal(ice_before)
	assert_bool(screen.scrape_is_open()).is_false()


func test_target_stays_put_during_the_refill_beat() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([0])
	await _finish_run(screen)
	var open := _open_database(level)
	assert_object(open).is_not_null()
	if open == null:
		return
	board.set_selection([0])
	var before := level.selected_target
	screen.begin_live_run()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(screen.action_busy()).is_true()
	screen._select_target(open.uid)
	assert_int(level.selected_target).is_equal(before)
	await _wait_until_idle(screen)


func test_crowbar_changes_the_scrape_hint_cost() -> void:
	var flow := await _scrape_flow()
	if flow == null:
		return
	var job := flow.engine.job
	var screen := flow.get_node("Game") as GameplayScreen
	var guarded := _guarded_database(job.level)
	job.daemons.append(&"crowbar")
	screen.preview_scrape()
	var shown := (screen.get_node("%TerminalTarget/Scrape") as Label).text
	var cost := ScrapeRules.ice_cost(job, guarded.ice[0])
	assert_int(cost).is_less(guarded.ice[0].scrape_cost)
	assert_str(shown).contains(str(cost))
	assert_str(shown).contains("PAY?")


func test_an_uncleared_summary_is_not_labeled_job_lost() -> void:
	var hub := auto_free(load("res://src/ui/screens/hub_screen.tscn").instantiate()) as HubScreen
	add_child(hub)
	await get_tree().process_frame
	hub.show_result({
		"cleared": false, "job_won": false, "job_lost": false,
		"name": "Corner Ledger", "score": 40, "target": 300, "reward": 0,
	})
	var verdict := hub.get_node("%Verdict") as Label
	assert_bool(verdict.visible).is_false()
	assert_str(verdict.text).is_not_equal("JOB LOST")


func test_paying_scrape_destroys_that_ice_after_the_prompt() -> void:
	var flow := await _scrape_flow()
	if flow == null:
		return
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var guarded := _guarded_database(level)
	var paid_uid: int = guarded.ice[0].uid
	screen.begin_live_run()
	assert_bool(await _wait_for_scrape(screen)).is_true()
	screen.confirm_scrape([0] as Array[int])
	await _wait_until_idle(screen)
	assert_object(guarded.find_ice(paid_uid)).is_null()
	assert_int(level.runs_left).is_equal(2)
	assert_int(level.hand.size()).is_equal(8)


func test_clicking_the_main_server_bar_selects_it() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var open := _open_database(level)
	if open == null:
		# Probe first so a database can be selected, then come back to the Main Server.
		var board := screen.get_node("%Board") as HandBoard
		board.set_selection([0])
		await _finish_run(screen)
		open = _open_database(level)
	assert_object(open).is_not_null()
	if open == null:
		return
	for node_name in ["Database1", "Database2"]:
		var node := screen.get_node("%NodeZone/" + node_name) as DatabaseNode
		if node.target_uid == open.uid:
			node.request_select()
	assert_int(level.selected_target).is_equal(open.uid)
	var hud := screen.get_node("%MainServerHUD") as MainServerHUD
	assert_str((hud.get_node("SelectCue") as Label).text).is_equal("SELECT SERVER")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(hud.get_node("Hit") as Control).gui_input.emit(click)
	assert_int(level.selected_target).is_equal(TargetNode.MAIN_ID)
	assert_str((hud.get_node("SelectCue") as Label).text).is_equal("TARGETED")
	assert_bool((hud.get_node("TargetBar") as CanvasItem).visible).is_true()
	assert_str((hud.get_node("StatusLine") as Label).text).starts_with("STATUS // TARGETED")


func test_reduced_motion_skips_the_refill_delay() -> void:
	var previous := Juice.reduced_motion
	Juice.reduced_motion = false
	var motion_ms := await _discard_elapsed_ms()
	Juice.reduced_motion = true
	var reduced_ms := await _discard_elapsed_ms()
	Juice.reduced_motion = previous
	assert_int(motion_ms).override_failure_message("motion discard %d ms" % motion_ms).is_greater_equal(280)
	assert_int(reduced_ms).override_failure_message("reduced discard %d ms, motion %d ms" % [reduced_ms, motion_ms]).is_less(motion_ms - 150)


func _discard_elapsed_ms() -> int:
	var flow := await _flow()
	flow.start_job(1, false)
	var screen := flow.get_node("Game") as GameplayScreen
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([0])
	var started := Time.get_ticks_msec()
	await screen.resolve_discard()
	return Time.get_ticks_msec() - started


func _result_head(flow: RunFlow) -> String:
	var head := flow.get_node("Hub/Center/Box/ResultHead") as Label
	assert_bool(head.visible).is_true()
	return head.text


func _verdict(flow: RunFlow) -> String:
	var verdict := flow.get_node("Hub/Center/Box/Verdict") as Label
	assert_bool(verdict.visible).is_true()
	return verdict.text


func _finish_run(screen: GameplayScreen) -> void:
	screen.begin_live_run()
	if await _wait_for_scrape(screen):
		screen.confirm_scrape([] as Array[int])
	await _wait_until_idle(screen)


func _wait_until_idle(screen: GameplayScreen) -> void:
	# The action coroutine sets busy before its first await. Two frames is enough to observe that,
	# and a run that already finished is idle rather than stuck.
	await get_tree().process_frame
	await get_tree().process_frame
	var deadline := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < deadline:
		if not screen.action_busy():
			return
		await get_tree().process_frame
	fail("run or discard did not finish")


func _wait_for_scrape(screen: GameplayScreen) -> bool:
	var deadline := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if screen.scrape_is_open():
			return true
		if not screen.action_busy() and not screen.scrape_is_open():
			return false
	return screen.scrape_is_open()


func _guarded_database(level: LevelState) -> TargetNode:
	for db in level.databases:
		if db.discovered and not db.ice.is_empty() and not db.consumed:
			return db
	return null


var _cached_scrape_seed := 0


func _scrape_flow() -> RunFlow:
	var seed := _seed_that_can_scrape()
	if seed < 0:
		return null
	var flow := await _flow()
	flow.start_job(seed, false)
	var level := flow.engine.job.level
	var screen := flow.get_node("Game") as GameplayScreen
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([0])
	await _finish_run(screen)
	var guarded := _guarded_database(level)
	assert_object(guarded).override_failure_message("scrape seed lost its guarded database").is_not_null()
	if guarded == null:
		return null
	for node_name in ["Database1", "Database2"]:
		var node := screen.get_node("%NodeZone/" + node_name) as DatabaseNode
		if node.target_uid == guarded.uid:
			node.request_select()
	assert_bool(flow._relay.visible).is_true()
	assert_int(level.runs_left).is_equal(3)
	flow._relay.closed.emit()
	var cards := _cards_that_afford(flow.engine.job, guarded)
	assert_bool(cards.is_empty()).override_failure_message("scrape seed hand cannot cover the scrape cost").is_false()
	if cards.is_empty():
		return null
	_select(screen, cards)
	return flow


## A hand that can pay the scrape, and whose pay-nothing result does not breach or clear.
## A breach consumes the Database and takes its ICE with it, which would hide whether paying nothing kept the ICE.
func _cards_that_afford(job: JobState, db: TargetNode) -> Array:
	var cost: int = db.ice[0].scrape_cost
	for subset in PlayFinder.subsets(job.level.hand):
		var cards: Array = subset["cards"]
		var built := PreviewBuilder.build(job, db.uid, PlayFinder.uids(cards))
		if not bool(built.get("valid", false)):
			continue
		var comp: RunComputation = built["computation"]
		if comp.severed or comp.hand_score < cost:
			continue
		var held: Settlement = PreviewBuilder.option_for(built, []).get("settlement")
		if held == null or held.breach:
			continue
		if job.level.score + held.main_gain >= job.level.target_score:
			continue
		return cards
	return []


func _seed_that_can_scrape() -> int:
	if _cached_scrape_seed > 0:
		return _cached_scrape_seed
	for seed in range(1, 80):
		var engine := JobEngine.create({"seed": seed, "starter_deck": &"standard_issue", "unlock_all": false})
		engine.start()
		var level := engine.job.level
		var next := level.next_undiscovered()
		if next == null or next.ice.is_empty():
			continue
		# Spend the probe run the same way the test does, then look for a hand that covers the scrape.
		engine.apply(Commands.run(TargetNode.MAIN_ID, [level.hand[0].uid]))
		if engine.job.phase == JobState.Phase.AWAITING_PAYMENT:
			engine.apply(Commands.pay_scrape([]))
		if engine.job.phase != JobState.Phase.LEVEL or not next.discovered:
			continue
		if not _cards_that_afford(engine.job, next).is_empty():
			_cached_scrape_seed = seed
			return seed
	fail("no seed in 1..79 whose revealed Database can be scraped")
	return -1


func _select(screen: GameplayScreen, cards: Array) -> void:
	var board := screen.get_node("%Board") as HandBoard
	var wanted := {}
	for card in cards:
		wanted[(card as CardInstance).uid] = true
	var indices: Array[int] = []
	var views := board.cards()
	for i in views.size():
		if wanted.has(board.uid_of(views[i])):
			indices.append(i)
	board.set_selection(indices)


var _cached_breach_seed := 0


func _breach_flow() -> RunFlow:
	var seed := _seed_that_breaches_now()
	if seed < 0:
		return null
	var flow := await _flow()
	flow.start_job(seed, false)
	return flow


func _aim_open_breach(flow: RunFlow) -> Dictionary:
	var level := flow.engine.job.level
	var db := _open_database(level)
	assert_object(db).override_failure_message("breach seed has no open database").is_not_null()
	if db == null:
		return {}
	var screen := flow.get_node("Game") as GameplayScreen
	for node_name in ["Database1", "Database2"]:
		var node := screen.get_node("%NodeZone/" + node_name) as DatabaseNode
		if node.target_uid == db.uid:
			node.request_select()
	var plays: Array = PlayFinder.best_plays(flow.engine.job, db, PlayFinder.subsets(level.hand))
	assert_bool(plays.is_empty()).override_failure_message("breach seed has no play").is_false()
	if plays.is_empty():
		return {}
	var comp: RunComputation = plays[0]["comp"]
	var overflow := comp.hand_score - db.defense
	assert_bool(comp.severed).override_failure_message("breach seed best play is severed").is_false()
	assert_int(comp.hand_score).override_failure_message("breach seed does not beat database defense").is_greater_equal(db.defense)
	assert_int(overflow).override_failure_message("breach seed would clear before the pick").is_less(level.target_score)
	if comp.severed or comp.hand_score < db.defense or overflow >= level.target_score:
		return {}
	return {"cards": plays[0]["cards"], "overflow": overflow}


func _open_database(level: LevelState) -> TargetNode:
	for db in level.databases:
		if db.discovered and db.ice.is_empty() and not db.consumed:
			return db
	return null


func _pile_has(pile: Array, uid: int) -> bool:
	for card in pile:
		if (card as CardInstance).uid == uid:
			return true
	return false


func _seed_that_breaches_now() -> int:
	if _cached_breach_seed > 0:
		return _cached_breach_seed
	for seed in range(1, 80):
		var engine := JobEngine.create({"seed": seed, "starter_deck": &"standard_issue", "unlock_all": false})
		engine.start()
		var level := engine.job.level
		var db := _open_database(level)
		if db == null:
			continue
		var plays: Array = PlayFinder.best_plays(engine.job, db, PlayFinder.subsets(level.hand))
		if plays.is_empty():
			continue
		var comp: RunComputation = plays[0]["comp"]
		var overflow := comp.hand_score - db.defense
		if not comp.severed and comp.hand_score >= db.defense and overflow < level.target_score:
			_cached_breach_seed = seed
			return seed
	fail("no open-database breach seed in 1..79; refusing to fall back")
	return -1


func test_relay_carries_the_job_to_the_boss_and_banks_the_win() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var job := flow.engine.job
	for index in range(1, 5):
		var level := job.level
		assert_int(level.index).is_equal(index)
		if index > 1:
			assert_bool(flow._relay.visible).is_true()
			assert_int(level.runs_left).is_equal(4)
			assert_bool(level.main.ice.is_empty()).is_false()
			flow._relay.closed.emit()
			assert_bool(flow._game.visible).is_true()
			assert_int(job.daemons.size()).is_equal(1)
		# Isolate scene transitions. Core tests cover unmodified thresholds.
		level.score = level.target_score - 1
		var plays := PlayFinder.best_plays(job, level.main, PlayFinder.subsets(level.hand))
		_select(flow._game, plays[0].cards)
		flow._game.begin_live_run()
		for frame in 500:
			if flow._game.scrape_is_open():
				var comp: RunComputation = job.pending_run.computation
				assert_int(flow._game._settlement_for_rows([]).net).is_equal(comp.hand_score)
				flow._game.confirm_scrape([])
			if flow._hub.visible:
				break
			await get_tree().process_frame
		assert_bool(flow._hub.visible).is_true()
		if index < 4:
			flow._hub.new_job_pressed.emit()
			if index == 1:
				flow._relay.transaction.emit(Commands.buy_daemon(0))
			flow._relay.transaction.emit(Commands.next_level())
	assert_str(_verdict(flow)).is_equal("JOB WON")
	assert_int(flow._best).is_greater(0)
	assert_bool(flow._extract.visible).is_false()


func test_extraction_ends_the_job_and_fresh_start_keeps_only_the_record() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	level.score = level.target_score - 1
	_select(flow._game, [level.hand[0]])
	await flow._game.resolve_run()
	flow._extract.pressed.emit()
	assert_str(_verdict(flow)).is_equal("EXTRACTED")
	assert_int(flow._best).is_equal(10)
	flow._hub.new_job_pressed.emit()
	assert_int(flow.engine.job.level.index).is_equal(1)
	assert_int(flow._haul).is_equal(0)
	assert_int(flow._best).is_equal(10)


func test_ice_report_resolves_seeded_parameters() -> void:
	assert_str(TooltipContent.routine({"id": &"SUIT_LOCK", "suit": 1}, 950)).contains("Ghost")
	assert_str(TooltipContent.routine({"id": &"SEVER", "pct": 30}, 950)).contains("285")
	assert_str(TooltipContent.routine({"id": &"SHRED", "x": 8}, 950)).contains("8 points")
	assert_str(TooltipContent.routine({"id": &"SIPHON", "n": 3}, 950)).contains("3 Creds")


func test_salvage_is_visible_and_single_use() -> void:
	var flow := await _flow()
	flow.start_job(1, false)
	var level := flow.engine.job.level
	var card := CardInstance.parse("AS", flow.engine.job.new_uid())
	card.salvage = true
	level.salvage.append(card)
	await flow._game._sync_hand_views()
	_select(flow._game, [card])
	assert_bool(flow._game._pad.discard_button.disabled).is_true()
	await flow._game.resolve_run()
	assert_bool(level.salvage.is_empty()).is_true()
	assert_int(flow._game._board.cards().size()).is_equal(8)


func test_script_guide_preserves_selection_and_qualitative_signal() -> void:
	var flow := await _flow()
	flow.start_job(1780000004, false)
	var game := flow._game
	var hand := flow.engine.job.level.hand
	_select(game, [hand[0], hand[1], hand[2], hand[4], hand[6]])
	assert_str(game._terminal._output.text).is_equal("Critical")
	assert_bool(game._terminal._base_chip.visible).is_false()
	game._guide.pressed.emit()
	assert_bool(flow._relay.visible).is_true()
	flow._relay.closed.emit()
	assert_int(game._board.selected_cards().size()).is_equal(5)
	assert_str(game._terminal._output.text).is_equal("Critical")


func test_standard_issue_can_bank_a_full_job_at_live_targets() -> void:
	var flow := await _flow()
	flow.start_job(34, false)
	var job := flow.engine.job
	var buyer := GreedyBot.new()
	for index in range(1, 5):
		var level := job.level
		assert_int(level.index).is_equal(index)
		if index > 1:
			flow._relay.closed.emit()
		for attempt in 4:
			var plays := PlayFinder.best_plays(job, level.main, PlayFinder.subsets(level.hand, true))
			_select(flow._game, plays[0].cards)
			await _finish_run(flow._game)
			if flow._hub.visible:
				break
		assert_int(level.score).is_greater_equal(level.target_score)
		assert_bool(flow._hub.visible).is_true()
		if job.phase == JobState.Phase.SHOP:
			flow._hub.new_job_pressed.emit()
			for action in 4:
				flow._relay.transaction.emit(buyer.shop_turn(flow.engine))
				if job.phase != JobState.Phase.SHOP:
					break
	assert_str(_verdict(flow)).is_equal("JOB WON")
	assert_int(flow._best).is_greater(0)
	assert_int(flow._interrupts).is_greater(0)
	var replay := JobEngine.replay({"seed": 34, "protocols": true, "unlock_all": false}, job.action_log)
	assert_int(replay.digest()).is_equal(flow.engine.digest())


func test_trace_contract_can_bank_at_natural_targets() -> void:
	var flow := await _flow()
	flow.enable_rig = true
	flow.start_job(15)
	var job := flow.engine.job
	var buyer := GreedyBot.new()
	for index in range(1, 5):
		var level := job.level
		assert_int(level.index).is_equal(index)
		if index > 1:
			flow._relay.closed.emit()
		for attempt in 6:
			var plays := PlayFinder.best_plays(job, level.main, PlayFinder.subsets(level.hand, true))
			_select(flow._game, plays[0].cards)
			await _finish_run(flow._game)
			if flow._hub.visible:
				break
		assert_int(level.score).is_greater_equal(level.target_score)
		assert_bool(flow._hub.visible).is_true()
		if index < LevelTable.FINAL_LEVEL:
			assert_int(job.phase).is_equal(JobState.Phase.ROUTE)
			flow._hub.new_job_pressed.emit()
			assert_bool(flow._map.visible).is_true()
			var trace := job.trace
			var wallet := job.creds
			if index == 1:
				# Keep the original seed 15 deck and purchases by declining the cache cards.
				flow._map._options[1].pressed.emit()
				flow._map._confirm.pressed.emit()
				assert_int(job.trace).is_equal(trace + 5)
				flow._reward._skip.pressed.emit()
			else:
				flow._map._confirm.pressed.emit()
				assert_int(job.trace).is_equal(maxi(trace - 15, 0))
			assert_int(job.creds).is_equal(wallet)
			assert_int(job.phase).is_equal(JobState.Phase.SHOP)
			for action in 10:
				flow._relay.transaction.emit(buyer.shop_turn(flow.engine))
				if job.phase != JobState.Phase.SHOP:
					break
	assert_str(_verdict(flow)).is_equal("JOB WON")
	assert_int(flow._best).is_greater(0)
	assert_int(flow._interrupts).is_greater(0)
	assert_int(job.trace).is_less(100)
	assert_bool(job.hardware.has("filter")).is_true()
	assert_array(job.route_history).contains_exactly(["cache", "ghost", "ghost"])
	assert_int(JobEngine.replay(flow.engine.config, job.action_log).digest()).is_equal(flow.engine.digest())
