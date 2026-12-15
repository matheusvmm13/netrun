extends GdUnitTestSuite
## Scoring pipeline (GDD 5.3), subroutines (8.2), Scrape (8.4) and the worked examples of the GDD.

func _main_with(ice_list: Array) -> TargetNode:
	var t := TargetNode.new()
	t.is_main = true
	for i in ice_list:
		t.ice.append(i)
	return t

func _run(daemons: Array, target: TargetNode, specs: Array, level_target: int = 600, rule: StringName = &"") -> RunComputation:
	var j: JobState = TestFixtures.job(daemons)
	var l: LevelState = TestFixtures.level(level_target, rule)
	return TestFixtures.compute(j, l, target, specs)

func _plain() -> TargetNode:
	return _main_with([])

# --- GDD 5.4 worked example (no ICE) ---------------------------------------------------------

func test_gdd_5_4_worked_example_is_756() -> void:
	var comp: RunComputation = _run(["cache_line", "overclock", "overdrive"], _plain(),
		["9H:bonus_points", "9D", "3C:surge", "3S", "4H"])
	assert_int(comp.combo).is_equal(Combos.TWO_PAIR)
	assert_array(comp.scoring).is_equal([0, 1, 2, 3])
	assert_int(comp.points).is_equal(72)
	assert_float(comp.mult).is_equal(10.5)
	assert_int(comp.hand_score).is_equal(756)

func test_gdd_5_4_intermediate_steps() -> void:
	var step3: RunComputation = _run([], _plain(), ["9H", "9D", "3C", "3S", "4H"])
	assert_int(step3.points).is_equal(44)
	assert_float(step3.mult).is_equal(2.0)
	var step4: RunComputation = _run([], _plain(), ["9H:bonus_points", "9D", "3C:surge", "3S", "4H"])
	assert_int(step4.points).is_equal(52)
	assert_float(step4.mult).is_equal(3.0)
	var step5: RunComputation = _run(["cache_line", "overclock"], _plain(), ["9H:bonus_points", "9D", "3C:surge", "3S", "4H"])
	assert_int(step5.points).is_equal(72)
	assert_float(step5.mult).is_equal(6.0)

# --- GDD 7 Database worked example --------------------------------------------------------------

func _gdd7(daemons: Array) -> Dictionary:
	var j: JobState = TestFixtures.job(daemons)
	var l: LevelState = TestFixtures.level(520)
	var trip: IceInstance = TestFixtures.ice(&"tripwire", 100, 520)
	var db: TargetNode = TestFixtures.database(1, 2, 520, [trip])
	l.databases.append(db)
	j.level = l
	var comp: RunComputation = RunResolver.compute(j, l, db, TestFixtures.cards(["2H", "3H", "4H", "6H", "9H"]))
	return {"job": j, "db": db, "comp": comp, "ice": trip}

func test_gdd_7_database_numbers() -> void:
	assert_int(LevelTable.defense_of(2, 520)).is_equal(180)
	assert_int(IceCatalogue.scrape_cost(&"tripwire", 520)).is_equal(40)
	var plain: Dictionary = _gdd7([])
	assert_int(plain["comp"].points).is_equal(54)
	assert_int(plain["comp"].hand_score).is_equal(216)
	var oc: Dictionary = _gdd7(["overclock"])
	assert_int(oc["comp"].hand_score).is_equal(378)

func test_gdd_7_database_table() -> void:
	var plain: Dictionary = _gdd7([])
	var st_none: Settlement = ScrapeRules.settle(plain["job"], plain["comp"], plain["db"], [])
	assert_bool(st_none.breach).is_true()
	assert_int(st_none.overflow).is_equal(36)
	var st_pay: Settlement = ScrapeRules.settle(plain["job"], plain["comp"], plain["db"], [plain["ice"]])
	assert_int(st_pay.net).is_equal(176)
	assert_bool(st_pay.breach).is_false()
	var oc: Dictionary = _gdd7(["overclock"])
	var oc_none: Settlement = ScrapeRules.settle(oc["job"], oc["comp"], oc["db"], [])
	assert_int(oc_none.net).is_equal(378)
	assert_int(oc_none.overflow).is_equal(198)
	var oc_pay: Settlement = ScrapeRules.settle(oc["job"], oc["comp"], oc["db"], [oc["ice"]])
	assert_int(oc_pay.net).is_equal(338)
	assert_bool(oc_pay.breach).is_true()
	assert_int(oc_pay.overflow).is_equal(158)

