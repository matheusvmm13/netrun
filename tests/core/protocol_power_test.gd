extends GdUnitTestSuite
## The rebalance of route version 11: growing protocols, builds, Daemons that need a build and offers that fit it.


func _engine(version := NetworkRoutes.VERSION, seed_value := 1) -> JobEngine:
	var eng := JobEngine.create({"seed": seed_value, "protocols": true, "rig": true, "routes": true,
		"route_version": version, "unlock_all": false, "starter_deck": &"standard_issue"})
	eng.start()
	if eng.job.phase == JobState.Phase.AWAITING_DATA:
		eng.apply(Commands.pick_data(-1))
	eng.job.level.main.ice.clear()
	return eng


func _play(job: JobState, specs: Array) -> RunComputation:
	return RunResolver.compute(job, job.level, job.level.main, TestFixtures.cards(specs))


func test_force_points_climb_with_each_scoring_card() -> void:
	var job := _engine().job
	assert_int(_play(job, ["9S"]).force_points).is_equal(0)
	assert_int(_play(job, ["9S", "9S"]).force_points).is_equal(15)
	assert_int(_play(job, ["3S", "4S", "5S"]).force_points).is_equal(30)
	assert_int(_play(job, ["3S", "6S", "9S", "JS"]).force_points).is_equal(50)
	assert_int(_play(job, ["2S", "4S", "6S", "9S", "JS"]).force_points).is_equal(80)


func test_logic_adds_mult_and_spare_cards_do_not_count() -> void:
	var job := _engine().job
	var three := _play(job, ["3D", "4D", "5D"])
	assert_int(three.logic_bonus).is_equal(4)
	assert_float(three.mult).is_equal(float(three.base_mult + 4))
	assert_int(_play(job, ["9D", "9C", "3D", "5D"]).logic_bonus).is_equal(0)


func test_cache_turns_held_creds_into_points() -> void:
	var job := _engine().job
	job.creds = 10
	var rich := _play(job, ["3C", "4C", "5C"])
	assert_int(rich.cache_gain).is_equal(2)
	job.creds = 0
	assert_int(rich.points - _play(job, ["3C", "4C", "5C"]).points).is_equal(20)
	job.creds = 99
	assert_int(_play(job, ["3C", "4C", "5C"]).points).is_equal(rich.points + 10)


func test_ghost_interrupts_more_ice_and_lowers_trace() -> void:
	var job := _engine().job
	var plain := _play(job, ["3S", "6S", "9S", "JS"])
	var ghosts := _play(job, ["3H", "6H", "9H", "JH"])
	assert_int(ghosts.breaks_available - plain.breaks_available).is_equal(2)
	assert_int(plain.trace_gain - ghosts.trace_gain).is_equal(4)
	var full := _play(job, ["2H", "4H", "6H", "9H", "JH"])
	assert_int(full.trace_gain).is_equal(0)


func test_a_locked_protocol_has_no_effect() -> void:
	var job := _engine().job
	var ice := IceInstance.new()
	ice.uid = 90
	ice.ice_id = &"test"
	ice.subs = [{"id": &"SUIT_LOCK", "suit": CardInstance.DIAMONDS}, {"id": &"SUIT_LOCK", "suit": CardInstance.DIAMONDS}]
	job.level.main.ice.append(ice)
	# A Chain interrupts one effect, so the second one locks Logic.
	assert_int(_play(job, ["3D", "4D", "5D"]).logic_bonus).is_equal(0)


func test_the_splitter_counts_one_more_card_of_a_running_protocol() -> void:
	var job := _engine().job
	job.daemons.assign([&"splitter"])
	assert_int(_play(job, ["9S"]).force_points).is_equal(0)
	assert_int(_play(job, ["9S", "9S"]).force_points).is_equal(30)
	assert_int(_play(job, ["2S", "4S", "6S", "9S", "JS"]).force_points).is_equal(80)


func test_older_jobs_keep_the_flat_protocols_and_daemons() -> void:
	var job := _engine(10).job
	job.daemons.assign([&"overclock"])
	var comp := _play(job, ["3S", "4S", "5S"])
	assert_int(comp.force_points).is_equal(9)
	assert_float(comp.mult).is_equal(float(comp.base_mult + int(DaemonCatalogue.DEFS[&"overclock"].n)))
	job.script_levels = {Combos.PAIR: 1}
	assert_int(ScriptUpgrades.base_points(job, Combos.PAIR)).is_equal(Combos.base_points(Combos.PAIR) + ScriptUpgrades.POINTS)
	assert_int(ScriptUpgrades.upgrades(job, Combos.THREE_OF_A_KIND)).is_equal(0)


