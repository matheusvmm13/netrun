extends GdUnitTestSuite
## Phase 3: breaching the marked Database before Run 3 cancels Security (demo route version 7).


func _engine(index := 2, version := NetworkRoutes.VERSION, seed_value := 1) -> JobEngine:
	var eng := JobEngine.create({"seed": seed_value, "protocols": true, "rig": true, "routes": true, "route_version": version,
		"unlock_all": false, "starter_deck": &"standard_issue"})
	eng.start()
	if eng.job.phase == JobState.Phase.AWAITING_DATA:
		eng.apply(Commands.pick_data(-1))
	if index > 1:
		var hand := eng.job.level.hand
		var piles := eng.job.level.draw_pile
		eng.job.level = LevelGenerator.generate(eng.job, index)
		eng.job.level_number = index
		eng.job.level.hand = hand
		eng.job.level.draw_pile = piles
		eng.job.level.main.ice.clear()
	return eng


func _marked(eng: JobEngine) -> TargetNode:
	for db in eng.job.level.databases:
		if db.marked:
			return db
	return null


func _run(eng: JobEngine, target: int) -> Array[GameEvent]:
	var events := eng.apply(Commands.run_with_scrape(target, [eng.job.level.hand[0].uid], []))
	if eng.job.phase == JobState.Phase.AWAITING_DATA:
		eng.apply(Commands.pick_data(-1))
	return events


func _weaken(node: TargetNode) -> TargetNode:
	node.defense = 0
	node.ice.clear()
	return node


func test_layers_two_to_four_mark_one_open_hardened_database() -> void:
	for seed_value in range(1, 16):
		assert_object(_marked(_engine(1, NetworkRoutes.VERSION, seed_value))).is_null()
		for index in [2, 3, 4]:
			var eng := _engine(index, NetworkRoutes.VERSION, seed_value)
			var marked := eng.job.level.databases.filter(func(db: TargetNode) -> bool: return db.marked)
			assert_int(marked.size()).is_equal(1)
			assert_bool(marked[0].is_open()).is_true()
			var plain := LevelTable.defense_of(marked[0].tier, eng.job.level.target_score)
			assert_int(marked[0].defense).is_equal(IceCatalogue.round5(plain * 150))


func test_older_route_versions_have_no_mark() -> void:
	assert_object(_marked(_engine(2, 6))).is_null()


func test_breaching_the_mark_on_run_one_or_two_cancels_security() -> void:
	for first in [true, false]:
		var eng := _engine(3)
		var node := _weaken(_marked(eng))
		if not first:
			_run(eng, TargetNode.MAIN_ID)
		var events := _run(eng, node.uid)
		assert_bool(GameEvents.has(events, &"SecurityCancelled")).is_true()
		assert_str("\n".join(ScorePlayback.summarize(events))).contains("Security cancelled")
		while eng.job.level.runs_left > eng.job.level.runs_total - 4:
			var later := _run(eng, TargetNode.MAIN_ID)
			assert_bool(GameEvents.has(later, &"SecurityPulse")).is_false()
			for event in later:
				if event.type == &"TraceChanged":
					assert_bool(event.data.parts.any(func(part: Dictionary) -> bool: return part.source == "Security")).is_false()


func test_run_three_is_too_late() -> void:
	var eng := _engine(3)
	var node := _weaken(_marked(eng))
	_run(eng, TargetNode.MAIN_ID)
	_run(eng, TargetNode.MAIN_ID)
	assert_object(Protocols.security_node(eng.job.level)).is_null()
	var events := _run(eng, node.uid)
	assert_bool(GameEvents.has(events, &"SecurityPulse")).is_true()
	assert_bool(GameEvents.has(events, &"SecurityCancelled")).is_false()


func test_other_databases_failed_breaches_and_interrupts_never_cancel() -> void:
	var eng := _engine(3)
	var node := _marked(eng)
	node.ice.clear()
	node.defense = 99999
	assert_bool(GameEvents.has(_run(eng, node.uid), &"SecurityCancelled")).is_false()
	for db in eng.job.level.databases:
		if not db.marked:
			_weaken(db)
			db.discovered = true
			db.locked = false
			assert_bool(GameEvents.has(_run(eng, db.uid), &"SecurityCancelled")).is_false()
			break
	assert_bool(Protocols.pulse(eng.job.level)).is_true()
	# Every Interrupt source at once leaves Security alone.
	var comp := RunResolver.compute(eng.job, eng.job.level, eng.job.level.main, TestFixtures.cards(["9H", "TH:breaker", "JH"]))
	assert_int(comp.breaks_available).is_equal(3)
	assert_str(comp.pulse).is_equal(Protocols.ALERTS[2])


func test_policy_job_replays_and_digest_covers_the_cancel() -> void:
	var bot := HeuristicBot.new(5)
	bot.cancel_security = true
	bot.samples = 2
	var cfg := {"seed": 8, "protocols": true, "rig": true, "routes": true, "route_version": NetworkRoutes.VERSION, "unlock_all": false}
	var rec := JobRunner.run_job(cfg, bot)
	assert_int(rec.rejected).is_zero()
	var eng := _engine(2)
	var before := eng.digest()
	eng.job.level.security_cancelled = true
	assert_int(eng.digest()).is_not_equal(before)
