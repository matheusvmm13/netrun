extends GdUnitTestSuite
## The scoring sequence: the hand charges up in the terminal, then fires at the target.


const BUILD := [
	{"source": "Echo Lv 2", "points": 30, "mult": 5.0, "card_uid": -1, "daemon": &""},
	{"source": "Ghost 10", "points": 40, "mult": 5.0, "card_uid": 1, "daemon": &""},
	{"source": "Cache 10", "points": 50, "mult": 5.0, "card_uid": 2, "daemon": &""},
	{"source": "Twin Process", "points": 50, "mult": 10.0, "card_uid": -1, "daemon": &"duo"},
	{"source": "ICE · -2 Mult", "points": 50, "mult": 8.0, "card_uid": -1, "daemon": &""},
	{"source": "Overdrive", "points": 50, "mult": 14.0, "card_uid": -1, "daemon": &"overdrive"},
]


func before() -> void:
	GameSettings.timing_games = false


func after() -> void:
	GameSettings.timing_games = true


func _flow(daemons: Array[StringName] = []) -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.profile.path = ""
	TestFixtures.start_past_jack_in(flow, 15)
	flow.engine.job.daemons.assign(daemons)
	return flow


func _until(done: Callable, frames := 900) -> bool:
	for i in frames:
		if done.call():
			return true
		await get_tree().process_frame
	return false


func test_every_scoring_card_gets_its_own_beat_with_the_running_numbers() -> void:
	var beats := ScorePlayback.cascade_beats(BUILD.slice(0, 3))
	assert_array(beats.map(func(b): return b.points)).contains_exactly([30, 40, 50])
	assert_array(beats.map(func(b): return b.card_uid)).contains_exactly([-1, 1, 2])


func test_ice_beats_are_marked_and_unchanged_steps_are_dropped() -> void:
	var beats := ScorePlayback.cascade_beats(BUILD)
	assert_array(beats.map(func(b): return b.kind)).contains_exactly(
		[&"base", &"add_points", &"add_points", &"add_mult", &"ice", &"multiply"])
	var idle := BUILD.duplicate()
	idle.append(BUILD.back())
	assert_int(ScorePlayback.cascade_beats(idle).size()).is_equal(6)


func test_the_hit_explains_power_that_ice_took() -> void:
	assert_dict(ScorePlayback.power_note({"feedback_loss": 0, "floor_applied": false})).is_empty()
	assert_str(ScorePlayback.power_note({"feedback_loss": 50}).operator).is_equal("-50 Power")
	assert_str(ScorePlayback.power_note({"feedback_loss": 50, "floor_applied": true}).operator).is_equal("Minimum Power")


func test_only_the_last_multiplier_waits_in_silence() -> void:
	var steps := BUILD.duplicate()
	steps.append({"source": "Glass Cannon", "points": 50, "mult": 28.0, "card_uid": 1, "daemon": &""})
	var beats := ScorePlayback.cascade_beats(steps)
	assert_array(beats.map(func(b): return b.hush)).contains_exactly([false, false, false, false, false, false, true])
	assert_bool(ScorePlayback.cascade_beats(BUILD).back().hush).is_true()


func test_a_normal_hand_is_short_and_a_huge_one_stays_under_five_seconds() -> void:
	var normal := ScorePlayback.cascade_beats(BUILD.slice(0, 4))
	assert_float(ScorePlayback.sequence_seconds(normal, 200, true, 0.5)).is_between(1.4, 2.5)
	var steps := BUILD.duplicate()
	for i in 12:
		steps.insert(3, {"source": "Force", "points": 50 + i, "mult": 5.0, "card_uid": -1, "daemon": &""})
	var huge := ScorePlayback.cascade_beats(steps)
	assert_float(ScorePlayback.sequence_seconds(huge, 4000, false, 1.5)).is_between(3.5, 5.0)


func test_the_terminal_charges_and_ends_on_the_real_power() -> void:
	var flow := await _flow([&"duo", &"overdrive"])
	var game := flow._game
	flow.engine.job.level.target_score = 5000
	game._board.set_selection([0])
	var seen: Array[int] = []
	var powers: Array[int] = []
	game.begin_live_run()
	assert_bool(await _until(func() -> bool:
		if game._shell.stage == &"charge" and (seen.is_empty() or seen.back() != game._shell.points):
			seen.append(game._shell.points)
		if game._shell.stage == &"power":
			powers.append(game._shell.power)
		return not game.action_busy())).is_true()
	assert_array(seen).is_not_empty()
	assert_array(powers).is_not_empty()
	assert_int(powers.back()).is_equal(flow.engine.job.level.score)
	assert_str(str(game._shell.stage)).is_empty()