func test_one_upgrade_lifts_every_script_of_its_build() -> void:
	var job := _engine().job
	job.script_levels = {Combos.PAIR: 1}
	assert_int(ScriptUpgrades.upgrades(job, Combos.FOUR_OF_A_KIND)).is_equal(1)
	assert_int(ScriptUpgrades.upgrades(job, Protocols.CHAIN)).is_equal(0)
	assert_int(ScriptUpgrades.total(job)).is_equal(1)
	var base := Combos.base_points(Combos.FOUR_OF_A_KIND)
	assert_int(ScriptUpgrades.base_points(job, Combos.FOUR_OF_A_KIND)).is_equal(base + ceili(base / 2.0))


func test_overclock_grows_with_the_same_script_and_stops_at_its_limit() -> void:
	var job := _engine().job
	job.daemons.assign([&"overclock"])
	var gain := func() -> int:
		var comp := _play(job, ["9S", "9C"])
		return int(comp.mult) - comp.base_mult
	assert_int(gain.call()).is_equal(0)
	job.script_plays = {Combos.PAIR: 2}
	assert_int(gain.call()).is_equal(2)
	job.script_plays = {Combos.PAIR: 9}
	assert_int(gain.call()).is_equal(4)


func test_family_daemons_only_reward_their_build() -> void:
	var job := _engine().job
	job.daemons.assign([&"duo", &"packet_train"])
	for specs: Array in [["9S", "9C"], ["3S", "4C", "5H"]]:
		var comp := _play(job, specs)
		assert_float(comp.mult).is_equal(float(comp.base_mult + 3))
	assert_float(_play(job, ["9S"]).mult).is_equal(1.0)


func test_overdrive_needs_an_upgraded_build() -> void:
	var job := _engine().job
	job.daemons.assign([&"overdrive"])
	var plain := _play(job, ["9S", "9C"])
	assert_float(plain.mult).is_equal(float(plain.base_mult))
	job.script_levels = {Combos.PAIR: 1}
	var upgraded := _play(job, ["9S", "9C"])
	assert_float(upgraded.mult).is_equal(upgraded.base_mult * 1.5)


func test_jack_in_offers_one_daemon_for_each_build() -> void:
	for seed_value in range(1, 11):
		var eng := JobEngine.create({"seed": seed_value, "protocols": true, "rig": true, "routes": true,
			"route_version": NetworkRoutes.VERSION, "unlock_all": false, "starter_deck": &"standard_issue"})
		eng.start()
		var families: Array = eng.job.pending_data.options.map(func(o: Dictionary) -> StringName: return DaemonCatalogue.def(o.daemon).family)
		assert_array(families).contains_exactly(BuildFit.FAMILIES)


func test_later_offers_hold_something_that_fits_the_build() -> void:
	for seed_value in range(1, 11):
		var job := _engine(NetworkRoutes.VERSION, seed_value).job
		job.script_plays = {Protocols.CHAIN: 3}
		job.level_number = 1
		var offer := Rewards.server_clear(job)
		assert_bool(offer.options.any(func(o: Dictionary) -> bool:
			return o.has("card") and BuildFit.card_fits(job, o.card.rank, o.card.suit))).is_true()
		job.level_number = 2
		job.shop = ShopState.new()
		ShopGenerator.fill(job, job.shop)
		assert_bool(job.shop.daemon_slots.any(func(id: StringName) -> bool: return BuildFit.daemon_fits(job, id))).is_true()


func test_the_outlook_names_the_effect_and_what_one_more_card_adds() -> void:
	var job := _engine().job
	var selected := TestFixtures.cards(["3S", "4S", "5S"])
	var rest := TestFixtures.cards(["9S", "9D"])
	rest[0].uid = 51
	rest[1].uid = 52
	var rows := ProtocolPower.outlook(job, selected, rest)
	assert_int(rows.size()).is_equal(1)
	assert_str(rows[0].effect).is_equal("+30 Points")
	assert_int(rows[0].next).is_equal(4)
	assert_str(rows[0].next_effect).is_equal("+50 Points")
	assert_array(ProtocolPower.boosts(job, selected, rest).map(func(b: Dictionary) -> int: return b.uid)).contains_exactly([51])
	assert_array(ProtocolPower.outlook(job, [], rest)).is_empty()


func test_a_card_that_weakens_the_script_is_not_a_boost() -> void:
	var job := _engine().job
	# A third Force card would not score next to a pair.
	var selected := TestFixtures.cards(["9S", "9S"])
	assert_array(ProtocolPower.boosts(job, selected, TestFixtures.cards(["4S"]))).is_empty()


func test_upgrading_another_script_of_the_build_adds_one_level() -> void:
	var job := _engine().job
	for bought: Array in [[Combos.PAIR, 2], [Combos.THREE_OF_A_KIND, 3], [Combos.FULL_HOUSE, 4]]:
		assert_int(ScriptUpgrades.apply(job, bought[0])).is_equal(bought[1])
	assert_int(ScriptUpgrades.total(job)).is_equal(3)
	assert_int(ScriptUpgrades.upgrades(job, Combos.PAIR)).is_equal(3)