# --- GDD 8.4 Main Server worked example ------------------------------------------------------------

func test_gdd_8_4_barrier_example() -> void:
	assert_int(IceCatalogue.scrape_cost(&"barrier", 950)).is_equal(85)
	var j: JobState = TestFixtures.job()
	var l: LevelState = TestFixtures.level(950, &"hardened_perimeter")
	var barrier: IceInstance = TestFixtures.ice(&"barrier", 100, 950, CardInstance.HEARTS)
	var main: TargetNode = _main_with([barrier])
	l.main = main
	var unguarded: RunComputation = RunResolver.compute(j, l, _plain(), TestFixtures.cards(["5S", "6H", "7D", "8C", "9S"]))
	assert_int(unguarded.hand_score).is_equal(260)
	var comp: RunComputation = RunResolver.compute(j, l, main, TestFixtures.cards(["5S", "6H", "7D", "8C", "9S"]))
	assert_int(comp.points).is_equal(51)
	assert_int(comp.hand_score).is_equal(204)
	assert_int(unguarded.hand_score - comp.hand_score).is_equal(56)
	var pay: Settlement = ScrapeRules.settle(j, comp, main, [barrier])
	assert_int(pay.net).is_equal(119)
	assert_int(ScrapeRules.settle(j, comp, main, []).net).is_equal(204)

# --- order of operations -----------------------------------------------------------------------------

func test_multiplicative_effects_apply_after_additive_ones() -> void:
	# Pair of 8s: Points 10+16=26, Mult 2. Surge +1 -> 3; Overclock +3 -> 6; Overdrive x1.75 -> 10.5; Glass Cannon x2 -> 21.
	var comp: RunComputation = _run(["overclock", "overdrive"], _plain(), ["8S", "8H:surge", "2C:glass_cannon", "5D"])
	assert_int(comp.combo).is_equal(Combos.PAIR)
	assert_int(comp.points).is_equal(26)
	assert_float(comp.mult).is_equal(10.5)
	var gc: RunComputation = _run(["overclock", "overdrive"], _plain(), ["8S:glass_cannon", "8H:surge"])
	assert_float(gc.mult).is_equal(21.0)
	assert_int(gc.hand_score).is_equal(26 * 21)

func test_daemon_hooks() -> void:
	var duo: RunComputation = _run(["duo"], _plain(), ["8S", "8H"])
	assert_float(duo.mult).is_equal(7.0)
	var no_pair: RunComputation = _run(["duo"], _plain(), ["8S", "9H", "TD", "JC", "QS"])
	assert_float(no_pair.mult).is_equal(4.0)
	var hat: RunComputation = _run(["black_hat"], _plain(), ["8S", "8H", "8D"])
	assert_float(hat.mult).is_equal(3.0 + 2.0)
	var hat_gc: RunComputation = _run(["black_hat"], _plain(), ["8S", "8H:glass_cannon", "8D"])
	assert_float(hat_gc.mult).is_equal((3.0 + 2.0) * 2.0)
	var cache: RunComputation = _run(["cache_line"], _plain(), ["8S", "8H"])
	assert_int(cache.points).is_equal(10 + 16 + 20)

func test_black_hat_counts_chameleon_as_a_spade() -> void:
	var comp: RunComputation = _run(["black_hat"], _plain(), ["8H", "8D:chameleon"])
	assert_float(comp.mult).is_equal(2.0 + 2.0)

func test_card_effects_trigger_only_for_scoring_cards() -> void:
	var kicker: RunComputation = _run([], _plain(), ["8S", "8H", "9H:bonus_points"])
	assert_int(kicker.points).is_equal(26)
	var scoring: RunComputation = _run([], _plain(), ["9S", "9H:bonus_points", "2D"])
	assert_int(scoring.points).is_equal(10 + 18 + 8)

# --- subroutines -----------------------------------------------------------------------------------------

func _sub(sub_id: StringName, params: Dictionary = {}) -> IceInstance:
	var i := IceInstance.new()
	i.uid = 100
	i.ice_id = &"test"
	var s: Dictionary = {"id": sub_id}
	s.merge(params)
	i.subs.append(s)
	return i

