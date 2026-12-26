extends GdUnitTestSuite
## Step P1: Script upgrades, Daemon picks and the targets that go with them (demo route version 10).


func _config(version := NetworkRoutes.VERSION, seed_value := 1) -> Dictionary:
	return {"seed": seed_value, "protocols": true, "rig": true, "routes": true,
		"route_version": version, "unlock_all": false, "starter_deck": &"standard_issue"}


func _engine(version := NetworkRoutes.VERSION, seed_value := 1) -> JobEngine:
	var eng := JobEngine.create(_config(version, seed_value))
	eng.start()
	if eng.job.phase == JobState.Phase.AWAITING_DATA:
		eng.apply(Commands.pick_data(-1))
	eng.job.level.main.ice.clear()
	return eng


func _play(job: JobState, specs: Array) -> RunComputation:
	return RunResolver.compute(job, job.level, job.level.main, TestFixtures.cards(specs))


## Clears the current Server with one Ping and leaves its offer open.
func _clear(eng: JobEngine) -> void:
	var level := eng.job.level
	level.score = level.target_score - 1
	level.main.ice.clear()
	eng.apply(Commands.run(TargetNode.MAIN_ID, [level.hand[0].uid]))


func _advance(eng: JobEngine, picks: Array) -> void:
	for pick: int in picks:
		_clear(eng)
		eng.apply(Commands.pick_data(pick))
		eng.apply(Commands.go_deeper())
		if eng.job.phase == JobState.Phase.SHOP:
			eng.apply(Commands.next_level())


func _market(version := NetworkRoutes.VERSION) -> JobEngine:
	var eng := _engine(version)
	_advance(eng, [-1])
	_clear(eng)
	eng.apply(Commands.pick_data(-1))
	eng.apply(Commands.go_deeper())
	assert_int(eng.job.phase).is_equal(JobState.Phase.SHOP)
	return eng


func _kinds(eng: JobEngine) -> Array:
	return eng.job.pending_data.options.map(func(o: Dictionary) -> String: return str(o.keys()[0]))


func _event(events: Array[GameEvent], type: StringName) -> GameEvent:
	for ev in events:
		if ev.type == type:
			return ev
	return null


# Version 10 upgrades: one Script, a flat bonus. Since version 11 see protocol_power_test.gd.
# --- upgrades and scoring ---------------------------------------------------------------------------

func test_an_upgrade_adds_points_and_mult_to_that_script_only() -> void:
	var job := _engine(10).job
	var pair := _play(job, ["9H", "9C"])
	var ping := _play(job, ["9H"])
	job.script_levels[Combos.PAIR] = 1
	var better := _play(job, ["9H", "9C"])
	assert_int(better.points).is_equal(pair.points + 20)
	assert_float(better.mult).is_equal(pair.mult + 3.0)
	assert_int(better.base_points).is_equal(30)
	assert_int(better.base_mult).is_equal(5)
	assert_int(_play(job, ["9H"]).hand_score).is_equal(ping.hand_score)


func test_upgrades_stack() -> void:
	var job := _engine(10).job
	job.script_levels[Combos.PAIR] = 2
	assert_int(ScriptUpgrades.base_points(job, Combos.PAIR)).is_equal(50)
	assert_int(ScriptUpgrades.base_mult(job, Combos.PAIR)).is_equal(8)


func test_the_vault_rule_and_ice_work_on_the_upgraded_script() -> void:
	var job := _engine(10).job
	job.script_levels[Combos.PAIR] = 1
	job.level.rule = &"aegis_adaptive"
	job.level.used_combos[Combos.PAIR] = true
	assert_float(_play(job, ["9H", "9C"]).mult).is_equal(4.0)
	job.level.rule = &""
	var ice := IceInstance.new()
	ice.uid = 500
	ice.ice_id = &"wraith"
	ice.subs.assign([{"id": &"DEGRADE"}])
	job.level.main.ice.append(ice)
	# Half of 30 base Points, plus two 9s.
	assert_int(_play(job, ["9H", "9C"]).points).is_equal(15 + 18)


