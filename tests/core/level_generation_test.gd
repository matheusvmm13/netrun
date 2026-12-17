extends GdUnitTestSuite
## Seeded level generation: structure per level, ICE placement rules and determinism (GDD 10.2).

const SEEDS: int = 150

func _gen(seed_value: int, index: int) -> LevelState:
	return LevelGenerator.generate(TestFixtures.job([], seed_value), index)

func _ice_total(level: LevelState) -> int:
	var n: int = 0
	for db in level.databases:
		n += db.ice.size()
	return n

func _signature(level: LevelState) -> Array:
	var sig: Array = []
	for t in [level.main] + level.databases:
		sig.append([t.uid, t.tier, t.node_name, t.ice.map(func(i: IceInstance) -> String:
			return "%s/%s/%s" % [i.ice_id, i.uid, i.salvage_card.label() if i.salvage_card != null else "-"])])
	return sig

func test_generation_is_deterministic_per_seed() -> void:
	for s in 20:
		for li in 4:
			assert_array(_signature(_gen(s + 1, li + 1))).is_equal(_signature(_gen(s + 1, li + 1)))

func test_different_seeds_give_different_levels() -> void:
	var seen: Dictionary = {}
	for s in 40:
		seen[str(_signature(_gen(s + 1, 3)))] = true
	assert_int(seen.size()).is_greater(20)

func test_level_one_is_gentle() -> void:
	for s in SEEDS:
		var lv: LevelState = _gen(s + 1, 1)
		assert_int(lv.target_score).is_equal(300)
		assert_int(lv.databases.size()).is_equal(2)
		assert_int(lv.main.ice.size()).is_equal(0)
		assert_int(_ice_total(lv)).is_between(0, 1)
		var known: int = 0
		for db in lv.databases:
			assert_int(db.tier).is_equal(1)
			assert_int(db.defense).is_equal(60)
			if db.discovered:
				known += 1
		assert_int(known).is_equal(1)
		assert_int(lv.live_databases().size()).is_equal(1)

func test_level_two_has_two_databases_of_tiers_one_and_two() -> void:
	for s in SEEDS:
		var lv: LevelState = _gen(s + 1, 2)
		assert_array(lv.databases.map(func(d: TargetNode) -> int: return d.tier)).is_equal([1, 2])
		assert_int(lv.main.ice.size()).is_equal(1)
		assert_int(lv.main.ice[0].tier).is_equal(1)
		assert_int(_ice_total(lv)).is_between(1, 2)
		assert_int(lv.discards_left).is_equal(2)

func test_level_three_has_one_tier_two_ice_on_the_main_server() -> void:
	for s in SEEDS:
		var lv: LevelState = _gen(s + 1, 3)
		assert_int(lv.databases.size()).is_between(2, 3)
		assert_int(lv.main.ice.size()).is_equal(1)
		assert_int(lv.main.ice[0].tier).is_equal(2)
		assert_int(_ice_total(lv)).is_between(2, 3)

func test_boss_level_has_black_ice_plus_a_tier_two_ice_on_the_main_server() -> void:
	for s in SEEDS:
		var lv: LevelState = _gen(s + 1, 4)
		assert_bool(lv.boss).is_true()
		assert_int(lv.main.ice.size()).is_equal(2)
		assert_str(lv.main.ice[1].ice_id).is_equal("black_ice")
		assert_int(lv.main.ice[0].tier).is_equal(2)
		assert_bool(lv.databases.all(func(d: TargetNode) -> bool: return d.tier >= 2)).is_true()

func test_a_free_tier_one_database_exists_on_the_early_levels() -> void:
	for li in [1, 2]:
		for s in SEEDS:
			var lv: LevelState = _gen(s + 1, li)
			var free: int = lv.databases.filter(func(d: TargetNode) -> bool: return d.tier == 1 and d.ice.is_empty()).size()
			assert_int(free).is_greater(0)