func test_shred_hits_the_last_scoring_card() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"SHRED", {"x": 5})]), ["9S", "9H", "KC"])
	assert_int(comp.points).is_equal(10 + 9 + 4)

func test_shred_floors_at_zero() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"SHRED", {"x": 50})]), ["3S", "3H"])
	assert_int(comp.points).is_equal(10 + 3)

func test_scramble_zeroes_the_highest_points_scoring_card_leftmost_on_tie() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"SCRAMBLE")]), ["JS", "JH"])
	assert_int(comp.points).is_equal(10 + 10)
	var comp2: RunComputation = _run([], _main_with([_sub(&"SCRAMBLE")]), ["9S", "9H", "AC"])
	assert_int(comp2.points).is_equal(10 + 9)

func test_suit_lock_zeroes_points_and_effects_of_that_suit() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"SUIT_LOCK", {"suit": CardInstance.HEARTS})]), ["9S", "9H:bonus_points"])
	assert_int(comp.points).is_equal(10 + 9)
	assert_float(comp.mult).is_equal(2.0)

func test_purge_disables_card_effects_but_keeps_points() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"PURGE")]), ["9S:surge", "9H:bonus_points"])
	assert_int(comp.points).is_equal(10 + 18)
	assert_float(comp.mult).is_equal(2.0)

func test_degrade_halves_base_points_rounding_down() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"DEGRADE")]), ["9S", "9H"])
	assert_int(comp.points).is_equal(5 + 18)
	var comp2: RunComputation = _run([], _main_with([_sub(&"DEGRADE")]), ["7S", "7H", "7D"])
	assert_int(comp2.points).is_equal(15 + 21)

func test_throttle_lowers_mult_with_minimum_one() -> void:
	var comp: RunComputation = _run(["overclock"], _main_with([_sub(&"THROTTLE")]), ["9S", "9H"])
	assert_float(comp.mult).is_equal(4.0)
	var hc: RunComputation = _run([], _main_with([_sub(&"THROTTLE")]), ["9S"])
	assert_float(hc.mult).is_equal(1.0)

func test_feedback_takes_ten_percent_per_instance_after_the_hand_score() -> void:
	var one: RunComputation = _run([], _main_with([_sub(&"FEEDBACK")]), ["9S", "9H"])
	assert_int(one.unguarded_score).is_equal(56)
	assert_int(one.hand_score).is_equal(50)
	var two: RunComputation = _run([], _main_with([_sub(&"FEEDBACK"), _sub(&"FEEDBACK")]), ["9S", "9H"])
	assert_int(two.hand_score).is_equal(45)

func test_scrape_floor_keeps_25_percent_of_the_unguarded_score() -> void:
	var ices: Array = [_sub(&"SHRED", {"x": 50}), _sub(&"SCRAMBLE"), _sub(&"DEGRADE"), _sub(&"THROTTLE"), _sub(&"FEEDBACK")]
	var comp: RunComputation = _run([], _main_with(ices), ["KS", "KH"])
	assert_int(comp.unguarded_score).is_equal(60)
	assert_bool(comp.floor_applied).is_true()
	assert_int(comp.hand_score).is_equal(comp.unguarded_score * 25 / 100)

func test_immediate_subroutines_are_collected() -> void:
	var ices: Array = [_sub(&"SIPHON", {"n": 3}), _sub(&"DRAIN"), _sub(&"LOCKOUT")]
	var comp: RunComputation = _run([], _main_with(ices), ["9S", "9H"])
	assert_int(comp.siphon).is_equal(3)
	assert_int(comp.drain).is_equal(1)
	assert_int(comp.lockout).is_equal(1)
	assert_int(comp.hand_score).is_equal(56)

func test_quarantine_marks_the_last_scoring_card() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"QUARANTINE")]), ["9S", "9H", "KC"])
	assert_int(comp.quarantine_uid).is_equal(2)

