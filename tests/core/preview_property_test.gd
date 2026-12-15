extends GdUnitTestSuite
## Property tests: the preview is the resolution (GDD 17.3), previews never mutate state, and replays are exact.

const GAMES: int = 14
const PREVIEW_GAMES: int = 70
const STEPS_PER_GAME: int = 90

func _types(events: Array) -> Array:
	return events.map(func(ev: GameEvent) -> String: return String(ev.type))

func _event(events: Array, type: StringName) -> GameEvent:
	for ev in events:
		if ev.type == type:
			return ev
	return null

func _clone(eng: JobEngine) -> JobEngine:
	return JobEngine.replay(eng.config, eng.job.action_log)

func _config(game: int) -> Dictionary:
	var decks: Array = ["standard_issue", "monochrome", "courier"]
	return {"seed": 1000 + game, "starter_deck": decks[game % decks.size()], "unlock_all": game % 2 == 0}

func test_the_preview_of_a_run_equals_its_resolution() -> void:
	var checked_runs: int = 0
	var checked_options: int = 0
	for g in PREVIEW_GAMES:
		var eng: JobEngine = JobEngine.create(_config(g))
		eng.start()
		var agent := RandomAgent.new(g + 7)
		for step in STEPS_PER_GAME:
			if eng.job.phase in [JobState.Phase.WON, JobState.Phase.LOST]:
				break
			var cmd: Command = agent.next_command(eng)
			if cmd.type != Commands.RUN:
				eng.apply(cmd)
				continue
			var before: int = eng.digest()
			var preview: Dictionary = PreviewBuilder.build(eng.job, int(cmd.args["target"]), cmd.args["cards"])
			assert_int(eng.digest()).is_equal(before)
			if not preview["valid"]:
				continue
			var comp: RunComputation = preview["computation"]
			var options: Array = preview["options"]
			for opt in options:
				var sim: JobEngine = _clone(eng)
				var ev: Array = sim.apply(cmd)
				assert_array(_types(ev)).not_contains(["CommandRejected"])
				var scored: GameEvent = _event(ev, &"HandScored")
				assert_int(scored.data["hand_score"]).is_equal(comp.hand_score)
				assert_int(scored.data["unguarded"]).is_equal(comp.unguarded_score)
				var st: Settlement = opt["settlement"]
				if sim.job.phase == JobState.Phase.AWAITING_PAYMENT:
					ev = sim.apply(Commands.pay_scrape(opt["paid_uids"]))
				else:
					assert_array(opt["paid_uids"]).is_empty()
				if comp.severed:
					assert_that(_event(ev, &"RunCancelled")).is_not_null()
				else:
					var applied: GameEvent = _event(ev, &"ScoreApplied")
					assert_int(applied.data["cost"]).is_equal(st.cost)
					assert_int(applied.data["net"]).is_equal(st.net)
					assert_int(applied.data["main_gain"]).is_equal(st.main_gain)
					var breached: GameEvent = _event(ev, &"DatabaseBreached")
					assert_bool(breached != null).is_equal(st.breach)
					if breached != null:
						assert_int(breached.data["overflow"]).is_equal(st.overflow)
						assert_int(breached.data["creds"]).is_equal(st.creds_gain)
				checked_options += 1
			checked_runs += 1
			eng.apply(cmd)
	assert_int(checked_runs).is_greater(100)
	assert_int(checked_options).is_greater(checked_runs - 1)

func test_previews_and_payment_options_never_mutate_state_or_consume_randomness() -> void:
	var eng: JobEngine = JobEngine.create({"seed": 77})
	eng.start()
	var agent := RandomAgent.new(3)
	for step in 60:
		if eng.job.phase in [JobState.Phase.WON, JobState.Phase.LOST]:
			break
		var before: int = eng.digest()
		var level: LevelState = eng.job.level
		if level != null and eng.job.phase == JobState.Phase.LEVEL:
			for k in 5:
				PreviewBuilder.build(eng.job, 0, level.hand.slice(0, k + 1).map(func(c: CardInstance) -> int: return c.uid))
		assert_int(eng.digest()).is_equal(before)
		eng.apply(agent.next_command(eng))

func test_replaying_the_action_log_reproduces_the_state_exactly() -> void:
	for g in GAMES:
		var eng: JobEngine = JobEngine.create(_config(g))
		eng.start()
		var agent := RandomAgent.new(g + 99)
		for step in STEPS_PER_GAME * 2:
			if eng.job.phase in [JobState.Phase.WON, JobState.Phase.LOST]:
				break
			eng.apply(agent.next_command(eng))
		var round_trip: Array = JSON.parse_string(JSON.stringify(eng.job.action_log))
		var copy: JobEngine = JobEngine.replay(JSON.parse_string(JSON.stringify(eng.config)), round_trip)
		assert_int(copy.digest()).is_equal(eng.digest())
		assert_int(copy.job.action_log.size()).is_equal(eng.job.action_log.size())

func test_card_and_pile_conservation_through_random_play() -> void:
	for g in 6:
		var eng: JobEngine = JobEngine.create(_config(g))
		eng.start()
		var agent := RandomAgent.new(g + 5)
		for step in 150:
			if eng.job.phase in [JobState.Phase.WON, JobState.Phase.LOST]:
				break
			eng.apply(agent.next_command(eng))
			var lv: LevelState = eng.job.level
			if lv == null or eng.job.phase == JobState.Phase.SHOP:
				continue
			var in_piles: int = lv.hand.size() + lv.draw_pile.size() + lv.discard_pile.size() + lv.exiled.size()
			assert_int(in_piles).is_equal(eng.job.deck.size())
