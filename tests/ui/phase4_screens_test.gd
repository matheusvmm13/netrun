extends GdUnitTestSuite
## Phase 4 on screen: the stakes panel, the saved best Payout and seed entry.

const SAVE := "user://phase4_test.cfg"


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	return flow


func _clear(flow: RunFlow) -> void:
	var level := flow.engine.job.level
	level.score = level.target_score - 1
	var events := flow.engine.apply(Commands.run(TargetNode.MAIN_ID, [level.hand[0].uid]))
	flow.engine.apply(Commands.pick_data(-1))
	flow._finish(GameEvents.level_summary(events, level))


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)


func test_hub_shows_what_each_choice_secures_and_risks() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 15)
	_clear(flow)
	var job := flow.engine.job
	var secured := Extraction.payout(job)
	assert_bool(flow._stakes.visible).is_true()
	assert_bool(flow._seed_entry.visible).is_false()
	assert_str(flow._extract.text).contains(str(secured))
	assert_str(flow._stakes._leave.text).contains("Secure %d Payout" % secured)
	var deeper := flow._stakes._deeper.text
	assert_str(deeper).contains("The clear reward is worth %d Payout or more" % Extraction.next_gain(job))
	assert_str(deeper).contains("Trace %d / 100 now, then +%d each Run" % [job.trace, RigRules.base_trace(job, 2)])
	assert_str(deeper).contains("Creds you spend or lose")
	assert_str(deeper).contains("lose all %d" % secured)
	assert_str(deeper).not_contains("Market")
	flow._cash_out()
	assert_int(flow._best).is_equal(secured)
	assert_bool(flow._stakes.visible).is_false()
	assert_bool(flow._seed_entry.visible).is_true()


func test_best_payout_survives_a_restart_and_only_goes_up() -> void:
	var profile := DiscoveryProfile.new(SAVE)
	assert_int(profile.best_payout()).is_equal(0)
	profile.record_payout(40)
	profile.record_payout(12)
	assert_int(DiscoveryProfile.new(SAVE).best_payout()).is_equal(40)


func test_a_typed_seed_starts_that_job_and_letters_are_dropped() -> void:
	var flow := await _flow()
	flow._seed_entry.text = "1a5"
	flow._seed_entry.text_changed.emit("1a5")
	assert_str(flow._seed_entry.text).is_equal("15")
	flow._seed_entry.text = ""
	flow._seed_entry.insert_text_at_caret("SEED 1766566000")
	flow._seed_entry.text_changed.emit(flow._seed_entry.text)
	assert_str(flow._seed_entry.text).is_equal("1766566000")
	flow._seed_entry.text = "15"
	flow._enter()
	assert_int(flow.engine.job.seed_value).is_equal(15)
	flow._show_hub()
	assert_str(flow._seed_entry.text).is_empty()
	flow._enter()
	assert_int(flow.engine.job.seed_value).is_greater(1000000)
