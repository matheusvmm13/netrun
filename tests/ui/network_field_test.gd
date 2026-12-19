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
		var bounds := [main.get_global_rect(), game._trace_bar.get_global_rect(),
			game._trace_label.get_global_rect(), game._board.get_global_rect()]
		for i in count:
			var origin := nodes[i].position
			nodes[i].play_hit(false)
			assert_bool(nodes[i].position == origin).is_true()
			var rect := nodes[i].get_global_rect().grow(4)
			for other in bounds:
				assert_bool(rect.intersects(other)).is_false()
			bounds.append(rect)
		assert_bool(main.get_global_rect().intersects(game._trace_label.get_global_rect())).is_false()


func test_network_tracks_target_without_revealing_hidden_nodes() -> void:
	var flow := await _flow()
	var game := flow._game
	var field := game._field
	assert_int(field.links.size()).is_equal(1)
	game._board.set_selection([0, 1])
	var cards := game._selected_uids()
	game._archive.request_select()
	assert_bool(field.main_selected).is_false()
	assert_bool(field.destination == field.links[0]).is_true()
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
	var panel := view.get_node("Face") as Panel
	var normal := panel.get_theme_stylebox("panel") as StyleBoxFlat
	flow.engine.job.trace = 72
	game.preview_scrape()
	assert_bool(field.danger).is_false()
	var before := flow.engine.digest()
	game._board.set_selection([0])
	assert_bool(field.danger).is_true()
	var selected := panel.get_theme_stylebox("panel") as StyleBoxFlat
	assert_int(selected.border_width_left).is_greater(normal.border_width_left)
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	var phase := field._phase
	field._process(0.5)
	Juice.reduced_motion = original
	assert_float(field._phase).is_equal(phase)
	assert_int(flow.engine.digest()).is_equal(before)


func test_trace_bar_stays_above_the_forecast_even_at_lethal_trace() -> void:
	var flow := await _flow()
	var game := flow._game
	for trace in [0, 75, 99]:
		flow.engine.job.trace = trace
		game._board.set_selection([0])
		await get_tree().process_frame
		var bar := game._trace_bar.get_global_rect()
		var label := game._trace_label.get_global_rect()
		assert_float(bar.size.y).is_equal(6.0)
		assert_float(bar.end.y).is_less(label.position.y)
		assert_bool(label.intersects(NetworkField.MAIN_RECT)).is_false()
	assert_str(game._trace_label.text).contains("JOB LOST")
