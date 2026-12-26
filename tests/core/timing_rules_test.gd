extends GdUnitTestSuite
## The effect of timing on a Run. The target picks the game and the result is part of the Run command.


func _engine() -> JobEngine:
	var eng := JobEngine.create({"seed": 1, "protocols": true, "rig": true, "routes": true,
		"route_version": NetworkRoutes.VERSION, "unlock_all": false, "starter_deck": &"standard_issue"})
	eng.start()
	eng.apply(Commands.pick_data(-1))
	eng.job.level.main.ice.clear()
	eng.job.level.target_score = 99999
	return eng


func _run(specs: Array, result: Variant, trace := 0) -> Dictionary:
	var eng := _engine()
	eng.job.trace = trace
	var hand := eng.job.level.hand
	for i in specs.size():
		hand[i] = CardInstance.parse(specs[i], hand[i].uid)
	var uids: Array = hand.slice(0, specs.size()).map(func(c: CardInstance) -> int: return c.uid)
	var creds := eng.job.creds
	var command := Commands.run(TargetNode.MAIN_ID, uids)
	if result != null:
		command = Commands.with_timing(command, result)
	var events := eng.apply(command)
	return {"events": events, "score": eng.job.level.score, "trace": eng.job.trace, "creds": eng.job.creds - creds, "job": eng.job}


func _target(category: StringName, ices := 0) -> TargetNode:
	var node := TargetNode.new()
	node.is_main = category == &""
	node.category = category
	for i in ices:
		node.ice.append(IceInstance.new())
	return node


func test_the_target_picks_the_game() -> void:
	assert_that(TimingRules.game_for(_target(&""))).is_equal(TimingRules.RING)
	assert_that(TimingRules.game_for(_target(TargetNode.VISIBLE))).is_equal(TimingRules.PACKETS)
	assert_that(TimingRules.game_for(_target(TargetNode.ENCRYPTED))).is_equal(TimingRules.PULSE)
	assert_that(TimingRules.game_for(_target(TargetNode.HIDDEN))).is_equal(TimingRules.FADE)


func test_ice_adds_red_zones_and_later_servers_are_faster() -> void:
	assert_array([0, 1, 2, 5].map(func(n: int) -> int: return TimingRules.reds(_target(&"", n)))).contains_exactly([1, 2, 3, 3])
	var level := LevelState.new()
	level.index = 1
	assert_float(TimingRules.pace(level, _target(&""))).is_equal(1.0)
	level.index = 4
	assert_float(TimingRules.pace(level, _target(&""))).is_equal_approx(1.24, 0.001)
	var marked := _target(TargetNode.VISIBLE)
	marked.marked = true
	assert_float(TimingRules.pace(level, marked)).is_equal(1.25)


func test_good_timing_multiplies_and_empty_space_changes_nothing() -> void:
	var plain := _run(["9S", "9C"], null)
	assert_int(_run(["9S", "9C"], TimingRules.NONE).score).is_equal(plain.score)
	assert_int(_run(["9S", "9C"], TimingRules.GREEN).score).is_equal(plain.score * 110 / 100)
	assert_int(_run(["9S", "9C"], TimingRules.GOLD).score).is_equal(plain.score * 125 / 100)


func test_red_keeps_the_power_and_adds_trace_unless_ghost_runs() -> void:
	var plain := _run(["9S", "9C"], null)
	var red := _run(["9S", "9C"], TimingRules.RED)
	assert_int(red.score).is_equal(plain.score)
	assert_int(red.trace).is_equal(plain.trace + 2)
	assert_int(_run(["3H", "4H", "5H"], TimingRules.RED).trace).is_equal(_run(["3H", "4H", "5H"], null).trace)


func test_red_never_loses_the_job() -> void:
	var gain: int = _run(["9S", "9C"], null).trace
	for room in [0, 1]:
		var red := _run(["9S", "9C"], TimingRules.RED, RigRules.LIMIT - 1 - gain - room)
		assert_int(red.trace).is_equal(RigRules.LIMIT - 1)
		assert_that(red.job.phase).is_equal(JobState.Phase.LEVEL)


func test_the_bonus_is_the_last_multiplier_and_unknown_results_are_rejected() -> void:
	for event: GameEvent in _run(["9S", "9C"], TimingRules.GOLD).events:
		if event.type == &"HandScored":
			var beats := ScorePlayback.cascade_beats(event.data.steps)
			assert_str(beats.back().source).is_equal("Gold timing")
			assert_str(beats.back().operator).is_equal("×1.25")
			assert_bool(beats.back().hush).is_true()
	assert_bool(GameEvents.is_rejected(_run(["9S", "9C"], "huge").events)).is_true()


func test_every_board_has_zones_that_can_be_hit() -> void:
	var rng := RandomNumberGenerator.new()
	for seed_value in 40:
		rng.seed = seed_value
		for game: StringName in TimingBoard.PASS:
			for reds in [1, 2, 3]:
				var board := TimingBoard.new(game, reds, rng)
				assert_int(board.zones.size()).is_equal(1 + TimingBoard.GREENS + reds)
				var last := 0.0
				for zone in board.zones:
					assert_float(zone.from).is_greater_equal(last)
					assert_float(zone.to).is_greater(zone.from)
					last = zone.to
					assert_that(board.press((zone.from + zone.to) / 2.0)).is_equal(zone.kind)
				assert_float(last).is_less_equal(1.0)


func test_the_marker_loops_and_the_weak_signal_swings_back() -> void:
	var rng := RandomNumberGenerator.new()
	var ring := TimingBoard.new(TimingRules.RING, 1, rng)
	assert_float(ring.position_at(1.25)).is_equal_approx(0.25, 0.001)
	assert_float(TimingBoard.new(TimingRules.FADE, 1, rng).position_at(1.25)).is_equal_approx(0.75, 0.001)
	assert_float(ring.rate(1.0, true)).is_less(ring.rate(1.0, false))
