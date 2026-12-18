extends GdUnitTestSuite

func _engine() -> JobEngine:
	var e := JobEngine.create({"seed": 15, "rig": true, "protocols": true, "unlock_all": false})
	e.start()
	return e

func test_trace_loss_overrides_a_clear_and_replays() -> void:
	var e := _engine()
	# A Run is still paid even when it would clear the final objective.
	e.job.trace = 99
	var cards: Array = PlayFinder.best_plays(e.job, e.job.level.main, PlayFinder.subsets(e.job.level.hand, true))[0].cards
	var events := e.apply(Commands.run(0, PlayFinder.uids(cards)))
	assert_bool(GameEvents.has(events, &"JobLost")).is_true()
	assert_int(e.job.trace).is_equal(100)

func test_hardware_cooling_and_full_job_replay() -> void:
	var rec := JobRunner.run_job({"seed": 15, "rig": true, "protocols": true, "unlock_all": false}, GreedyBot.new())
	assert_bool(rec.won).is_true()
	assert_int(rec.trace).is_less(100)
	assert_bool(rec.hardware.has("filter")).is_true()
	assert_int(rec.trace).is_greater(0)

func test_pulse_stays_on_third_run_with_six_attempts() -> void:
	var e := _engine()
	e.job.level.index = 2
	e.job.level.runs_left = 4
	assert_bool(Protocols.pulse(e.job.level)).is_true()
	e.job.level.runs_left = 3
	assert_bool(Protocols.pulse(e.job.level)).is_false()

func test_rejected_hardware_purchase_is_atomic() -> void:
	var e := _engine()
	var before := e.digest()
	assert_bool(GameEvents.is_rejected(e.apply(Command.new(&"BuyHardware", {"id": "filter"})))).is_true()
	assert_int(e.digest()).is_equal(before)
