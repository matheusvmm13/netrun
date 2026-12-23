extends GdUnitTestSuite

func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.start_job(1780000004)
	return flow


func test_hidden_databases_stay_invisible_until_their_condition() -> void:
	var flow := await _flow()
	var game := flow._game
	var job := flow.engine.job
	assert_int(job.level.live_databases().size()).is_equal(1)
	var hidden := 0
	var encrypted := 0
	for node in game._database_nodes():
		if node.target_uid == 0:
			assert_bool(node.visible).is_false()
			continue
		var live: TargetNode = job.level.target(node.target_uid)
		if live != null:
			assert_bool(node.visible).is_true()
			continue
		var target: TargetNode = null
		for db in job.level.databases:
			if db.uid == node.target_uid:
				target = db
				break
		if target != null and target.category == TargetNode.ENCRYPTED:
			encrypted += 1
			assert_bool(node.visible).is_true()
			assert_bool(node.is_locked()).is_true()
		else:
			hidden += 1
			assert_bool(node.visible).is_false()
			assert_int(node.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_int(hidden).is_equal(1)
	assert_int(encrypted).is_equal(1)
	game._board.set_selection([0])
	await game.resolve_run()
	assert_int(job.level.live_databases().size()).is_equal(1)
	hidden = 0
	for node in game._database_nodes():
		if node.target_uid == 0:
			continue
		var target: TargetNode = null
		for db in job.level.databases:
			if db.uid == node.target_uid:
				target = db
				break
		if target != null and target.category == TargetNode.HIDDEN and not target.discovered:
			hidden += 1
			assert_bool(node.visible).is_false()
	assert_int(hidden).is_equal(1)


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


func test_hidden_ice_preserves_security_and_trace_warning() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	level.index = 3
	level.runs_left = level.runs_total - 2
	var ice := IceInstance.new()
	ice.subs = [{"id": &"LOCKOUT"}, {"id": &"DRAIN"}]
	level.main.ice.append(ice)
	game._board.set_selection([0])
	assert_int(game._shell.trace_forecast).is_equal(12)
	game._board.set_selection([0, 1, 2, 4, 6])
	assert_str(game._brief.get_parsed_text()).not_contains("Lose 1 discard")
	assert_str(game._brief.get_parsed_text()).not_contains("> Draw 1 fewer card")
	assert_str(game._brief.get_parsed_text()).contains("SECURITY · NEXT RUN")
	assert_int(game._security._strips.size()).is_equal(1)
	assert_str(game._security._strips[0][0]).is_equal("SECURITY")
	assert_int(game._shell.trace_forecast).is_equal(11)
	game._board.set_selection([])
	assert_str(game._brief.get_parsed_text()).not_contains("Interrupted")
	assert_int(flow.engine.job.trace).is_equal(0)


func test_contextual_help_retires_and_resets_without_erasing_discoveries() -> void:
	var flow := await _flow()
	var game := flow._game
	assert_str(game._hint.text).contains("Six Runs")
	assert_str(game._hint.text).contains("Trace")
	game._board.set_selection([0])
	assert_str(game._hint.text).contains("Six Runs")
	await game.resolve_run()
	game._board.set_selection([0])
	assert_str(game._hint.text).contains("matching")
	await game.resolve_run()
	game._board.set_selection([0])
	assert_str(game._hint.text).not_contains("matching")
	game._guide.pressed.emit()
	flow._relay._reset_tips()
	flow._relay.closed.emit()
	assert_str(game._hint.text).contains("Six Runs")
	assert_int(flow.profile.count(Combos.HIGH_CARD)).is_equal(2)


func test_overkill_uses_the_selected_goal_and_keeps_exact_total_hidden() -> void:
	var flow := await _flow()
	var game := flow._game
	game._board.set_selection([0])
	var score := game._preview.computation.hand_score
	var level := flow.engine.job.level
	level.score = level.target_score - score
	game.preview_scrape()
	assert_str(game._terminal._output.text).is_equal("Critical")
	assert_int(game._board.signal_cells).is_equal(25)
	level.score = level.target_score - 1
	game.preview_scrape()
	assert_str(game._terminal._output.text).is_equal("Overkill")
	assert_int(game._board.signal_cells).is_equal(30)
	assert_bool(game._terminal._base_chip.visible).is_false()


func test_guarded_rig_previews_the_players_hand_before_hidden_penalties() -> void:
	var flow := await _flow()
	var game := flow._game
	var force_index := 0
	for i in flow.engine.job.level.hand.size():
		if flow.engine.job.level.hand[i].suit == CardInstance.SPADES:
			force_index = i
			break
	game._board.set_selection([force_index])
	assert_str(game._brief.get_parsed_text()).not_contains("Force +3")
	assert_str(game._brief.get_parsed_text()).not_contains("Points")
	assert_str(game._brief.get_parsed_text()).not_contains("Mult")
	var ice := IceInstance.new()
	ice.subs = [{"id": &"SUIT_LOCK", "suit": CardInstance.SPADES}]
	flow.engine.job.level.main.ice.append(ice)
	game._board.set_selection([force_index])
	assert_str(game._brief.get_parsed_text()).not_contains("Force +3")
	assert_str(game._brief.get_parsed_text()).not_contains("Force cards score 0")


func test_no_discard_offer_when_none_remain_at_99_trace() -> void:
	var flow := await _flow()
	flow.engine.job.trace = 99
	flow.engine.job.level.discards_left = 0
	flow._game._board.set_selection([0])
	assert_bool(flow._game._pad.discard_button.disabled).is_true()
	assert_int(flow._game._shell.trace_forecast).is_equal(RigRules.LIMIT)
	assert_str(flow._game._shell.trace_hint).not_contains("Discard")


func test_sort_reads_breaker_rank_and_protocol_from_the_actual_card() -> void:
	var flow := await _flow()
	var board := flow._game._board
	board.clear_cards()
	var hand: Array[CardInstance] = [CardCatalogue.make_card(&"shielded_chip", 1),
		CardInstance.parse("3S", 2), CardCatalogue.make_card(&"breaker", 3)]
	board.add_cards(hand)
	board.sort_hand(false)
	assert_array(board.hand_cards().map(board.uid_of)).is_equal([2, 1, 3])
	board.sort_hand(true)
	assert_array(board.hand_cards().map(board.uid_of)).is_equal([2, 3, 1])


func test_ram_board_exposes_fourth_daemon_and_resets_next_job() -> void:
	var flow := await _flow()
	var job := flow.engine.job
	job.ram = 4
	job.daemons.assign([&"cache_line", &"duo", &"crowbar", &"overclock"])
	flow._game.resume_after_data()
	var dock := flow._game._system
	var fourth := dock.get_node_or_null("DaemonSlot4/Tip") as TipSource
	assert_object(fourth).is_not_null()
	if fourth == null:
		return
	assert_str(fourth.content().name).is_equal("Overclock")
	assert_bool(fourth.is_visible_in_tree()).is_true()
	flow.start_job(1)
	assert_bool(fourth.is_visible_in_tree()).is_false()


func test_tab_and_reverse_tab_skip_empty_daemon_slots() -> void:
	var flow := await _flow()
	var game := flow._game
	for occupied in [false, true]:
		if occupied:
			flow.engine.job.daemons.append(&"duo")
			game.resume_after_data()
		var expected := game._chain
		assert_bool(expected.has(game._guide)).is_true()
		assert_bool(expected.has(game._sort_buttons[1])).is_true()
		assert_bool(expected.has(game._main_hud.get_node("Menu"))).is_true()
		assert_bool(expected.has(game._system.get_node("DaemonSlot1/Tip"))).is_equal(occupied)
		for i in expected.size():
			assert_bool(expected[i].is_visible_in_tree()).is_true()
			assert_bool(expected[i].find_next_valid_focus() == expected[(i + 1) % expected.size()]).is_true()
			assert_bool(expected[i].find_prev_valid_focus() == expected[i - 1]).is_true()


func test_each_hardware_socket_can_be_inspected_by_pointer_and_keyboard() -> void:
	var flow := await _flow()
	var game := flow._game
	flow.engine.job.hardware.assign(["filter", "buffer"])
	game.resume_after_data()
	await get_tree().process_frame
	var tooltip := game.get_node("OverlayLayer/Tooltip") as GameTooltip
	for i in 2:
		var tip := game._hardware_dock.get_child(i).get_node("Tip") as TipSource
		var item: Dictionary = RigRules.HARDWARE[flow.engine.job.hardware[i]]
		assert_bool(game._chain.has(tip)).is_true()
		tip.grab_focus()
		assert_bool(tooltip.source == tip).is_true()
		assert_str(tip.content().body).is_equal(item.text)
		tip.release_focus()
		var event := InputEventMouseMotion.new()
		event.position = tip.get_global_rect().get_center()
		get_viewport().push_input(event, true)
		assert_bool(get_viewport().gui_get_hovered_control() == tip).is_true()
		assert_str(tooltip._name.text).is_equal(item.name)
	flow.start_job(12)
	for row in game._hardware_dock.get_children():
		assert_bool(row.get_node("Tip").visible).is_false()
		assert_bool(game._chain.has(row.get_node("Tip"))).is_false()


func test_power_is_a_score_and_chameleon_keeps_its_printed_protocol() -> void:
	assert_bool(DiscoveryProfile.FAMILIES.has("Power")).is_false()
	var card := CardInstance.parse("3D", 1, &"chameleon")
	assert_str(TooltipContent.command_effect(card)).contains("Stays Logic")
	assert_int(Protocols.break_count([card, CardInstance.parse("5H", 2)], Combos.HIGH_CARD)).is_equal(0)


func test_boss_forecast_does_not_reveal_quarantine() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	level.index = 4
	level.runs_left = level.runs_total - 2
	for id in [&"barrier", &"black_ice"]:
		var ice := IceInstance.new()
		ice.subs = IceCatalogue.def(id).subs.duplicate(true)
		if id == &"barrier":
			ice.subs[1].suit = CardInstance.DIAMONDS
		level.main.ice.append(ice)
	var cards := [CardInstance.parse("4H", 1), CardInstance.parse("5H", 2), CardInstance.parse("6S", 3, &"breaker")]
	var comp := RunResolver.compute(flow.engine.job, level, level.main, cards)
	game._show_forecast(level, level.main, comp)
	await get_tree().process_frame
	assert_str(game._brief.get_parsed_text()).not_contains("next Server")
	assert_int(game._brief.get_content_height()).is_less_equal(int(game._brief.size.y))


func test_compact_ice_appears_only_on_committed_run_then_clears() -> void:
	var flow := await _flow()
	var game := flow._game
	var overlay := game._security
	var level := flow.engine.job.level
	var ice := IceInstance.new()
	ice.ice_id = &"scrambler"
	ice.subs = IceCatalogue.def(ice.ice_id).subs.duplicate(true)
	ice.scrape_cost = 9999
	level.main.ice.append(ice)
	game._board.set_selection([0, 1, 2, 4, 6])
	assert_int(overlay.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_bool(overlay.position.y + overlay.size.y <= NetworkField.SPRITE_ORIGIN.y).is_true()
	assert_str(str(overlay._strips)).not_contains("SCRAMBLE")
	game._inspect.pressed.emit()
	for child in flow._relay.column.get_children():
		if child is Label:
			assert_str(child.text).not_contains("Top scoring card scores 0")
			assert_str(child.text).not_contains("Draw 1 fewer card")
	flow._relay.closed.emit()
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	var runs := level.runs_left
	game.begin_live_run()
	assert_bool(game._encounter.visible).is_true()
	assert_bool(game._encounter.scrape.disabled).is_true()
	assert_int(level.runs_left).is_equal(runs)
	game._encounter.skip.pressed.emit()
	await get_tree().process_frame
	Juice.reduced_motion = original
	assert_bool(overlay.visible).is_true()
	assert_int(overlay._strips.size()).is_equal(2)
	assert_str(overlay._strips[0][2]).contains("Top scoring card")
	assert_str(overlay._strips[0][1]).is_equal("BLOCKED")
	assert_str(overlay._strips[1][2]).contains("Draw 1 fewer card")
	assert_str(overlay._strips[1][1]).is_equal("FIRED")
	overlay._advance()
	assert_str(str(overlay._strips)).not_contains("DRAIN")
	overlay._advance()
	assert_bool(overlay.visible).is_false()


func test_upfront_scrape_skips_destroyed_guard_and_charges_once() -> void:
	var flow := await _flow()
	var engine := flow.engine
	var level := engine.job.level
	var main := level.main
	var ice := IceInstance.new()
	ice.uid = 351
	ice.ice_id = &"tarpit"
	ice.subs = IceCatalogue.def(ice.ice_id).subs.duplicate(true)
	ice.scrape_cost = 1
	main.ice.append(ice)
	var cards := [level.hand[0].uid]
	var before := engine.digest()
	for invalid in ["351", [351.5], ["351"]]:
		var malformed := Commands.run_with_scrape(main.uid, cards, [])
		malformed.args["pre_scrape"] = invalid
		assert_bool(GameEvents.is_rejected(engine.apply(malformed))).is_true()
		assert_int(engine.digest()).is_equal(before)
	var duplicate := engine.apply(Commands.run_with_scrape(main.uid, cards, [351, 351]))
	assert_bool(GameEvents.has(duplicate, &"CommandRejected")).is_true()
	assert_int(engine.digest()).is_equal(before)
	ice.scrape_cost = 9999
	assert_bool(GameEvents.has(engine.apply(Commands.run_with_scrape(main.uid, cards, [351])), &"CommandRejected")).is_true()
	assert_int(main.ice.size()).is_equal(1)
	ice.scrape_cost = 1
	var discards := level.discards_left
	var runs := level.runs_left
	var power := ScrapeRules.budget(engine.job, main, [level.hand[0]]).hand_score
	var events := engine.apply(Commands.run_with_scrape(main.uid, cards, [351]))
	assert_bool(GameEvents.has(events, &"IceDestroyed")).is_true()
	assert_bool(GameEvents.has(events, &"SubroutineFired")).is_false()
	assert_bool(GameEvents.has(events, &"PaymentOffered")).is_false()
	assert_int(level.score).is_equal(power - 1)
	assert_int(level.discards_left).is_equal(discards)
	assert_int(level.runs_left).is_equal(runs - 1)
	assert_array(main.ice).is_empty()


func test_multi_layer_encounter_spends_one_budget_and_preserves_interrupt() -> void:
	var flow := await _flow()
	var game := flow._game
	var job := flow.engine.job
	var level := job.level
	var main := level.main
	game._board.set_selection([0, 1, 2, 4, 6])
	var power := ScrapeRules.budget(job, main, game.selected_instances()).hand_score
	for i in 2:
		var guard := IceInstance.new()
		guard.ice_id = &"tarpit"
		guard.uid = 700 + i
		guard.subs = IceCatalogue.def(guard.ice_id).subs.duplicate(true)
		guard.scrape_cost = power
		main.ice.append(guard)
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	var discards := level.discards_left
	game.begin_live_run()
	assert_bool(game._encounter.visible).is_true()
	assert_bool(game._encounter.scrape.disabled).is_false()
	game._encounter.scrape.pressed.emit()
	assert_bool(game._encounter.visible).is_true()
	assert_bool(game._encounter.scrape.disabled).is_true()
	game._encounter.skip.pressed.emit()
	await get_tree().process_frame
	Juice.reduced_motion = original
	assert_bool(game._encounter.visible).is_false()
	assert_int(level.discards_left).is_equal(discards)
	assert_int(main.ice.size()).is_equal(1)
	assert_int(main.ice[0].uid).is_equal(701)
	assert_int(level.score).is_equal(0)
	assert_int(game._security._strips.size()).is_equal(1)
	assert_str(game._security._strips[0][1]).is_equal("BLOCKED")


func test_rebinding_during_ice_does_not_commit_a_stale_run() -> void:
	var flow := await _flow()
	var game := flow._game
	var engine := flow.engine
	var guard := IceInstance.new()
	guard.ice_id = &"tarpit"
	guard.uid = 351
	engine.job.level.main.ice.append(guard)
	game._board.set_selection([1])
	var before := engine.digest()
	game.begin_live_run()
	assert_bool(game.scrape_is_open()).is_true()
	flow.start_job(15)
	assert_bool(game.scrape_is_open()).is_false()
	assert_bool(game.action_busy()).is_false()
	assert_bool(game._board.interaction_locked).is_false()
	assert_int(engine.digest()).is_equal(before)
	assert_array(flow.engine.job.action_log).is_empty()


func test_trace_warning_requires_an_affordable_way_to_survive_all_guards() -> void:
	var flow := await _flow()
	var game := flow._game
	var job := flow.engine.job
	var main := job.level.main
	for i in 2:
		var guard := IceInstance.new()
		guard.ice_id = &"tarpit"
		guard.uid = 351 + i
		guard.scrape_cost = 1 if i == 0 else 9999
		guard.subs = IceCatalogue.def(guard.ice_id).subs.duplicate(true)
		main.ice.append(guard)
	job.trace = RigRules.LIMIT - RigRules.base_trace(job, job.level.index) - 1
	game._board.set_selection([1])
	assert_bool(game.trace_depends_on_ice()).is_false()
	main.ice[1].scrape_cost = 1
	assert_bool(game.trace_depends_on_ice()).is_true()
	assert_int(main.ice.size()).is_equal(2)


func test_scrape_can_prevent_trace_loss_and_restore_force() -> void:
	var flow := await _flow()
	var game := flow._game
	var job := flow.engine.job
	var guard := IceInstance.new()
	guard.ice_id = &"barrier"
	guard.uid = 351
	guard.scrape_cost = 1
	guard.subs = [{"id": &"SUIT_LOCK", "suit": CardInstance.SPADES}]
	job.level.main.ice.append(guard)
	job.trace = RigRules.LIMIT - RigRules.base_trace(job, job.level.index) - 1
	var force_index := 0
	for i in job.level.hand.size():
		if job.level.hand[i].suit == CardInstance.SPADES:
			force_index = i
			break
	game._board.set_selection([force_index])
	assert_bool(game.trace_depends_on_ice()).is_true()
	game.begin_live_run()
	assert_bool(flow._relay.visible).is_true()
	flow._confirm_trace(false)
	assert_bool(game.scrape_is_open()).is_true()
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	game.confirm_scrape([0])
	assert_int(job.trace).is_equal(RigRules.LIMIT - 1)
	assert_array(job.level.main.ice).is_empty()
	# Let score playback finish before the fixture releases the gameplay scene.
	var deadline := Time.get_ticks_msec() + 4000
	while game.action_busy() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(game.action_busy()).is_false()
	Juice.reduced_motion = original
	assert_bool(flow.profile.data.has_section_key("protocols", "Force")).is_true()


func test_audio_follows_the_current_session_and_releases_both_tracks_on_exit() -> void:
	var flow := await _flow()
	var audio := AudioManager.instance()
	assert_str(str(audio.current_music())).is_equal("combat")
	var replacement := auto_free(Node.new()) as Node
	add_child(replacement)
	AudioManager.music(&"hub", replacement)
	remove_child(flow)
	assert_str(str(audio.current_music())).is_equal("hub")
	audio.play_sfx(&"probe_reveal")
	assert_bool(audio._music_a.playing and audio._music_b.playing).is_true()
	remove_child(replacement)
	assert_str(str(audio.current_music())).is_empty()
	assert_object(audio._fade).is_null()
	for player: AudioStreamPlayer in [audio._music_a, audio._music_b] + audio._pool:
		assert_bool(player.playing).is_false()
		assert_object(player.stream).is_null()
	var next := await _flow()
	assert_str(str(audio.current_music())).is_equal("combat")
	assert_bool(audio._active.playing).is_true()
	remove_child(next)


func test_tripwire_reveals_its_portrait_and_penalty_on_run() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	var guard := IceInstance.new()
	guard.uid = 351
	guard.ice_id = &"tripwire"
	guard.subs = IceCatalogue.def(guard.ice_id).subs.duplicate(true)
	guard.scrape_cost = IceCatalogue.scrape_cost(guard.ice_id, level.target_score)
	level.main.ice.append(guard)
	game._board.set_selection([1])
	var popup := game._encounter
	assert_bool(popup.visible).is_false()
	game.begin_live_run()
	assert_bool(popup.visible).is_true()
	assert_str(popup._title).is_equal("Tripwire")
	assert_str(popup._effects[0]).is_equal("Last scoring card loses 5 points.")
	var portrait: Texture2D = popup.ART[popup._guard.ice_id]
	assert_str(portrait.resource_path).is_equal("res://assets/ice/tripwire.png")
	assert_vector(portrait.get_size()).is_equal(Vector2(96, 96))
	assert_int(popup.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	game.bind_live(flow.engine)


func test_tarpit_reveals_its_portrait_and_penalty_on_run() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	var guard := IceInstance.new()
	guard.uid = 351
	guard.ice_id = &"tarpit"
	guard.subs = IceCatalogue.def(guard.ice_id).subs.duplicate(true)
	guard.scrape_cost = IceCatalogue.scrape_cost(guard.ice_id, level.target_score)
	level.main.ice.append(guard)
	game._board.set_selection([1])
	var popup := game._encounter
	assert_bool(popup.visible).is_false()
	game.begin_live_run()
	assert_bool(popup.visible).is_true()
	assert_str(popup._title).is_equal("Tarpit")
	assert_str(popup._effects[0]).is_equal("Lose 1 discard.")
	var portrait: Texture2D = popup.ART[popup._guard.ice_id]
	assert_str(portrait.resource_path).is_equal("res://assets/ice/tarpit.png")
	assert_vector(portrait.get_size()).is_equal(Vector2(96, 96))
	assert_int(popup.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	game.bind_live(flow.engine)


func test_sentry_reveals_orbital_in_corner_ledger_on_run() -> void:
	var flow := await _flow()
	flow.start_job(67)
	var game := flow._game
	var job := flow.engine.job
	var db: TargetNode = null
	for node in job.level.databases:
		if node.discover_when == "echo":
			db = node
			break
	assert_object(db).is_not_null()
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	game._board.set_selection([4, 5])
	await game.resolve_run()
	Juice.reduced_motion = original
	assert_bool(db.discovered).is_true()
	assert_bool(db.locked).is_false()
	game._select_target(db.uid)
	if flow._relay.visible:
		flow._relay.closed.emit()
	game._board.set_selection([1])
	assert_bool(game._encounter.visible).is_false()
	game.begin_live_run()
	var popup := game._encounter
	assert_bool(popup.visible).is_true()
	assert_str(popup._title).is_equal("Sentry")
	assert_str(popup._effects[0]).is_equal("Mult -1 (min 1).")
	var portrait: Texture2D = popup.ART[popup._guard.ice_id]
	assert_str(portrait.resource_path).is_equal("res://assets/ice/sentry.png")
	assert_vector(portrait.get_size()).is_equal(Vector2(96, 96))
	game.bind_live(flow.engine)
