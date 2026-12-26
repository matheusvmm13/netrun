extends GdUnitTestSuite


func _pilot(seed_value := 15) -> JobEngine:
	var engine := JobEngine.create({
		"seed": seed_value, "protocols": true, "rig": true, "routes": true,
		"route_version": 12, "unlock_all": false, "pilot": true,
	})
	engine.start()
	engine.apply(Commands.pick_data(-1))
	return engine


func test_teaching_hand_and_single_protocols() -> void:
	for seed_value in range(1, 21):
		var job := _pilot(seed_value).job
		assert_int(job.deck.size()).is_equal(18)
		assert_int(job.level.hand.filter(func(c): return c.rank == 10).size()).is_equal(3)
		assert_int(job.level.target_score).is_equal(450)
	var j := _pilot().job
	for pair in [["TS", "TD", 105], ["TS", "TH", 70], ["TH", "TD", 90]]:
		var cards := [CardInstance.parse(pair[0], 1), CardInstance.parse(pair[1], 2)]
		var comp := RunResolver.compute(j, j.level, j.level.main, cards)
		assert_int(comp.hand_score).is_equal(pair[2])
	var ghost := [CardInstance.parse("TH", 1)]
	assert_int(RunResolver.compute(j, j.level, j.level.main, ghost).ghost_trace).is_equal(0)
	assert_int(RunResolver.compute(j, j.level, j.level.main, ghost, true, true).ghost_trace).is_equal(1)
	j.creds = 99
	assert_int(ProtocolPower.points(j, CardInstance.CLUBS, 1)).is_equal(5)


func test_compiler_edits_one_card_in_place() -> void:
	for copy in [true, false]:
		var e := _pilot()
		var lv := e.job.level
		var node := lv.databases[1]
		assert_bool(node.discovered).is_false()
		e.apply(Commands.run(0, [lv.hand[1].uid]))
		assert_bool(node.discovered).is_true()
		e.apply(Commands.run(node.uid, [lv.hand[0].uid, lv.hand[1].uid]))
		assert_bool(node.consumed).is_true()
		assert_int(lv.hand.size()).is_equal(lv.hand_size - 2)
		var options: Array = e.job.pending_data.options
		var i := options.find_custom(func(o): return o.copy == copy)
		var dest: CardInstance = options[i].dest
		var uid := dest.uid
		var expected := CardInstance.entry_code(options[i].rank, options[i].suit)
		assert_bool(GameEvents.is_rejected(e.apply(Commands.pick_data(i)))).is_false()
		assert_str(str(dest.entry_id)).is_equal(expected)
		assert_int(dest.uid).is_equal(uid)
		assert_int(lv.hand.size()).is_equal(lv.hand_size)
		assert_int(e.job.deck.size()).is_equal(18)
		assert_bool(GameEvents.is_rejected(e.apply(Commands.pick_data(i)))).is_true()


func test_switch_deadline_and_security() -> void:
	for cancel in [true, false]:
		var e := _pilot()
		e._start_level(2, [])
		var lv := e.job.level
		var switch := lv.databases[1]
		assert_int(switch.defense).is_equal(330)
		switch.defense = 1
		var db := lv.databases[0]
		for i in 3:
			var node := switch if cancel and i == 1 else db
			var events := e.apply(Commands.run(node.uid, [lv.hand[0].uid]))
			assert_bool(GameEvents.is_rejected(events)).is_false()
			assert_bool(events.any(func(ev): return ev.type == &"SecurityPulse")).is_equal(i == 2 and not cancel)
			assert_bool(switch.consumed).is_equal(i >= 1)
		assert_bool(lv.security_cancelled).is_equal(cancel)


func test_relay_sync_is_once_even_on_failure() -> void:
	var e := _pilot()
	e._start_level(2, [])
	var lv := e.job.level
	var relay := lv.databases[2]
	var cmd := Commands.run(relay.uid, [lv.hand[0].uid])
	assert_bool(GameEvents.is_rejected(e.apply(Commands.with_timing(cmd, TimingRules.GOLD)))).is_false()
	assert_bool(relay.sync_ready).is_false()
	cmd = Commands.run(relay.uid, [lv.hand[0].uid])
	assert_bool(GameEvents.is_rejected(e.apply(Commands.with_timing(cmd, PilotRules.AUTO)))).is_true()
	relay.defense = 1
	e.job.trace = 20
	var before := RunResolver.compute(e.job, lv, relay, [lv.hand[0]])
	e.apply(Commands.run(relay.uid, [lv.hand[0].uid]))
	assert_int(e.job.trace).is_equal(20 + before.trace_gain - 8)


func test_sync_bonuses_and_no_penalty_on_miss() -> void:
	var j := _pilot().job
	for result in [TimingRules.GOLD, TimingRules.GREEN, PilotRules.AUTO, TimingRules.NONE]:
		var comp := RunComputation.new()
		comp.hand_score = 100
		TimingRules.apply(j, comp, result)
		var expected := {TimingRules.GOLD: 120, TimingRules.GREEN: 110, PilotRules.AUTO: 105, TimingRules.NONE: 100}
		assert_int(comp.hand_score).is_equal(expected[result])
		assert_int(comp.timing_trace).is_equal(0)


func test_two_layers_and_no_market_after_victory() -> void:
	# Seed 15, skip Jack In, take the first clear reward. Use only public commands.
	var e := _pilot()
	var j := e.job
	var path := [[3, 8, 13], [2, 17, 12], [15, 14, 10, 11, 9], [8, 19, 4, 13, 18],
		[5, 7, 12, 15, 9], [2, 11, 1], [17, 14, 16, 18], [6, 3, 19, 15, 1]]
	for cards in path:
		if j.phase == JobState.Phase.AWAITING_DATA:
			e.apply(Commands.pick_data(0))
		if j.phase == JobState.Phase.ROUTE:
			var carried := j.trace
			e.apply(Commands.go_deeper())
			assert_int(j.level.target_score).is_equal(1100)
			assert_int(j.trace).is_equal(carried)
			assert_int(j.level.runs_left).is_equal(6)
		var events := e.apply(Commands.run_with_scrape(0, cards, []))
		assert_bool(GameEvents.is_rejected(events)).is_false()
	assert_int(j.phase).is_equal(JobState.Phase.WON)
	assert_int(j.levels_cleared).is_equal(2)
