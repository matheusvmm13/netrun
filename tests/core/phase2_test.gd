extends GdUnitTestSuite
## Phase 2: scoring-only Interrupts, the Hunter's Trace effect and the Trace breakdown (demo route version 6).


func _job(version := NetworkRoutes.VERSION) -> JobState:
	var eng := JobEngine.create({"seed": 1, "protocols": true, "rig": true, "routes": true, "route_version": version,
		"unlock_all": false, "starter_deck": &"standard_issue"})
	eng.start()
	if eng.job.phase == JobState.Phase.AWAITING_DATA:
		eng.apply(Commands.pick_data(-1))
	eng.job.level.main.ice.clear()
	return eng.job


func _guard(job: JobState, subs: Array, ice_id: StringName = &"tarpit") -> IceInstance:
	var ice := IceInstance.new()
	ice.uid = 500 + job.level.main.ice.size()
	ice.ice_id = ice_id
	ice.subs.assign(subs)
	job.level.main.ice.append(ice)
	return ice


func _play(job: JobState, specs: Array) -> RunComputation:
	return RunResolver.compute(job, job.level, job.level.main, TestFixtures.cards(specs))


func test_only_scoring_cards_grant_interrupts() -> void:
	var job := _job()
	# Two Ghosts selected, one scores.
	assert_int(_play(job, ["7H", "5H"]).breaks_available).is_equal(0)
	# Two scoring Ghosts.
	assert_int(_play(job, ["7H", "7H"]).breaks_available).is_equal(1)
	# Four protocols: the pair scores, the rest are spare.
	assert_int(_play(job, ["3C", "7H", "7D", "2S"]).breaks_available).is_equal(0)
	# Four protocols, all scoring in a Double Echo.
	assert_int(_play(job, ["7H", "7D", "2S", "2C"]).breaks_available).is_equal(1)
	# Chain and Stream keep theirs.
	assert_int(_play(job, ["4S", "5D", "6S"]).breaks_available).is_equal(1)
	assert_int(_play(job, ["3S", "6S", "9S", "JS"]).breaks_available).is_equal(1)


func test_breaker_needs_to_score_and_shielded_chip_grants_nothing() -> void:
	var job := _job()
	assert_int(_play(job, ["TS:breaker"]).breaks_available).is_equal(1)
	assert_int(_play(job, ["7D", "7C", "TS:breaker"]).breaks_available).is_equal(0)
	assert_int(_play(job, ["8H:shielded"]).breaks_available).is_equal(0)


func test_older_route_versions_keep_selected_card_interrupts() -> void:
	var job := _job(5)
	assert_int(_play(job, ["7H", "5H"]).breaks_available).is_equal(1)
	assert_int(_play(job, ["7D", "7C", "TS:breaker"]).breaks_available).is_equal(1)
	assert_int(_play(job, ["8H:shielded"]).breaks_available).is_equal(1)


func test_ice_that_gets_through_suppresses_the_interrupts_of_its_cards() -> void:
	var job := _job()
	_guard(job, [{"id": &"SHRED", "x": 5}, {"id": &"SUIT_LOCK", "suit": CardInstance.HEARTS}], &"barrier")
	# One Ghost Interrupt cannot reach the lock, so the lock takes it away.
	var lost := _play(job, ["7H", "7H"])
	assert_int(lost.breaks_available).is_equal(0)
	assert_int(lost.breaks_suppressed).is_equal(1)
	assert_bool(lost.ghost_interrupt).is_false()
	assert_bool(lost.fired.any(func(row: Dictionary) -> bool: return row.broken)).is_false()
	# A second Interrupt stops the lock, so both hold.
	var held := _play(job, ["4S", "5H", "6H"])
	assert_int(held.breaks_available).is_equal(2)
	assert_bool(held.fired.all(func(row: Dictionary) -> bool: return row.broken)).is_true()


func test_purge_suppresses_breaker_but_not_a_script_interrupt() -> void:
	var job := _job()
	_guard(job, [{"id": &"SHRED", "x": 5}, {"id": &"SHRED", "x": 5}, {"id": &"PURGE"}], &"wraith")
	var comp := _play(job, ["8D", "9D", "TS:breaker"])
	assert_int(comp.breaks_available).is_equal(1)
	assert_int(comp.breaks_suppressed).is_equal(1)


func test_shielded_cards_keep_their_ghost_interrupt() -> void:
	var job := _job()
	_guard(job, [{"id": &"SHRED", "x": 5}, {"id": &"SUIT_LOCK", "suit": CardInstance.HEARTS}], &"barrier")
	assert_int(_play(job, ["8H:shielded", "8H:shielded"]).breaks_available).is_equal(1)


