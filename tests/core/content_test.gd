extends GdUnitTestSuite

func test_catalogue_counts() -> void:
	assert_int(CardCatalogue.regular_ids().size()).is_equal(52)
	assert_int(CardCatalogue.special_ids().size()).is_equal(10)
	assert_int(DaemonCatalogue.DEFS.size()).is_equal(10)
	assert_int(IceCatalogue.DEFS.size()).is_equal(9)
	assert_int(IceCatalogue.SUBROUTINES.size()).is_equal(13)
	assert_int(LevelTable.LEVELS.size()).is_equal(4)

func test_card_values_follow_the_gdd_table() -> void:
	var expected: Dictionary = {&"bonus_packet": 17, &"recycler": 16, &"lockpick": 17, &"payload": 16, &"shielded_chip": 20,
		&"breaker": 22, &"wide_net": 21, &"surge_chip": 23, &"chameleon": 27, &"glass_cannon": 26}
	for id in expected:
		assert_int(CardCatalogue.card_value(id)).is_equal(expected[id])

func test_every_card_has_rank_and_suit() -> void:
	for id in CardCatalogue.special_ids():
		var e: Dictionary = CardCatalogue.entry(id)
		assert_int(int(e["rank"])).is_between(2, 14)
		assert_int(int(e["suit"])).is_between(0, 3)

func test_starter_decks_match_the_gdd() -> void:
	assert_int(StarterDecks.DECKS[&"standard_issue"]["cards"].size()).is_equal(18)
	assert_int(StarterDecks.DECKS[&"monochrome"]["cards"].size()).is_equal(16)
	assert_int(StarterDecks.DECKS[&"courier"]["cards"].size()).is_equal(15)
	assert_int(StarterDecks.DECKS[&"courier"]["creds"]).is_equal(10)
	var mono_suits: Dictionary = {}
	for id in StarterDecks.DECKS[&"monochrome"]["cards"]:
		mono_suits[CardCatalogue.entry(StringName(id))["suit"]] = true
	assert_int(mono_suits.size()).is_equal(2)

func test_standard_issue_is_eighteen_ordinary_protocol_cards() -> void:
	var cards: Array = StarterDecks.DECKS[&"standard_issue"]["cards"]
	assert_int(cards.size()).is_equal(18)
	var ranks := {}
	var protocols := [0, 0, 0, 0]
	for id in cards:
		var entry: Dictionary = CardCatalogue.entry(StringName(id))
		assert_str(str(entry["effect"])).is_equal("")
		ranks[int(entry["rank"])] = int(ranks.get(int(entry["rank"]), 0)) + 1
		protocols[int(entry["suit"])] += 1
	assert_int(int(ranks[2])).is_equal(1)
	assert_int(int(ranks[3])).is_equal(2)
	assert_int(int(ranks[4])).is_equal(1)
	assert_int(int(ranks[5])).is_equal(3)
	assert_int(int(ranks[6])).is_equal(1)
	assert_int(int(ranks[7])).is_equal(2)
	assert_int(int(ranks[8])).is_equal(2)
	assert_int(int(ranks[9])).is_equal(1)
	assert_int(int(ranks[10])).is_equal(3)
	assert_int(int(ranks[11])).is_equal(2)
	for count in protocols:
		assert_int(count).is_greater_equal(4)


func test_courier_keeps_its_own_list_and_two_specials() -> void:
	var courier: Array = StarterDecks.DECKS[&"courier"]["cards"]
	assert_int(courier.size()).is_equal(15)
	assert_bool(courier.has("bonus_packet") and courier.has("surge_chip")).is_true()

func test_validator_rejects_a_rare_effect_on_a_face_card() -> void:
	var original: Array = CardCatalogue.SPECIALS.duplicate(true)
	CardCatalogue.SPECIALS.append({"id": &"bad_rare", "name": "Bad", "rank": 13, "suit": 0, "effect": &"surge", "unlock": 0})
	CardCatalogue._entries.clear()
	CardCatalogue._special_ids.clear()
	CardCatalogue._regular_ids.clear()
	var r: Dictionary = ContentValidator.validate()
	CardCatalogue.SPECIALS.assign(original)
	CardCatalogue._entries.clear()
	CardCatalogue._special_ids.clear()
	CardCatalogue._regular_ids.clear()
	assert_bool(r["errors"].any(func(e: String) -> bool: return e.contains("bad_rare") and e.contains("rank rule"))).is_true()
	assert_array(ContentValidator.validate()["errors"]).is_empty()

