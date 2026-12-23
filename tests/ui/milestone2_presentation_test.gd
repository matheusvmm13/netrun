extends GdUnitTestSuite


func test_cascade_hides_the_product_and_makes_multiply_louder() -> void:
	var steps := [
		{"source": "Script base", "points": 10, "mult": 2.0, "card_uid": -1, "daemon": &""},
		{"source": "Force 7", "points": 17, "mult": 2.0, "card_uid": 1, "daemon": &""},
		{"source": "Logic", "points": 17, "mult": 3.0, "card_uid": -1, "daemon": &""},
		{"source": "Overdrive", "points": 17, "mult": 5.25, "card_uid": -1, "daemon": &"overdrive"},
	]
	var beats := ScorePlayback.cascade_beats(steps, false)
	assert_str(beats[0].operator).is_equal("BASE")
	assert_str(beats[1].operator).is_equal("+7 Points")
	assert_str(beats[2].operator).is_equal("+1 Mult")
	assert_str(beats[3].operator).is_equal("×1.75")
	assert_bool(beats[3].loud).is_true()
	assert_bool(beats[1].loud).is_false()
	for beat in beats:
		assert_str(beat.running).not_contains("×")
		assert_str(beat.operator + beat.running).not_contains("Power")
		assert_str(str(beat.running)).contains("Points")
		assert_str(str(beat.running)).contains("Mult")
	assert_bool(ScorePlayback.is_ordinary(steps, false, 20, 300, false)).is_false()
	assert_float(ScorePlayback.beat_seconds(&"multiply", false)).is_greater(ScorePlayback.beat_seconds(&"add_points", true))


func test_ordinary_runs_group_rank_ticks_and_stay_short() -> void:
	var steps := [
		{"source": "Script base", "points": 10, "mult": 2.0, "card_uid": -1, "daemon": &""},
		{"source": "Force 4", "points": 14, "mult": 2.0, "card_uid": 1, "daemon": &""},
		{"source": "Ghost 5", "points": 19, "mult": 2.0, "card_uid": 2, "daemon": &""},
	]
	assert_bool(ScorePlayback.is_ordinary(steps, false, 38, 300, false)).is_true()
	var beats := ScorePlayback.cascade_beats(steps, true)
	assert_int(beats.size()).is_equal(2)
	assert_str(beats[1].operator).is_equal("+9 Points")
	assert_str(beats[1].source).is_equal("Scoring cards")
	var total := ScorePlayback.slam_seconds(true, 0.1)
	for beat in beats:
		total += ScorePlayback.beat_seconds(beat.kind, true)
	assert_float(total).is_less(1.0)


func test_history_breakdown_uses_operators_then_power_after_the_hit() -> void:
	var engine := JobEngine.create({"protocols": true, "seed": 12})
	engine.start()
	var job := engine.job
	job.daemons.assign([&"overdrive"])
	var cards := [CardInstance.parse("7S", 1), CardInstance.parse("7D", 2)]
	var scored := RunResolver.compute(job, job.level, job.level.main, cards, true)
	var events: Array[GameEvent] = [
		GameEvent.new(&"RunCommitted", {"combo_name": "Echo", "target": TargetNode.MAIN_ID}),
		GameEvent.new(&"HandScored", {
			"steps": scored.steps, "hand_score": scored.hand_score,
			"feedback_loss": scored.feedback_loss, "floor_applied": scored.floor_applied,
		}),
	]
	var log_text := "\n".join(ScorePlayback.summarize(events))
	assert_str(log_text).contains("Overdrive")
	assert_str(log_text).contains("×")
	assert_str(log_text).contains("%d Power" % scored.hand_score)
	assert_int(log_text.find("Power")).is_greater(log_text.find("×"))


func test_unread_ice_marks_the_strength_read_uncertain() -> void:
	var node := TargetNode.new()
	var ice := IceInstance.new()
	ice.ice_id = &"sentry"
	node.ice.append(ice)
	assert_str(ScorePlayback.read_uncertain(node, false, null)).contains("uncertain")
	var decoded := RunComputation.new()
	decoded.fired.append({"sub": &"SHRED", "broken": false})
	decoded.fired.append({"sub": &"SEVER", "broken": false})
	assert_str(ScorePlayback.read_uncertain(node, true, decoded)).contains("Cut depends")
	assert_str("\n".join(ScorePlayback.known_threats(node, false, "SECURITY · RUN 3\nDraw 1 fewer card"))).contains("Sentry")
	assert_str("\n".join(ScorePlayback.precommit_lines("Echo", PackedStringArray(["Sentry    /    unread"]), 4, "Strong",
		"ICE unread. Strength is uncertain."))).contains("Trace cost   +4")
	assert_str("\n".join(ScorePlayback.precommit_lines("Echo", PackedStringArray(), 4, "Strong", ""))).not_contains("Power")


func test_first_job_hints_explain_runs_and_trace() -> void:
	var profile := DiscoveryProfile.new()
	var job := JobState.new()
	job.rig = true
	job.level = LevelState.new()
	job.level.index = 1
	var main := TargetNode.new()
	main.is_main = true
	job.level.main = main
	assert_str(profile.hint_key(job, main, null)).is_equal("first_job")
	assert_str(DiscoveryProfile.TIPS.first_job).contains("Six Runs")
	assert_str(DiscoveryProfile.TIPS.first_job).contains("Trace")
	profile.remember("tips", "runs")
	profile.remember("tips", "trace_intro")
	assert_str(profile.hint_key(job, main, null)).is_equal("opening")


