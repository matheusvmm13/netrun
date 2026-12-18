extends GdUnitTestSuite

func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.start_job(1780000004)
	return flow


func test_library_saves_only_completed_scripts_and_keeps_replay_stable() -> void:
	var flow := await _flow()
	var game := flow._game
	var job := flow.engine.job
	var path := "user://test_library_%d.cfg" % get_instance_id()
	flow.profile.path = path
	game._board.set_selection([0])
	assert_int(flow.profile.discovered()).is_equal(0)
	assert_bool(flow.profile.recognized.has(Combos.HIGH_CARD)).is_true()
	await game.resolve_run()
	assert_bool(flow._notice.visible).is_true()
	assert_int(flow.profile.discovered()).is_equal(1)
	var loaded := DiscoveryProfile.new(path)
	assert_int(loaded.count(Combos.HIGH_CARD)).is_equal(1)
	assert_int(loaded.best(Combos.HIGH_CARD)).is_equal(job.level.score)
	assert_bool(loaded.record(Combos.HIGH_CARD, 1)).is_false()
	assert_int(loaded.best(Combos.HIGH_CARD)).is_equal(job.level.score)
	assert_int(loaded.count(Combos.HIGH_CARD)).is_equal(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_int(JobEngine.replay(flow.engine.config, job.action_log).digest()).is_equal(flow.engine.digest())


func test_library_settings_and_sorting_never_commit_a_hand() -> void:
	var flow := await _flow()
	var game := flow._game
	var initial := flow.engine.digest()
	game._board.set_selection([0, 1, 2])
	var before := game._selected_uids()
	game._sort_hand(true)
	game._guide.pressed.emit()
	var library := flow._relay
	library._describe(Protocols.STREAM)
	assert_str(library._details.text).contains("UNDISCOVERED")
	library._options.reveal.pressed.emit()
	assert_str(library._details.text).contains("STREAM")
	library._options.hints.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(library.column.size.x).is_less_equal(1080.0)
	assert_float(library.column.size.y).is_less_equal(680.0)
	library.closed.emit()
	assert_str(game._hint.text).is_empty()
	assert_array(game._selected_uids()).is_equal(before)
	assert_int(flow.engine.digest()).is_equal(initial)
	assert_int(flow.profile.discovered()).is_equal(0)


func test_warning_cancels_without_spending_then_confirms_discard_loss() -> void:
	var flow := await _flow()
	var game := flow._game
	var job := flow.engine.job
	job.trace = 99
	game._board.set_selection([0])
	var before := flow.engine.digest()
	await game.resolve_run()
	assert_bool(flow._relay.visible).is_true()
	assert_bool(flow._relay._back.has_focus()).is_true()
	flow._relay._back.pressed.emit()
	assert_int(flow.engine.digest()).is_equal(before)
	assert_int(game.selected_instances().size()).is_equal(1)
	await game.resolve_discard()
	assert_bool(flow._relay.visible).is_true()
	var confirm := flow._relay.column.get_child(-2) as Button
	assert_str(confirm.text).contains("DISCARD")
	confirm.pressed.emit()
	for frame in 300:
		if flow._hub.visible:
			break
		await get_tree().process_frame
	assert_bool(flow._hub.visible).is_true()
	assert_int(job.phase).is_equal(JobState.Phase.LOST)
	assert_int(job.trace).is_equal(100)
	assert_int(flow.profile.discovered()).is_equal(0)


func test_routine_forecast_removes_only_blocked_trace_and_preserves_pulse() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	level.index = 3
	level.runs_left = level.runs_total - 2
	var ice := IceInstance.new()
	ice.subs = [{"id": &"LOCKOUT"}, {"id": &"DRAIN"}]
	level.main.ice.append(ice)
	game._board.set_selection([0])
	assert_str(game._trace_label.text).contains("RUN +11")
	game._board.set_selection([0, 1, 2, 4, 6])
	assert_str(game._brief.text).contains("LOCKOUT   /   Blocked")
	assert_str(game._brief.text).contains("DRAIN   /   Fires")
	assert_str(game._brief.text).contains("Splice")
	assert_str(game._trace_label.text).contains("RUN +10")
	game._board.set_selection([])
	assert_str(game._brief.text).not_contains("Blocked")
	assert_int(flow.engine.job.trace).is_equal(0)


func test_contextual_help_retires_and_resets_without_erasing_discoveries() -> void:
	var flow := await _flow()
	var game := flow._game
	assert_str(game._hint.text).contains("Select")
	game._board.set_selection([0])
	assert_str(game._hint.text).contains("matching")
	await game.resolve_run()
	game._board.set_selection([0])
	assert_str(game._hint.text).not_contains("matching")
	game._guide.pressed.emit()
	flow._relay._reset_tips()
	flow._relay.closed.emit()
	assert_str(game._hint.text).contains("matching")
	assert_int(flow.profile.count(Combos.HIGH_CARD)).is_equal(1)


func test_overkill_uses_the_selected_goal_and_keeps_exact_total_hidden() -> void:
	var flow := await _flow()
	var game := flow._game
	game._board.set_selection([0])
	var score := game._preview.computation.hand_score
	var level := flow.engine.job.level
	level.score = level.target_score - score
	game.preview_scrape()
	assert_str(game._terminal._output.text).is_equal("Critical")
	level.score = level.target_score - 1
	game.preview_scrape()
	assert_str(game._terminal._output.text).is_equal("Overkill")
	assert_bool(game._terminal._base_chip.visible).is_false()


func test_locked_protocol_does_not_preview_its_bonus() -> void:
	var flow := await _flow()
	var game := flow._game
	game._board.set_selection([1])
	assert_str(game._brief.text).contains("Force +3")
	var ice := IceInstance.new()
	ice.subs = [{"id": &"SUIT_LOCK", "suit": CardInstance.SPADES}]
	flow.engine.job.level.main.ice.append(ice)
	game._board.set_selection([1])
	assert_str(game._brief.text).not_contains("Force +3")
	assert_str(game._brief.text).contains("LOCK   /   Fires")