func test_the_breakdown_names_the_script_level() -> void:
	var job := _engine(10).job
	job.script_levels[Combos.PAIR] = 1
	var comp := RunResolver.compute(job, job.level, job.level.main, TestFixtures.cards(["9H", "9C"]), true)
	assert_str(comp.steps[0].source).is_equal("Echo Lv 2")
	assert_int(comp.steps[0].points).is_equal(30)
	job.script_levels.clear()
	comp = RunResolver.compute(job, job.level, job.level.main, TestFixtures.cards(["9H", "9C"]), true)
	assert_str(comp.steps[0].source).is_equal("Script base")


func test_the_offer_upgrades_the_script_played_most() -> void:
	var job := _engine().job
	assert_int(ScriptUpgrades.favourite(job)).is_equal(-1)
	job.script_plays = {Combos.PAIR: 2, Combos.FLUSH: 1, Combos.HIGH_CARD: 1}
	assert_int(ScriptUpgrades.favourite(job)).is_equal(Combos.PAIR)
	# On a tie the stronger Script wins, whichever was played first.
	job.script_plays = {Combos.HIGH_CARD: 2, Combos.FLUSH: 2, Combos.PAIR: 2}
	assert_int(ScriptUpgrades.favourite(job)).is_equal(Combos.FLUSH)


func test_every_run_counts_as_a_play_for_the_whole_job() -> void:
	var eng := _engine()
	var hand := eng.job.level.hand
	eng.job.level.target_score = 99999
	eng.apply(Commands.run(TargetNode.MAIN_ID, [hand[0].uid]))
	eng.apply(Commands.run(TargetNode.MAIN_ID, [hand[0].uid]))
	assert_dict(eng.job.script_plays).is_equal({Combos.HIGH_CARD: 2})


# --- offers -------------------------------------------------------------------------------------------

func test_jack_in_offers_three_different_daemons() -> void:
	for seed_value in range(1, 30):
		var eng := JobEngine.create(_config(NetworkRoutes.VERSION, seed_value))
		eng.start()
		assert_array(_kinds(eng)).contains_exactly(["daemon", "daemon", "daemon"])
		var ids := {}
		for option in eng.job.pending_data.options:
			ids[option.daemon] = true
		assert_int(ids.size()).is_equal(3)


func test_overdrive_and_ghost_protocol_are_in_the_daemon_pool() -> void:
	assert_int(_engine().job.unlocked_daemons.size()).is_equal(10)
	assert_int(_engine(10).job.unlocked_daemons.size()).is_equal(8)
	assert_array(_engine().job.unlocked_daemons.keys()).contains([&"overdrive", &"ghost_protocol"])
	assert_int(_engine(9).job.unlocked_daemons.size()).is_equal(6)


func test_the_first_and_third_clear_offer_two_cards_or_an_upgrade() -> void:
	var eng := _engine()
	_clear(eng)
	assert_array(_kinds(eng)).contains_exactly(["card", "card", "script"])
	var played := eng.job.level.used_combos.keys()[0] as int
	assert_int(eng.job.pending_data.options[2].script).is_equal(played)
	var picked := _event(eng.apply(Commands.pick_data(2)), &"DataPicked")
	assert_int(picked.data.script).is_equal(played)
	assert_int(picked.data.level).is_equal(2)
	assert_dict(eng.job.script_levels).is_equal({played: 1})
	eng.apply(Commands.go_deeper())
	_advance(eng, [-1])
	_clear(eng)
	assert_int(eng.job.level.index).is_equal(3)
	assert_array(_kinds(eng)).contains_exactly(["card", "card", "script"])


func test_the_second_clear_offers_three_daemons() -> void:
	var eng := _engine()
	_advance(eng, [-1])
	eng.job.daemons.assign([&"overclock"])
	_clear(eng)
	assert_array(_kinds(eng)).contains_exactly(["daemon", "daemon", "daemon"])
	for option in eng.job.pending_data.options:
		assert_str(String(option.daemon)).is_not_equal("overclock")


func test_the_second_clear_offers_cards_or_an_upgrade_when_ram_is_full() -> void:
	var eng := _engine()
	_advance(eng, [-1])
	eng.job.daemons.assign([&"overclock", &"duo", &"crowbar"])
	_clear(eng)
	assert_array(_kinds(eng)).contains_exactly(["card", "card", "script"])


