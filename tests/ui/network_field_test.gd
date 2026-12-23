extends GdUnitTestSuite


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.start_job(1780000004)
	await get_tree().process_frame
	return flow


func test_main_and_database_hit_areas_clear_trace_and_cards() -> void:
	var flow := await _flow()
	var game := flow._game
	var nodes := game._database_nodes()
	var field := game._field
	assert_bool(field.is_visible_in_tree()).is_true()
	var main := field.get_node("MainTarget") as Button
	for count in [2, 3]:
		field.place_nodes(nodes, count)
		var bounds := [main.get_global_rect(), game._shell.get_global_rect(),
			game._board.get_global_rect()]
		for i in count:
			var origin := nodes[i].position
			nodes[i].play_hit(false)
			assert_bool(nodes[i].position == origin).is_true()
			var rect := nodes[i].get_global_rect().grow(4)
			for other in bounds:
				assert_bool(rect.intersects(other)).is_false()
			bounds.append(rect)
		assert_bool(main.get_global_rect().intersects(game._shell.get_global_rect())).is_false()


func test_network_tracks_target_without_revealing_hidden_nodes() -> void:
	var flow := await _flow()
	var game := flow._game
	var field := game._field
	assert_int(field.links.size()).is_equal(2)
	game._board.set_selection([0, 1])
	var cards := game._selected_uids()
	var open_node: DatabaseNode = null
	for node in game._database_nodes():
		if node.visible and not node.is_locked() and not node.is_offline() and node.target_uid != 0:
			open_node = node
			break
	assert_object(open_node).is_not_null()
	open_node.request_select()
	assert_bool(field.main_selected).is_false()
	assert_bool(field.links.has(field.destination)).is_true()
	field.get_node("MainTarget").pressed.emit()
	assert_int(flow.engine.job.level.selected_target).is_equal(TargetNode.MAIN_ID)
	assert_bool(field.main_selected).is_true()
	assert_bool(game._target_anchor(TargetNode.MAIN_ID) == field.global_position + NetworkField.CORE).is_true()
	assert_array(game._selected_uids()).is_equal(cards)
	assert_int(field.packets).is_equal(cards.size())
	assert_int(flow.engine.job.level.runs_left).is_equal(flow.engine.job.level.runs_total)


func test_forecast_colours_and_motion_leave_engine_unchanged() -> void:
	var flow := await _flow()
	var game := flow._game
	var field := game._field
	var view := game._board.cards()[0]
	assert_bool(view.get_node("Protocol").is_visible_in_tree()).is_true()
	assert_bool(view.selected).is_false()
	flow.engine.job.trace = 72
	game.preview_scrape()
	assert_bool(field.danger).is_false()
	var before := flow.engine.digest()
	game._board.set_selection([0])
	assert_bool(field.danger).is_true()
	assert_bool(view.selected).is_true()
	assert_bool(game._shell.combo.is_empty()).is_false()
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	var phase := field._phase
	field._process(0.5)
	Juice.reduced_motion = original
	assert_float(field._phase).is_equal(phase)
	assert_int(flow.engine.digest()).is_equal(before)


func test_terminal_shows_current_trace_and_warns_on_lethal_run() -> void:
	var flow := await _flow()
	var game := flow._game
	for trace in [0, 75, 99]:
		flow.engine.job.trace = trace
		game._board.set_selection([0])
		await get_tree().process_frame
		game.preview_scrape()
		assert_int(game._shell.trace).is_equal(trace)
		assert_bool(game._shell.visible).is_true()
		assert_bool(game._shell.get_global_rect().intersects(NetworkField.MAIN_RECT)).is_false()
	assert_str(game._shell.trace_hint).contains("JOB LOST")


func test_transfer_animates_only_settled_damage_without_changing_the_job() -> void:
	var flow := await _flow()
	var shell := flow._game._shell
	var job := flow.engine.job
	job.level.score = 293
	var before := flow.engine.digest()
	for combo in Protocols.SCRIPTS:
		shell.begin_transfer(job, combo, 110)
		assert_int(shell.score).is_equal(110)
		assert_bool(shell._source.is_empty()).is_false()
		shell.advance(87)
		assert_int(shell.score).is_between(111, 292)
		shell.advance(103)
		assert_int(shell.score).is_equal(293)
	assert_int(flow.engine.digest()).is_equal(before)


func test_auditor_responds_to_actual_trace_in_both_directions() -> void:
	var flow := await _flow()
	var game := flow._game
	var field := game._field
	for pair in [[0, 0], [14, 0], [15, 1], [39, 1], [40, 2], [74, 2], [75, 3], [99, 3], [14, 0]]:
		flow.engine.job.trace = pair[0]
		game.preview_scrape()
		assert_int(field.awareness).is_equal(pair[1])
	game._board.set_selection([0, 1])
	assert_bool(game._shell.trace_forecast >= 15).is_true()
	var open_node: DatabaseNode = null
	for node in game._database_nodes():
		if node.visible and not node.is_locked() and not node.is_offline() and node.target_uid != 0:
			open_node = node
			break
	assert_object(open_node).is_not_null()
	open_node.request_select()
	assert_bool(field.main_selected).is_false()
	assert_int(field.awareness).is_equal(NetworkField.Awareness.IDLE)
	field.main_requested.emit()
	assert_int(field.awareness).is_equal(NetworkField.Awareness.IDLE)


