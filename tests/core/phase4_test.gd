extends GdUnitTestSuite
## Phase 4: what a Payout is worth, and the numbers the hub shows (demo route version 8).


func _engine(version := NetworkRoutes.VERSION) -> JobEngine:
	var eng := JobEngine.create({"seed": 15, "protocols": true, "rig": true, "routes": true, "route_version": version,
		"unlock_all": false, "starter_deck": &"standard_issue"})
	eng.start()
	eng.apply(Commands.pick_data(-1))
	return eng


## Clears the current Server on its last Run, so no spare-Run bonus applies.
func _clear(eng: JobEngine) -> void:
	var level := eng.job.level
	level.main.ice.clear()
	level.runs_left = 1
	level.score = level.target_score - 1
	eng.apply(Commands.run(TargetNode.MAIN_ID, [level.hand[0].uid]))
	if eng.job.phase == JobState.Phase.AWAITING_DATA:
		eng.apply(Commands.pick_data(-1))


func _deeper(eng: JobEngine) -> void:
	eng.apply(Commands.go_deeper())
	if eng.job.phase == JobState.Phase.SHOP:
		eng.apply(Commands.next_level())


func test_unspent_creds_add_to_the_payout() -> void:
	var eng := _engine()
	_clear(eng)
	assert_int(Extraction.payout(eng.job)).is_equal(eng.job.clear_rewards + eng.job.creds)
	var before := Extraction.payout(eng.job)
	eng.job.creds -= 3
	assert_int(Extraction.payout(eng.job)).is_equal(before - 3)


func test_the_gain_shown_is_what_a_clear_adds() -> void:
	var eng := _engine()
	_clear(eng)
	for server in [2, 3, 4]:
		var before := Extraction.payout(eng.job)
		var shown := Extraction.next_gain(eng.job)
		_deeper(eng)
		assert_int(eng.job.level.index).is_equal(server)
		_clear(eng)
		assert_int(Extraction.payout(eng.job)).is_equal(before + shown)
	assert_int(eng.job.phase).is_equal(JobState.Phase.WON)


func test_central_vault_pays_more_only_under_the_new_rules() -> void:
	assert_int(Extraction.base_reward(_engine().job, 4)).is_equal(14)
	var old := _engine(7)
	assert_int(Extraction.base_reward(old.job, 4)).is_equal(8)
	_clear(old)
	assert_int(Extraction.payout(old.job)).is_equal(old.job.clear_rewards)


func test_the_reward_shown_holds_when_creds_are_lost_on_the_way() -> void:
	var eng := _engine()
	_clear(eng)
	var before := Extraction.payout(eng.job)
	var shown := Extraction.next_gain(eng.job)
	_deeper(eng)
	eng.job.creds -= 3
	_clear(eng)
	assert_int(Extraction.payout(eng.job)).is_equal(before + shown - 3)


func test_replay_keeps_the_payout() -> void:
	var eng := _engine()
	var level := eng.job.level
	eng.apply(Commands.run(TargetNode.MAIN_ID, [level.hand[0].uid]))
	var replay := JobEngine.replay(eng.config, eng.job.action_log)
	assert_int(replay.digest()).is_equal(eng.digest())
	replay.job.clear_rewards += 1
	assert_int(replay.digest()).is_not_equal(eng.digest())