func test_controls_dim_while_the_hand_scores_and_come_back() -> void:
	var flow := await _flow()
	var game := flow._game
	game._board.set_selection([0])
	game.begin_live_run()
	assert_bool(await _until(func() -> bool: return game._pad.modulate.a < 0.6)).is_true()
	assert_bool(await _until(func() -> bool: return not game.action_busy())).is_true()
	assert_float(game._pad.modulate.a).is_equal(1.0)
	assert_float(game.deck_button.modulate.a).is_equal(1.0)


func test_a_tap_speeds_the_hand_up_and_a_second_one_finishes_it() -> void:
	var flow := await _flow()
	var game := flow._game
	var level := flow.engine.job.level
	game._board.set_selection([0])
	game.begin_live_run()
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	game._input(tap)
	assert_float(game._sequence.speed).is_greater(1.0)
	assert_bool(game._fast_forward).is_false()
	game._input(tap)
	assert_bool(game._fast_forward).is_true()
	assert_bool(await _until(func() -> bool: return not game.action_busy())).is_true()
	assert_int(level.runs_left).is_equal(level.runs_total - 1)
	# The next hand starts at normal speed.
	level.target_score = 5000
	game._board.set_selection([0])
	game.begin_live_run()
	assert_float(game._sequence.speed).is_equal(1.0)
	game.settle_score()
	assert_bool(await _until(func() -> bool: return not game.action_busy())).is_true()


func test_trace_moves_only_after_the_hit() -> void:
	var flow := await _flow()
	var game := flow._game
	flow.engine.job.level.target_score = 5000
	var before := game._shell.trace
	game._board.set_selection([0])
	game.begin_live_run()
	var held := [true]
	assert_bool(await _until(func() -> bool:
		if game._shell.score < flow.engine.job.level.score and game._shell.trace != before:
			held[0] = false
		return not game.action_busy())).is_true()
	assert_bool(held[0]).is_true()
	assert_int(game._shell.trace).is_equal(flow.engine.job.trace)
	assert_int(game._shell.trace).is_greater(before)


func test_reduced_motion_shows_the_result_at_once() -> void:
	var flow := await _flow([&"overdrive"])
	var game := flow._game
	flow.engine.job.level.target_score = 5000
	var original := Juice.reduced_motion
	Juice.reduced_motion = true
	game._board.set_selection([0])
	await game.resolve_run()
	Juice.reduced_motion = original
	assert_int(game._shell.score).is_equal(flow.engine.job.level.score)
	assert_float(game._pad.modulate.a).is_equal(1.0)


func test_music_dips_and_returns() -> void:
	var audio := AudioManager.instance()
	if audio == null:
		return
	AudioManager.duck(-18.0)
	assert_float(audio.ducked_to).is_equal(-18.0)
	AudioManager.duck(0.0)
	assert_float(audio.ducked_to).is_equal(0.0)


## A kicker of the same protocol does not count, so it must not light up with the cards that do.
func test_a_protocol_beat_names_only_the_cards_that_counted() -> void:
	var flow := await _flow()
	var job := flow.engine.job
	var comp := RunResolver.compute(job, job.level, job.level.main, TestFixtures.cards(["9S", "9S", "2S"]), true)
	var beats := ScorePlayback.cascade_beats(comp.steps).filter(func(b: Dictionary) -> bool: return b.protocol == CardInstance.SPADES)
	assert_int(beats.size()).is_equal(1)
	assert_array(beats[0].lit).contains_exactly_in_any_order([1, 2])


func test_the_level_stays_while_power_moves_to_the_server() -> void:
	var flow := await _flow()
	var shell := flow._game._shell
	flow.engine.job.script_levels = {Combos.PAIR: 1}
	shell.sync(flow.engine.job, "Echo", Combos.PAIR)
	shell.begin_transfer(flow.engine.job, "Echo", 0)
	assert_str(shell.level_tag).is_equal("LV 2")