func test_a_job_holds_three_upgrades_at_most() -> void:
	var eng := _engine()
	eng.job.script_levels = {Combos.PAIR: 2, Combos.FLUSH: 1}
	_clear(eng)
	assert_array(_kinds(eng)).contains_exactly(["card", "card", "card"])
	assert_bool(ScriptUpgrades.can_upgrade(eng.job)).is_false()


# --- Market --------------------------------------------------------------------------------------------

func test_the_market_sells_one_upgrade() -> void:
	var eng := _market()
	eng.job.creds = 20
	var combo := ScriptUpgrades.favourite(eng.job)
	var sold := _event(eng.apply(Commands.buy_upgrade()), &"ScriptUpgraded")
	assert_int(sold.data.script).is_equal(combo)
	assert_int(sold.data.level).is_equal(2)
	assert_int(sold.data.price).is_equal(5)
	assert_int(eng.job.creds).is_equal(15)
	assert_dict(eng.job.script_levels).is_equal({combo: 1})
	assert_bool(GameEvents.is_rejected(eng.apply(Commands.buy_upgrade()))).is_true()
	assert_int(eng.job.creds).is_equal(15)


func test_the_market_refuses_an_upgrade_it_cannot_sell() -> void:
	var eng := _market()
	eng.job.creds = 4
	assert_bool(GameEvents.is_rejected(eng.apply(Commands.buy_upgrade()))).is_true()
	eng.job.creds = 20
	eng.job.script_levels = {Combos.PAIR: 3}
	assert_bool(GameEvents.is_rejected(eng.apply(Commands.buy_upgrade()))).is_true()
	var old := _market(9)
	old.job.creds = 20
	assert_bool(GameEvents.is_rejected(old.apply(Commands.buy_upgrade()))).is_true()
	assert_bool(GameEvents.is_rejected(_engine().apply(Commands.buy_upgrade()))).is_true()


# --- targets and rewards -------------------------------------------------------------------------------

func test_targets_climb_with_the_stronger_builds() -> void:
	var job := _engine().job
	var targets := range(1, 5).map(func(i: int) -> int: return LevelTable.target_for(job, i))
	assert_array(targets).contains_exactly([450, 1100, 2300, 3800])
	assert_int(job.level.target_score).is_equal(450)
	var old := _engine(9).job
	assert_array(range(1, 5).map(func(i: int) -> int: return LevelTable.target_for(old, i))).contains_exactly([445, 770, 1405, 1555])
	assert_int(old.level.target_score).is_equal(445)


func test_secure_archives_pays_ten() -> void:
	assert_int(Extraction.base_reward(_engine().job, 3)).is_equal(10)
	assert_int(Extraction.base_reward(_engine(9).job, 3)).is_equal(6)


# --- older Jobs and replays ------------------------------------------------------------------------------

func test_older_route_versions_keep_their_offers() -> void:
	var eng := JobEngine.create(_config(9))
	eng.start()
	assert_array(_kinds(eng)).contains_exactly(["card", "daemon", "creds"])
	eng = _engine(9)
	_clear(eng)
	assert_array(_kinds(eng)).contains_exactly(["card", "card", "card"])
	assert_bool(ScriptUpgrades.can_upgrade(eng.job)).is_false()


func test_a_job_with_upgrades_replays_from_its_saved_log() -> void:
	# Play the Job for real, so the log alone rebuilds it.
	var bot := JobRunner.make_bot("novice", 1)
	var played := JobEngine.create(_config(NetworkRoutes.VERSION, 7))
	played.start()
	var upgraded := false
	while not played.job.is_over():
		var cmd := JobRunner._next_command(played, bot)
		if not played.job.pending_data.is_empty() and played.job.pending_data.options.back().has("script"):
			cmd = Commands.pick_data(2)
			upgraded = true
		assert_bool(GameEvents.is_rejected(played.apply(cmd))).is_false()
	assert_bool(upgraded).is_true()
	var again := JobEngine.replay(_config(NetworkRoutes.VERSION, 7), JSON.parse_string(JSON.stringify(played.job.action_log)))
	assert_int(again.digest()).is_equal(played.digest())
	assert_dict(again.job.script_levels).is_equal(played.job.script_levels)


func test_the_digest_sees_script_levels() -> void:
	var eng := _engine()
	var before := eng.digest()
	eng.job.script_levels[Combos.PAIR] = 1
	assert_int(eng.digest()).is_not_equal(before)