func test_sever_cancels_when_the_hand_score_is_below_the_threshold() -> void:
	var weak: RunComputation = _run([], _main_with([_sub(&"SEVER", {"pct": 30})]), ["9S", "9H"], 600)
	assert_int(weak.sever_threshold).is_equal(180)
	assert_bool(weak.severed).is_true()
	var strong: RunComputation = _run([], _main_with([_sub(&"SEVER", {"pct": 30})]), ["KS", "KH", "KD"], 600)
	assert_int(strong.hand_score).is_equal((30 + 30) * 3)
	assert_bool(strong.severed).is_false()

func test_sever_at_exactly_the_threshold_is_not_cut() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"SEVER", {"pct": 30})]), ["5S", "5H"], 133)
	assert_int(comp.sever_threshold).is_equal(40)
	assert_int(comp.hand_score).is_equal(40)
	assert_bool(comp.severed).is_false()

func test_no_scrape_prompt_when_severed() -> void:
	var j: JobState = TestFixtures.job()
	var comp: RunComputation = _run([], _main_with([_sub(&"SEVER", {"pct": 30})]), ["9S", "9H"], 600)
	var node := TargetNode.new()
	node.ice.append(_sub(&"SEVER", {"pct": 30}))
	assert_array(ScrapeRules.payable_ice(j, comp, node)).is_empty()

# --- shields, breakers, protocols --------------------------------------------------------------------------

func test_shielded_chip_ignores_card_modifying_subroutines() -> void:
	var shred: RunComputation = _run([], _main_with([_sub(&"SHRED", {"x": 5})]), ["8S", "8H:shielded"])
	assert_int(shred.points).is_equal(10 + 16)
	var quarantine: RunComputation = _run([], _main_with([_sub(&"QUARANTINE")]), ["8S", "8H:shielded"])
	assert_int(quarantine.quarantine_uid).is_equal(-1)
	var purge: RunComputation = _run([], _main_with([_sub(&"PURGE")]), ["8S:surge", "8H:shielded"])
	assert_float(purge.mult).is_equal(2.0)

func test_breaker_breaks_the_first_subroutine_only_with_a_pair() -> void:
	var ices: Array = [_sub(&"SHRED", {"x": 5}), _sub(&"THROTTLE")]
	var with_pair: RunComputation = _run([], _main_with(ices), ["10S:breaker", "10H"])
	assert_bool(with_pair.fired[0]["broken"]).is_true()
	assert_bool(with_pair.fired[1]["broken"]).is_false()
	assert_float(with_pair.mult).is_equal(1.0)
	assert_int(with_pair.points).is_equal(10 + 20)
	var no_pair: RunComputation = _run([], _main_with(ices), ["10S:breaker", "4H"])
	assert_bool(no_pair.fired[0]["broken"]).is_false()

func test_breaker_as_a_kicker_does_nothing() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"THROTTLE")]), ["9H", "9S", "10S:breaker"])
	assert_bool(comp.fired[0]["broken"]).is_false()

func test_ghost_protocol_ignores_the_first_three_subroutines_each_run() -> void:
	var ices: Array = [_sub(&"SHRED", {"x": 5}), _sub(&"THROTTLE"), _sub(&"THROTTLE"), _sub(&"THROTTLE")]
	var comp: RunComputation = _run(["ghost_protocol"], _main_with(ices), ["9S", "9H"])
	assert_bool(comp.fired[0]["broken"]).is_true()
	assert_bool(comp.fired[1]["broken"]).is_true()
	assert_bool(comp.fired[2]["broken"]).is_true()
	assert_bool(comp.fired[3]["broken"]).is_false()
	assert_float(comp.mult).is_equal(1.0)

func test_breaker_can_break_sever() -> void:
	var comp: RunComputation = _run([], _main_with([_sub(&"SEVER", {"pct": 30})]), ["10S:breaker", "10H"], 2000)
	assert_bool(comp.severed).is_false()

# --- AEGIS-9 Adaptive -------------------------------------------------------------------------------------------

func test_aegis_reduces_base_mult_of_a_used_combination_by_one() -> void:
	var j: JobState = TestFixtures.job()
	var l: LevelState = TestFixtures.level(2000, &"aegis_adaptive")
	var first: RunComputation = RunResolver.compute(j, l, _plain(), TestFixtures.cards(["9S", "9H"]))
	assert_float(first.mult).is_equal(2.0)
	l.used_combos[Combos.PAIR] = true
	var second: RunComputation = RunResolver.compute(j, l, _plain(), TestFixtures.cards(["9S", "9H"]))
	assert_float(second.mult).is_equal(1.0)
	var hc: RunComputation = RunResolver.compute(j, l, _plain(), TestFixtures.cards(["9S"]))
	l.used_combos[Combos.HIGH_CARD] = true
	var hc2: RunComputation = RunResolver.compute(j, l, _plain(), TestFixtures.cards(["9S"]))
	assert_float(hc2.mult).is_equal(hc.mult)