func test_probe_starts_with_one_discovered_database() -> void:
	for li in 4:
		for s in SEEDS:
			var lv: LevelState = _gen(s + 1, li + 1)
			var known: int = lv.databases.filter(func(d: TargetNode) -> bool: return d.discovered).size()
			assert_int(known).is_equal(1)
			assert_int(lv.live_databases().size()).is_equal(1)
			if li + 1 <= 2:
				var free_known: int = lv.databases.filter(func(d: TargetNode) -> bool:
					return d.discovered and d.tier == 1 and d.ice.is_empty()).size()
				assert_int(free_known).is_equal(1)

func test_universal_ice_placement_rules() -> void:
	for li in 4:
		for s in SEEDS:
			var lv: LevelState = _gen(s + 1, li + 1)
			var uids: Dictionary = {}
			for t: TargetNode in [lv.main] + lv.databases:
				assert_int(t.ice.size()).is_less_equal(LevelTable.MAX_ICE_PER_TARGET)
				var ids: Dictionary = {}
				for i: IceInstance in t.ice:
					assert_bool(ids.has(i.ice_id)).is_false()
					ids[i.ice_id] = true
					assert_bool(uids.has(i.uid)).is_false()
					uids[i.uid] = true
					assert_int(i.scrape_cost).is_equal(IceCatalogue.scrape_cost(i.ice_id, lv.target_score))
					if t.is_main and i.ice_id != &"black_ice":
						assert_bool(bool(IceCatalogue.DEFS[i.ice_id]["guards_main"])).is_true()
					if i.ice_id == &"kill_switch":
						assert_bool(not t.is_main and t.tier >= 2).is_true()
					if i.ice_id == &"black_ice":
						assert_bool(t.is_main).is_true()

func test_main_server_ice_costs_stay_within_the_cap() -> void:
	for li in 4:
		for s in SEEDS:
			var lv: LevelState = _gen(s + 1, li + 1)
			var total: int = 0
			for i: IceInstance in lv.main.ice:
				total += i.scrape_cost
			assert_int(total * 100).is_less_equal(lv.target_score * LevelTable.MAIN_ICE_COST_CAP_PCT)

func test_every_target_survives_the_reference_hands() -> void:
	for li in 4:
		for s in 60:
			var job: JobState = TestFixtures.job([], s + 1)
			var lv: LevelState = LevelGenerator.generate(job, li + 1)
			for t: TargetNode in [lv.main] + lv.databases:
				if t.ice.is_empty():
					continue
				assert_float(LevelGenerator.loss_pct_on_reference_hands(job, lv, t)).is_less_equal(50.0)

func test_suit_lock_suits_are_seeded_and_valid() -> void:
	var suits: Dictionary = {}
	for s in SEEDS:
		for li in [2, 3, 4]:
			for t: TargetNode in [_gen(s + 1, li).main] + _gen(s + 1, li).databases:
				for i: IceInstance in t.ice:
					for sub: Dictionary in i.subs:
						if sub["id"] == &"SUIT_LOCK":
							assert_int(int(sub["suit"])).is_between(0, 3)
							suits[sub["suit"]] = true
	assert_int(suits.size()).is_equal(4)

func test_every_ice_in_the_roster_can_appear() -> void:
	var seen: Dictionary = {}
	for li in 4:
		for s in 300:
			var lv: LevelState = _gen(s + 1, li + 1)
			for t: TargetNode in [lv.main] + lv.databases:
				for i: IceInstance in t.ice:
					seen[i.ice_id] = true
	for id in IceCatalogue.ids():
		assert_bool(seen.has(id)).is_true()

func test_database_names_are_unique_within_a_level() -> void:
	for s in 40:
		var lv: LevelState = _gen(s + 1, 3)
		var names: Dictionary = {}
		for db in lv.databases:
			assert_bool(names.has(db.node_name)).is_false()
			names[db.node_name] = true