func test_failure_and_extraction_summaries_name_the_outcome() -> void:
	var lost_trace := ScorePlayback.outcome_lines({
		"job_lost": true, "lose_reason": "trace", "servers_cleared": 1,
	})
	assert_str("\n".join(lost_trace)).contains("Traced")
	assert_str("\n".join(lost_trace)).contains("Servers breached  1 / 4")
	assert_str("\n".join(lost_trace)).contains("Payout lost")
	var lost_runs := ScorePlayback.outcome_lines({
		"job_lost": true, "lose_reason": "runs", "servers_cleared": 0,
	})
	assert_str("\n".join(lost_runs)).contains("Out of Runs")
	var extracted := ScorePlayback.outcome_lines({
		"extracted": true, "servers_cleared": 2,
	})
	assert_str("\n".join(extracted)).contains("Payout secured")
	assert_str("\n".join(extracted)).contains("Servers breached  2 / 4")


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	TestFixtures.start_past_jack_in(flow, 1780000004)
	return flow


func test_live_board_keeps_numeric_trace_hidden_and_offers_history_after_the_hit() -> void:
	var flow := await _flow()
	var game := flow._game
	game._board.set_selection([0, 1])
	var brief := game._brief.get_parsed_text()
	assert_str(brief).contains("Trace cost")
	assert_str(brief).not_contains("Power")
	assert_str(brief).not_contains("Points")
	assert_str(brief).not_contains("Mult")
	assert_str(brief).not_contains("Force +")
	assert_str(brief).not_contains("%d ×" % game._preview.points)
	assert_str(game._hint.text).contains("Six Runs")
	assert_str(game._hint.text).contains("Trace")
	assert_bool(game._terminal._base_chip.visible).is_false()
	await game.resolve_run()
	assert_str(game._hint.text).contains("Run History")
	assert_bool(game.history_button.disabled).is_false()
	assert_int(flow._history.size()).is_equal(1)
	assert_str("\n".join(flow._history[0])).contains("Power")


func test_running_out_of_runs_summary_says_payout_lost() -> void:
	var flow := await _flow()
	TestFixtures.start_past_jack_in(flow, 1)
	var level := flow.engine.job.level
	level.runs_left = 1
	flow._game._board.set_selection([0])
	await flow._game.resolve_run()
	assert_int(flow.engine.job.phase).is_equal(JobState.Phase.LOST)
	var status := (flow.get_node("Hub/Center/Box/Status") as Label).text
	assert_str(status).contains("Out of Runs")
	assert_str(status).contains("Payout lost")
	assert_str(status).contains("Servers breached")


func test_live_cascade_overlay_sits_on_the_centre_board() -> void:
	var flow := await _flow()
	var cascade := flow._game._cascade
	await get_tree().process_frame
	var rect := cascade.get_rect()
	assert_float(rect.position.x).is_greater(200.0)
	assert_float(rect.position.y).is_greater(150.0)
	assert_float(rect.size.x).is_greater(400.0)
	assert_float(rect.size.y).is_greater(100.0)
	assert_float(rect.end.x).is_less_equal(1280.0)
	assert_float(rect.end.y).is_less_equal(720.0)
	assert_vector(rect.position).is_not_equal(Vector2.ZERO)


func test_ordinary_pacing_uses_remaining_target_before_the_hit() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	game._board.set_selection([0, 5])
	var hit := int(game._preview.computation.hand_score)
	# Put Main remaining in the band where this hit is ordinary before the slam
	# and would look larger against remaining after the hit.
	level.score = level.target_score - hit * 5
	game.preview_scrape()
	var remaining_before := game.remaining_before_hit(level.main, level.score)
	assert_int(remaining_before).is_equal(hit * 5)
	assert_bool(ScorePlayback.is_ordinary(game._preview.computation.steps, false, hit, remaining_before, false)).is_true()
	assert_bool(ScorePlayback.is_ordinary(game._preview.computation.steps, false, hit, remaining_before - hit, false)).is_false()
	await game.resolve_run()
	assert_int(game._pacing_remaining).is_equal(remaining_before)
	assert_int(level.score).is_greater(level.target_score - remaining_before)


func test_database_pacing_uses_defense_before_the_hit() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	var db := level.databases[0]
	game._archive.request_select()
	game._board.set_selection([0])
	var defense := ScrapeRules.defense_of(flow.engine.job, db)
	var main_remaining := level.target_score - level.score
	assert_int(defense).is_not_equal(main_remaining)
	assert_int(game.remaining_before_hit(db, level.score)).is_equal(defense)
	await game.resolve_run()
	assert_int(game._pacing_remaining).is_equal(defense)


func test_card_tooltips_keep_protocol_identity_without_scoring_digits() -> void:
	for spec in ["7S", "3H", "10D", "2C"]:
		var card := CardInstance.parse(spec, 1)
		var tip := TooltipContent.command_tip(card)
		var text := "%s\n%s" % [tip.name, tip.body]
		assert_str(text).contains(Protocols.NAMES[card.suit])
		assert_str(text).not_contains("3 points")
		assert_str(text).not_contains("1 Mult")
		assert_str(text).not_contains("1 Cred")
		assert_str(text).not_contains("+3")
		assert_str(text).not_contains("+1")


func test_script_library_always_on_line_hides_protocol_scoring_digits() -> void:
	var flow := await _flow()
	flow._game._guide.pressed.emit()
	var library := flow._relay
	var text := ""
	for child in library.column.get_children():
		if child is Label:
			text += (child as Label).text + "\n"
	assert_str(text).contains("Force")
	assert_str(text).contains("Logic")
	assert_str(text).contains("Cache")
	assert_str(text).not_contains("Force +3")
	assert_str(text).not_contains("+1 Mult")
	assert_str(text).not_contains("+1 Cred")
	library.closed.emit()