# --- card effects that feed Scrape and rewards ---------------------------------------------------------------------

func test_lockpick_reduces_total_scrape_once_and_only_when_scoring() -> void:
	var j: JobState = TestFixtures.job()
	var l: LevelState = TestFixtures.level(600)
	var a: IceInstance = TestFixtures.ice(&"tripwire", 100, 600)
	var b: IceInstance = TestFixtures.ice(&"sentry", 101, 600)
	var main: TargetNode = _main_with([a, b])
	var comp: RunComputation = RunResolver.compute(j, l, main, TestFixtures.cards(["7S:lockpick", "7H", "KD", "QD"]))
	assert_int(comp.lockpick_discount).is_equal(10)
	assert_int(ScrapeRules.total_cost(j, comp, [a, b])).is_equal(100 - 10)
	assert_int(ScrapeRules.total_cost(j, comp, [])).is_equal(0)
	var kicker: RunComputation = RunResolver.compute(j, l, main, TestFixtures.cards(["7S:lockpick", "KH", "KD"]))
	assert_int(kicker.lockpick_discount).is_equal(0)
	var two: RunComputation = RunResolver.compute(j, l, main, TestFixtures.cards(["7S:lockpick", "7H:lockpick"]))
	assert_int(two.lockpick_discount).is_equal(10)

func test_crowbar_cuts_scrape_costs_by_40_percent_rounded_down_to_5() -> void:
	var j: JobState = TestFixtures.job(["crowbar"])
	var expected: Dictionary = {25: 15, 40: 20, 85: 50, 120: 70}
	for cost in expected:
		var ice := IceInstance.new()
		ice.scrape_cost = cost
		assert_int(ScrapeRules.ice_cost(j, ice)).is_equal(expected[cost])

func test_backdoor_cuts_defense_by_40_percent_rounded_to_5_halves_up() -> void:
	var j: JobState = TestFixtures.job(["backdoor"])
	var expected: Dictionary = {60: 35, 105: 65, 165: 100, 180: 110, 285: 170, 525: 315}
	for def in expected:
		var node := TargetNode.new()
		node.defense = def
		assert_int(ScrapeRules.defense_of(j, node)).is_equal(expected[def])

func test_spillway_multiplies_overflow() -> void:
	var j: JobState = TestFixtures.job(["spillway"])
	assert_int(ScrapeRules.overflow_of(j, 30)).is_equal(78)
	assert_int(ScrapeRules.overflow_of(j, 33)).is_equal(85)

func test_payment_requires_the_hand_score_to_cover_the_cost() -> void:
	var j: JobState = TestFixtures.job()
	var l: LevelState = TestFixtures.level(600)
	var a: IceInstance = TestFixtures.ice(&"barrier", 100, 600)
	var main: TargetNode = _main_with([a])
	var comp: RunComputation = RunResolver.compute(j, l, main, TestFixtures.cards(["3S"]))
	assert_array(ScrapeRules.payable_ice(j, comp, main)).is_empty()
	assert_bool(ScrapeRules.settle(j, comp, main, [a]).valid).is_false()

func test_payable_subsets_never_exceed_the_hand_score() -> void:
	var j: JobState = TestFixtures.job()
	var l: LevelState = TestFixtures.level(600)
	var main: TargetNode = _main_with([TestFixtures.ice(&"tripwire", 100, 600), TestFixtures.ice(&"sentry", 101, 600)])
	var comp: RunComputation = RunResolver.compute(j, l, main, TestFixtures.cards(["KS", "KH", "KD"]))
	for subset in ScrapeRules.all_subsets(ScrapeRules.payable_ice(j, comp, main)):
		var st: Settlement = ScrapeRules.settle(j, comp, main, subset)
		if st.valid:
			assert_int(st.cost).is_less_equal(comp.hand_score)