func test_prism_tracks_only_while_hunting_and_respects_reduced_motion() -> void:
	var flow := await _flow()
	flow.engine._start_level(2, [] as Array[GameEvent])
	flow._game.bind_live(flow.engine)
	var field := flow._game._field
	var original := Juice.reduced_motion
	Juice.reduced_motion = false
	for trace in [0, 15, 40, 74, 75, 99]:
		flow.engine.job.trace = trace
		flow._game.preview_scrape()
		var before := flow.engine.digest()
		var right := field._pupil_offset(Vector2(1200, 178))
		var left := field._pupil_offset(Vector2(0, 178))
		assert_int(field.server).is_equal(2)
		if trace >= 40 and trace < 75:
			assert_float(right.x).is_equal(6.0)
			assert_float(left.x).is_equal(-6.0)
		else:
			assert_bool(right == Vector2.ZERO and left == Vector2.ZERO).is_true()
		field.show_security_loss(1)
		assert_int(field._security_loss).is_equal(1)
		field.show_security_loss(0)
		Juice.reduced_motion = true
		assert_bool(field._pupil_offset(Vector2.ZERO) == Vector2.ZERO).is_true()
		assert_int(field._prism_step()).is_equal(0)
		Juice.reduced_motion = false
		assert_int(flow.engine.digest()).is_equal(before)
	Juice.reduced_motion = original


func test_culture_tracks_trace_and_shows_helix_refill_loss() -> void:
	var flow := await _flow()
	flow.engine._start_level(3, [] as Array[GameEvent])
	flow._game.bind_live(flow.engine)
	var job := flow.engine.job
	var game := flow._game
	var field := game._field
	assert_int(field.server).is_equal(3)
	assert_bool(field.CULTURE.get_size() == Vector2(320, 68)).is_true()
	for pair in [[14, 0], [15, 1], [40, 2], [75, 3], [39, 1]]:
		job.trace = pair[0]
		game.preview_scrape()
		assert_int(field.awareness).is_equal(pair[1])
	job.level.runs_left = job.level.runs_total - 2
	game._board.set_selection([0])
	var before := flow.engine.digest()
	var comp := game._preview.computation
	assert_int(comp.pulse_loss).is_equal(1)
	field.show_security_loss(comp.pulse_loss)
	assert_int(field._security_loss).is_equal(1)
	assert_int(field.awareness).is_equal(NetworkField.Awareness.CURIOUS)
	field.show_security_loss(0)
	assert_int(field._security_loss).is_equal(0)
	var original := Juice.reduced_motion
	Juice.reduced_motion = false
	field._process(0.25)
	var phase := field._culture_phase
	Juice.reduced_motion = true
	field._process(0.25)
	Juice.reduced_motion = original
	assert_float(phase).is_greater(0.0)
	assert_float(field._culture_phase).is_equal(phase)
	assert_int(flow.engine.digest()).is_equal(before)


func test_mirror_distinguishes_adaptation_from_trace() -> void:
	var flow := await _flow()
	flow.engine._start_level(4, [] as Array[GameEvent])
	flow._game.bind_live(flow.engine)
	var job := flow.engine.job
	var game := flow._game
	var field := game._field
	assert_bool(field.MIRROR.get_size() == Vector2(320, 68)).is_true()
	assert_str(NetworkField._adaptive_cue(job.level, Combos.PAIR)).is_empty()
	job.level.used_combos[Combos.HIGH_CARD] = true
	assert_str(NetworkField._adaptive_cue(job.level, Combos.HIGH_CARD)).is_empty()
	job.level.used_combos[Combos.PAIR] = true
	assert_str(NetworkField._adaptive_cue(job.level, Combos.PAIR)).is_equal("ECHO   /   BASE MULT 2 -> 1")
	for pair in [[0, 0], [15, 1], [40, 2], [75, 3]]:
		job.trace = pair[0]
		game.preview_scrape()
		assert_int(field.awareness).is_equal(pair[1])
		assert_str(field.repeat_cue).is_empty()
	var before := flow.engine.digest()
	field.show_security_loss(2)
	assert_int(field._security_loss).is_equal(2)
	field.show_security_loss(0)
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	var time := field._mirror_time
	field._process(0.25)
	await game._break_mirror()
	Juice.reduced_motion = original
	assert_float(field._mirror_time).is_equal(time)
	assert_float(field._break_progress).is_equal(1.0)
	assert_int(flow.engine.digest()).is_equal(before)


func test_network_heat_uses_actual_trace_and_reduced_motion_freezes_fans() -> void:
	var flow := await _flow()
	var field := flow._game._field
	var level := flow.engine.job.level
	var nodes := flow._game._database_nodes()
	var before := flow.engine.digest()
	field.sync(level, nodes, 4, true, 0)
	assert_float(field._trace_heat).is_equal(0.0)
	field.sync(level, nodes, 0, false, 70)
	assert_float(field._trace_heat).is_equal(0.5)
	field.sync(level, nodes, 0, true, RigRules.LIMIT)
	assert_float(field._trace_heat).is_equal(1.0)
	var original := Juice.reduced_motion
	Juice.reduced_motion = false
	var start := field._environment_time
	field._process(0.25)
	var advanced := field._environment_time
	Juice.reduced_motion = true
	field._process(0.25)
	Juice.reduced_motion = original
	assert_bool(start != advanced).is_true()
	assert_float(field._environment_time).is_equal(advanced)
	assert_int(flow.engine.digest()).is_equal(before)