func test_validator_warns_when_card_value_leaves_its_band() -> void:
	var original: int = CardCatalogue.EFFECT_VALUES[&"surge"]
	CardCatalogue.EFFECT_VALUES[&"surge"] = 40
	var r: Dictionary = ContentValidator.validate()
	CardCatalogue.EFFECT_VALUES[&"surge"] = original
	assert_bool(r["warnings"].any(func(w: String) -> bool: return w.contains("surge_chip") and w.contains("band"))).is_true()

func test_validator_rejects_sever_on_the_main_server() -> void:
	IceCatalogue.DEFS[&"kill_switch"]["guards_main"] = true
	var r: Dictionary = ContentValidator.validate()
	IceCatalogue.DEFS[&"kill_switch"]["guards_main"] = false
	assert_bool(r["errors"].any(func(e: String) -> bool: return e.contains("SEVER"))).is_true()

func test_scrape_costs_match_the_gdd_roster_table() -> void:
	var expected: Dictionary = {
		&"tripwire": [25, 40, 75, 85], &"sentry": [25, 40, 75, 85], &"tarpit": [30, 50, 95, 105],
		&"barrier": [25, 45, 85, 95], &"scrambler": [25, 45, 85, 95], &"leech": [25, 40, 75, 85],
		&"wraith": [65, 115, 210, 230], &"kill_switch": [65, 115, 210, 230], &"black_ice": [40, 75, 135, 145],
	}
	for id in expected:
		for li in 4:
			assert_int(IceCatalogue.scrape_cost(id, LevelTable.target_of(li + 1))).is_equal(expected[id][li])

func test_database_defense_table_matches_the_gdd() -> void:
	var expected: Array = [[60, 105, 165], [105, 180, 285], [190, 335, 525], [210, 370, 580]]
	for li in 4:
		for tier in 3:
			assert_int(LevelTable.defense_of(tier + 1, LevelTable.target_of(li + 1))).is_equal(expected[li][tier])

func test_kill_switch_thresholds_match_the_gdd() -> void:
	var expected: Array = [90, 155, 285, 315]
	for li in 4:
		var comp: RunComputation = _kill_switch_run(LevelTable.target_of(li + 1))
		assert_int(comp.sever_threshold).is_equal(expected[li])

func _kill_switch_run(target: int) -> RunComputation:
	var ice: IceInstance = TestFixtures.ice(&"kill_switch", 1, target)
	var node := TargetNode.new()
	node.ice.append(ice)
	return RunResolver.compute(TestFixtures.job(), TestFixtures.level(target), node, TestFixtures.cards(["9S", "9H"]))

func test_gdd_level_targets_and_growth() -> void:
	var targets: Array = [300, 520, 950, 1050]
	for li in 4:
		assert_int(LevelTable.target_of(li + 1)).is_equal(targets[li])

func test_starter_deck_difficulty_scales_the_level_targets() -> void:
	assert_int(StarterDecks.DECKS[&"standard_issue"]["target_pct"]).is_equal(100)
	assert_int(LevelTable.target_of(1, 175)).is_equal(525)
	assert_int(LevelTable.target_of(2, 155)).is_equal(805)
	assert_int(int(LevelTable.level_for(4, 100)["target"])).is_equal(1050)
	assert_int(int(LevelTable.level_for(3, 175)["target"])).is_equal(1665)
	assert_int(int(LevelTable.LEVELS[2]["target"])).is_equal(950)

func test_data_pack_uses_the_tier_ii_database_weights() -> void:
	assert_int(Economy.PACK_TIER).is_equal(2)
	assert_array(LevelTable.DB_TIERS[Economy.PACK_TIER]["rarity_weights"]).is_equal([55, 34, 11])
	assert_int(int(LevelTable.DB_TIERS[Economy.PACK_TIER]["special_pct"])).is_equal(50)

func test_catalogue_prices_follow_the_shop_rule() -> void:
	assert_int(Economy.card_price(&"9H")).is_equal(2)
	assert_int(Economy.card_price(&"bonus_packet")).is_equal(4)
	assert_int(Economy.card_price(&"breaker")).is_equal(6)
	assert_int(Economy.card_price(&"glass_cannon")).is_equal(9)

func test_unlock_sets() -> void:
	assert_int(Unlocks.start_cards().size()).is_equal(6)
	assert_int(Unlocks.cards().size()).is_equal(10)
	assert_int(Unlocks.start_daemons().size()).is_equal(6)
	assert_int(Unlocks.daemons().size()).is_equal(10)
	var total: int = 0
	for id in CardCatalogue.special_ids():
		total += int(CardCatalogue.entry(id)["unlock"])
	for id in DaemonCatalogue.ids():
		total += int(DaemonCatalogue.DEFS[id]["unlock"])
	for deck in StarterDecks.DECKS:
		total += int(StarterDecks.DECKS[deck]["unlock"])
	assert_int(total).is_equal(460)
