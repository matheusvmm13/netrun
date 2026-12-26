extends GdUnitTestSuite
## Phase 5a: the special card check and Purge in the Market (demo route version 9).


func _engine(version := NetworkRoutes.VERSION, seed_value := 1) -> JobEngine:
	var eng := JobEngine.create({"seed": seed_value, "protocols": true, "rig": true, "routes": true,
		"route_version": version, "unlock_all": false, "starter_deck": &"standard_issue"})
	eng.start()
	if eng.job.phase == JobState.Phase.AWAITING_DATA:
		eng.apply(Commands.pick_data(-1))
	eng.job.level.main.ice.clear()
	return eng


func _guard(job: JobState, subs: Array) -> void:
	var ice := IceInstance.new()
	ice.uid = 500
	ice.ice_id = &"wraith"
	ice.subs.assign(subs)
	job.level.main.ice.append(ice)


func _play(job: JobState, specs: Array) -> RunComputation:
	return RunResolver.compute(job, job.level, job.level.main, TestFixtures.cards(specs))


const PURGE := {"id": &"PURGE"}
const SHRED := {"id": &"SHRED", "x": 5}


func test_chameleon_is_wild_for_scripts_while_its_effect_works() -> void:
	var job := _engine().job
	assert_int(_play(job, ["2S", "6S", "9S", "3D:chameleon"]).combo).is_equal(Protocols.STREAM)
	assert_int(_play(job, ["2S", "6S", "9S", "JS", "3D:chameleon"]).combo).is_equal(Combos.FLUSH)


func test_a_suppressed_chameleon_no_longer_completes_the_script() -> void:
	var job := _engine().job
	_guard(job, [PURGE])
	var comp := _play(job, ["2S", "6S", "9S", "JS", "3D:chameleon"])
	assert_int(comp.combo).is_equal(Combos.HIGH_CARD)
	assert_array(comp.scoring).has_size(1)
	assert_int(comp.base_mult).is_equal(Combos.base_mult(Combos.HIGH_CARD))
	# A lock on its printed protocol suppresses it as well.
	job.level.main.ice.clear()
	_guard(job, [{"id": &"SUIT_LOCK", "suit": CardInstance.DIAMONDS}])
	assert_int(_play(job, ["2S", "6S", "9S", "JS", "3D:chameleon"]).combo).is_equal(Combos.HIGH_CARD)


func test_a_suppressed_chameleon_keeps_the_part_of_the_script_that_needs_no_wild() -> void:
	var job := _engine().job
	_guard(job, [PURGE])
	assert_int(_play(job, ["4S", "5S", "6S", "7S", "3D:chameleon"]).combo).is_equal(Combos.STRAIGHT)
	# Scripts that never needed the wild protocol are untouched.
	var pair := _play(job, ["3S", "3D:chameleon"])
	assert_int(pair.combo).is_equal(Combos.PAIR)
	assert_array(pair.scoring).has_size(2)


func test_losing_the_stream_also_loses_its_interrupt() -> void:
	var job := _engine().job
	# The Stream's one Interrupt stops the first effect, so Purge gets through and breaks the Stream.
	_guard(job, [SHRED, PURGE])
	var lost := _play(job, ["2S", "6S", "9S", "3D:chameleon"])
	assert_int(lost.combo).is_equal(Combos.HIGH_CARD)
	assert_int(lost.breaks_available).is_equal(0)
	assert_int(lost.breaks_suppressed).is_equal(1)
	assert_bool(lost.fired.any(func(row: Dictionary) -> bool: return row.broken)).is_false()
	# When the Interrupt stops Purge itself, the Stream holds.
	job.level.main.ice.clear()
	_guard(job, [PURGE])
	var held := _play(job, ["2S", "6S", "9S", "3D:chameleon"])
	assert_int(held.combo).is_equal(Protocols.STREAM)
	assert_bool(held.fired.all(func(row: Dictionary) -> bool: return row.broken)).is_true()


func test_the_score_without_ice_still_counts_the_wild_script() -> void:
	var job := _engine().job
	var specs := ["2S", "6S", "9S", "JS", "3D:chameleon"]
	var open := _play(job, specs)
	_guard(job, [PURGE])
	assert_int(_play(job, specs).unguarded_score).is_equal(open.hand_score)


func test_older_route_versions_keep_the_wild_script() -> void:
	var job := _engine(8).job
	_guard(job, [PURGE])
	assert_int(_play(job, ["2S", "6S", "9S", "JS", "3D:chameleon"]).combo).is_equal(Combos.FLUSH)


func test_chameleon_stays_logic_for_innate_bonuses() -> void:
	var job := _engine().job
	var comp := _play(job, ["2S", "6S", "9S", "JS", "3D:chameleon"])
	assert_int(comp.force_points).is_equal(ProtocolPower.FORCE_POINTS[4])
	assert_bool(_play(job, ["3H", "3D:chameleon"]).ghost_interrupt).is_false()


func test_wide_net_adds_a_reward_option_on_every_database() -> void:
	for category in [TargetNode.VISIBLE, TargetNode.ENCRYPTED, TargetNode.HIDDEN]:
		var plain := _database_options(category, 0)
		var wide := _database_options(category, 1)
		assert_int(wide.size()).is_equal(plain.size() + 1)
		assert_bool(wide.back().has("card")).is_true()


func test_older_route_versions_keep_wide_net_on_visible_databases_only() -> void:
	assert_int(_database_options(TargetNode.HIDDEN, 1, 8).size()).is_equal(2)
	assert_int(_database_options(TargetNode.ENCRYPTED, 1, 8).size()).is_equal(1)


func _database_options(category: StringName, extra: int, version := NetworkRoutes.VERSION) -> Array:
	var job := _engine(version).job
	var node := job.level.databases[0]
	node.category = category
	return Rewards.database(job, node, extra).options


func test_the_demo_offers_all_ten_special_cards() -> void:
	assert_array(_engine().job.unlocked_cards.keys()).contains_exactly_in_any_order(CardCatalogue.special_ids())
	assert_int(_engine(8).job.unlocked_cards.size()).is_equal(6)


func test_market_purge_removes_only_the_chosen_card_and_stops_at_the_minimum() -> void:
	var eng := _engine()
	var job := eng.job
	job.phase = JobState.Phase.SHOP
	job.creds = 99
	var before := job.deck.duplicate()
	var card := job.deck[4]
	eng.apply(Commands.purge(card.uid))
	before.erase(card)
	assert_array(job.deck).is_equal(before)
	assert_int(job.creds).is_equal(95)
	while ShopGenerator.purge_block(job).is_empty():
		job.creds = 99
		eng.apply(Commands.purge(job.deck[0].uid))
	assert_int(job.deck.size()).is_equal(Economy.MIN_DECK_SIZE)
	assert_str(ShopGenerator.purge_block(job)).is_equal("12 cards is the minimum")
