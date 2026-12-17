extends GdUnitTestSuite
## Hub → Level 1 on the Open Board → database reward → hub. Uses the real scenes and JobEngine.

const FLOW := "res://src/game/run_flow.tscn"


func _flow() -> RunFlow:
	var flow := auto_free(load(FLOW).instantiate()) as RunFlow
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
	flow.start_job(1)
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
	assert_int(level.score).is_greater(0)
	assert_int(level.score).is_less(level.target_score)
	assert_int(level.hand.size()).is_equal(8)
	assert_int(board.cards().size()).is_equal(8)
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_bool(flow.get_node("Hub").visible).is_false()


func test_corner_ledger_starts_with_one_online_database_and_one_offline_probe() -> void:
	var flow := await _flow()
	flow.start_job(1)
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
	flow.start_job(1)
	var level := flow.engine.job.level
	level.score = level.target_score - 1
	var plays: Array = PlayFinder.best_plays(flow.engine.job, level.main, PlayFinder.subsets(level.hand))
	_select(flow.get_node("Game") as GameplayScreen, plays[0]["cards"])
	await (flow.get_node("Game") as GameplayScreen).resolve_run()
	assert_bool(level.cleared).is_true()
	assert_bool(flow.get_node("Hub").visible).is_true()
	assert_bool(flow.get_node("Game").visible).is_false()
	assert_str(_result_head(flow)).is_equal("ACCESS GRANTED")
	var status := (flow.get_node("Hub/Center/Box/Status") as Label).text
	assert_str(status).starts_with("KESTREL:")
	assert_str(status).contains("Corner Ledger")
	assert_str(status).contains("+10 Creds")


func test_running_out_of_runs_returns_connection_lost() -> void:
	var flow := await _flow()
	flow.start_job(1)
	var level := flow.engine.job.level
	level.runs_left = 1
	var board := flow.get_node("Game").get_node("%Board") as HandBoard
	board.set_selection([0])
	await (flow.get_node("Game") as GameplayScreen).resolve_run()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.LOST)
	assert_bool(flow.get_node("Hub").visible).is_true()
	assert_str(_result_head(flow)).is_equal("CONNECTION LOST")
	var status := (flow.get_node("Hub/Center/Box/Status") as Label).text
	assert_str(status).starts_with("CORNER LEDGER:")
	assert_str(status).contains("%d / %d" % [level.score, level.target_score])


func test_a_discard_refills_the_hand_and_moves_the_piles() -> void:
	var flow := await _flow()
	flow.start_job(1)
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
	flow.start_job(seed)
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
	assert_int(level.selected_target).is_equal(guarded.uid)
	board.set_selection([0])
	await screen.resolve_run()
	var ice: IceInstance = guarded.ice[0]
	var sub := String(IceCatalogue.def(ice.ice_id)["subs"][0]["id"])
	var log := (screen.get_node("%TerminalTarget") as TerminalTarget).log_text()
	assert_bool(log.has("ICE // %s fires %s." % [ice.ice_name, sub])).override_failure_message(str(log)).is_true()


func _result_head(flow: RunFlow) -> String:
	var head := flow.get_node("Hub/Center/Box/ResultHead") as Label
	assert_bool(head.visible).is_true()
	return head.text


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
	flow.start_job(seed)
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
