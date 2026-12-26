extends GdUnitTestSuite
## The timing game's effect on a Run. The kind of hand picks the game and the result is part of the Run command.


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


func test_the_kind_of_hand_picks_the_game() -> void:
	assert_that(TimingRules.game_for(Combos.HIGH_CARD)).is_equal(TimingRules.SWEEP)
	assert_that(TimingRules.game_for(Combos.PAIR)).is_equal(TimingRules.RING)
	assert_that(TimingRules.game_for(Protocols.CHAIN)).is_equal(TimingRules.PACKETS)
	assert_that(TimingRules.game_for(Combos.FLUSH)).is_equal(TimingRules.PULSE)


func test_hits_add_power_and_no_tap_changes_nothing() -> void:
	var plain := _run(["9S", "9C"], null)
	assert_int(_run(["9S", "9C"], TimingRules.NONE).score).is_equal(plain.score)
	assert_int(_run(["9S", "9C"], TimingRules.GREEN).score).is_equal(plain.score * 105 / 100)
	assert_int(_run(["9S", "9C"], TimingRules.GOLD).score).is_equal(plain.score * 115 / 100)


func test_a_miss_keeps_the_power_and_adds_trace() -> void:
	var plain := _run(["9S", "9C"], null)
	var miss := _run(["9S", "9C"], TimingRules.MISS)
	assert_int(miss.score).is_equal(plain.score)
	assert_int(miss.trace).is_equal(plain.trace + 1)


func test_a_miss_never_loses_the_job() -> void:
	var gain: int = _run(["9S", "9C"], null).trace
	var miss := _run(["9S", "9C"], TimingRules.MISS, RigRules.LIMIT - 1 - gain)
	assert_int(miss.trace).is_equal(RigRules.LIMIT - 1)
	assert_that(miss.job.phase).is_equal(JobState.Phase.LEVEL)


func test_running_protocols_change_the_result() -> void:
	var force := _run(["3S", "4S", "5S"], null)
	assert_int(_run(["3S", "4S", "5S"], TimingRules.GOLD).score).is_equal(force.score * 125 / 100)
	assert_int(_run(["3C", "4C", "5C"], TimingRules.GOLD).creds).is_equal(_run(["3C", "4C", "5C"], null).creds + 1)
	assert_int(_run(["3H", "4H", "5H"], TimingRules.MISS).trace).is_equal(_run(["3H", "4H", "5H"], null).trace)


func test_the_hit_is_the_last_multiplier_and_unknown_results_are_rejected() -> void:
	for event: GameEvent in _run(["9S", "9C"], TimingRules.GOLD).events:
		if event.type == &"HandScored":
			var beats := ScorePlayback.cascade_beats(event.data.steps)
			assert_str(beats.back().source).is_equal("Gold hit")
			assert_bool(beats.back().hush).is_true()
	assert_bool(GameEvents.is_rejected(_run(["9S", "9C"], "huge").events)).is_true()


func test_every_board_has_zones_that_can_be_hit() -> void:
	var rng := RandomNumberGenerator.new()
	for seed_value in 40:
		rng.seed = seed_value
		for size in range(1, 6):
			var board := TimingBoard.new(TimingRules.RING, size, false, rng)
			assert_int(board.zones.size()).is_equal(1 + TimingBoard.greens(size))
			var last := 0.0
			for zone in board.zones:
				assert_float(zone.from).is_greater_equal(last)
				assert_float(zone.to).is_greater(zone.from)
				last = zone.to
				assert_that(board.at_position((zone.from + zone.to) / 2.0)).is_equal(TimingRules.GOLD if zone.gold else TimingRules.GREEN)
			assert_float(last).is_less_equal(1.0)
			assert_that(board.at_position(0.02)).is_equal(TimingRules.MISS)