func test_every_fired_effect_agrees_with_the_final_interrupt_count() -> void:
	var rng := Pcg32.new()
	rng.seed_with(9, 1)
	var job := _job()
	for n in 400:
		job.level.main.ice.clear()
		var ids: Array = [&"sentry", &"barrier", &"scrambler", &"leech", &"wraith", &"tripwire"]
		for g in 1 + rng.bounded(3):
			job.level.main.ice.append(TestFixtures.ice(ids[rng.bounded(ids.size())], 600 + g, 600, rng.bounded(4)))
		var specs: Array = []
		for c in 1 + rng.bounded(5):
			var suit: String = CardInstance.SUIT_LETTERS[rng.bounded(4)]
			specs.append("89T"[rng.bounded(3)] + suit + ([":breaker", ":shielded", "", ""][rng.bounded(4)]))
		var comp := _play(job, specs)
		var locked := {}
		var purged := false
		var used := 0
		for i in comp.fired.size():
			var row: Dictionary = comp.fired[i]
			assert_bool(row.broken).is_equal(i < comp.breaks_available)
			used += int(row.broken)
			if not row.broken and row.sub == &"SUIT_LOCK":
				locked[int(row.effect.suit)] = true
			if not row.broken and row.sub == &"PURGE":
				purged = true
		assert_int(used).is_less_equal(comp.breaks_available)
		# Recount from the finished Run.
		var types := {}
		var expected := int(comp.combo in [Protocols.CHAIN, Protocols.STREAM])
		for k in comp.scoring:
			var card: CardInstance = comp.cards[k]
			var immune := card.effect_id == &"shielded"
			if immune or not locked.has(card.suit):
				types[card.suit] = int(types.get(card.suit, 0)) + 1
				if card.effect_id == &"breaker" and not purged:
					expected += 1
		expected += ProtocolPower.GHOST_INTERRUPTS[int(types.get(CardInstance.HEARTS, 0))] + int(types.size() == 4)
		assert_int(comp.breaks_available).is_equal(expected)

func test_trace_parts_name_every_source_and_sum_to_the_gain() -> void:
	var job := _job()
	job.level.index = 3
	job.level.runs_left = job.level.runs_total - 2
	job.hardware.append("filter")
	_guard(job, [{"id": &"THROTTLE"}, {"id": &"HUNT", "n": 2}], &"sentry")
	_guard(job, [{"id": &"LOCKOUT"}])
	var comp := _play(job, ["7D"])
	var note := ScorePlayback.trace_note(RigRules.trace_parts(job, job.level, comp))
	assert_str(note).is_equal("Server %+d  ·  Signal Filter -1  ·  Sentry +4  ·  Tarpit +1  ·  Security +3" % RigRules.SERVER_TRACE[2])
	assert_int(comp.trace_gain).is_equal(int(RigRules.SERVER_TRACE[2]) + 7)
	# A Chain stops the Sentry's first effect only.
	assert_str(ScorePlayback.trace_note(RigRules.trace_parts(job, job.level, _play(job, ["4S", "5D", "6S"])))).contains("Sentry +3")
	job.level.main.ice.remove_at(0)
	assert_str(ScorePlayback.trace_note(RigRules.trace_parts(job, job.level, _play(job, ["4S", "5D", "6S"])))).contains("Tarpit interrupted")


func test_generated_sentries_hunt_only_under_the_new_rules() -> void:
	for version in [5, NetworkRoutes.VERSION]:
		var found := false
		for seed_value in range(1, 30):
			var eng := JobEngine.create({"seed": seed_value, "protocols": true, "rig": true, "routes": true, "route_version": version, "unlock_all": false})
			eng.start()
			var level := LevelGenerator.generate(eng.job, 2)
			for node in [level.main] + level.databases:
				for ice in node.ice:
					if ice.ice_id == &"sentry":
						found = true
						assert_bool(ice.subs.any(func(sub: Dictionary) -> bool: return sub.id == &"HUNT")).is_equal(version >= 6)
		assert_bool(found).is_true()


func test_committed_run_reports_the_same_parts_as_the_preview() -> void:
	var eng := JobEngine.create({"seed": 4, "protocols": true, "rig": true, "routes": true, "route_version": NetworkRoutes.VERSION, "unlock_all": false})
	eng.start()
	eng.apply(Commands.pick_data(-1))
	_guard(eng.job, [{"id": &"THROTTLE"}, {"id": &"HUNT", "n": 2}], &"sentry")
	var uids := [eng.job.level.hand[0].uid]
	var comp: RunComputation = PreviewBuilder.build(eng.job, TargetNode.MAIN_ID, uids).computation
	var parts := RigRules.trace_parts(eng.job, eng.job.level, comp)
	var events := eng.apply(Commands.run_with_scrape(TargetNode.MAIN_ID, uids, []))
	var event: GameEvent = events.filter(func(e: GameEvent) -> bool: return e.type == &"TraceChanged")[0]
	assert_int(event.data.amount).is_equal(comp.trace_gain)
	assert_array(event.data.parts).is_equal(parts)
