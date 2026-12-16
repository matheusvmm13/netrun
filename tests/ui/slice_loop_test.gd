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
	assert_str(new_job.text).is_equal("NEW JOB")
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
	var board := flow.get_node("Game/Board") as HandBoard
	board.set_selection([0])
	await (flow.get_node("Game") as GameplayScreen).resolve_run()
	assert_int(level.runs_left).is_equal(3)
	assert_int(level.score).is_greater(0)
	assert_int(level.score).is_less(level.target_score)
	assert_int(level.hand.size()).is_equal(8)
	assert_int(board.cards().size()).is_equal(8)
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_bool(flow.get_node("Hub").visible).is_false()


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
	var status := (flow.get_node("Hub/Center/Box/Status") as Label).text
	assert_str(status).contains("ACCESS GRANTED")
	assert_str(status).contains("Corner Ledger")
	assert_str(status).contains("+10 Creds")


func test_running_out_of_runs_returns_connection_lost() -> void:
	var flow := await _flow()
	flow.start_job(1)
	var level := flow.engine.job.level
	level.runs_left = 1
	var board := flow.get_node("Game/Board") as HandBoard
	board.set_selection([0])
	await (flow.get_node("Game") as GameplayScreen).resolve_run()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.LOST)
	assert_bool(flow.get_node("Hub").visible).is_true()
	var status := (flow.get_node("Hub/Center/Box/Status") as Label).text
	assert_str(status).contains("CONNECTION LOST")
	assert_str(status).contains("%d / %d" % [level.score, level.target_score])


func test_breaching_the_open_database_offers_a_pick_that_joins_the_deck() -> void:
	var seed := _seed_that_breaches_now()
	var flow := await _flow()
	flow.start_job(seed)
	var level := flow.engine.job.level
	var db := _open_database(level)
	var screen := flow.get_node("Game") as GameplayScreen
	for node_name in ["Database1", "Database2"]:
		var node := screen.get_node("NodeZone/" + node_name) as DatabaseNode
		if node.target_uid == db.uid:
			node.request_select()
	var plays: Array = PlayFinder.best_plays(flow.engine.job, db, PlayFinder.subsets(level.hand))
	_select(screen, plays[0]["cards"])
	await screen.resolve_run()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	var offer: Array = flow.engine.job.pending_data["cards"]
	assert_int(offer.size()).is_equal(3)
	assert_bool(flow.get_node("Reward").visible).is_true()
	var picked: CardInstance = offer[0]
	(flow.get_node("Reward") as RewardPickScreen)._choose(0)
	assert_int(flow.engine.job.deck.size()).is_equal(19)
	assert_bool(flow.engine.job.deck.has(picked)).is_true()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.LEVEL)
	assert_bool(flow.get_node("Reward").visible).is_false()
	assert_bool(flow.get_node("Game").visible).is_true()
	assert_int(level.hand.size()).is_equal(8)


func _select(screen: GameplayScreen, cards: Array) -> void:
	var board := screen.get_node("Board") as HandBoard
	var wanted := {}
	for card in cards:
		wanted[(card as CardInstance).uid] = true
	var indices: Array[int] = []
	var views := board.cards()
	for i in views.size():
		if wanted.has(board.uid_of(views[i])):
			indices.append(i)
	board.set_selection(indices)


func _open_database(level: LevelState) -> TargetNode:
	for db in level.databases:
		if db.ice.is_empty() and not db.consumed:
			return db
	return null


func _seed_that_breaches_now() -> int:
	for seed in range(1, 80):
		var engine := JobEngine.create({"seed": seed, "starter_deck": &"standard_issue", "unlock_all": false})
		engine.start()
		var db := _open_database(engine.job.level)
		if db == null:
			continue
		var plays: Array = PlayFinder.best_plays(engine.job, db, PlayFinder.subsets(engine.job.level.hand))
		if plays.is_empty():
			continue
		var comp: RunComputation = plays[0]["comp"]
		var overflow := comp.hand_score - db.defense
		if not comp.severed and comp.hand_score >= db.defense and overflow < engine.job.level.target_score:
			return seed
	return 1
