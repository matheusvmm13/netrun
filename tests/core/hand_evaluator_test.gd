extends GdUnitTestSuite

func _eval(specs: Array) -> ComboResult:
	return HandEvaluator.evaluate(TestFixtures.cards(specs))

func test_all_twelve_combinations() -> void:
	var cases: Array = [
		[["KS"], Combos.HIGH_CARD],
		[["8S", "8H"], Combos.PAIR],
		[["9S", "9H", "5D", "5C"], Combos.TWO_PAIR],
		[["7S", "7H", "7D"], Combos.THREE_OF_A_KIND],
		[["5S", "6H", "7D", "8C", "9S"], Combos.STRAIGHT],
		[["2H", "4H", "6H", "8H", "TH"], Combos.FLUSH],
		[["7S", "7H", "7D", "4C", "4S"], Combos.FULL_HOUSE],
		[["7S", "7H", "7D", "7C"], Combos.FOUR_OF_A_KIND],
		[["5H", "6H", "7H", "8H", "9H"], Combos.STRAIGHT_FLUSH],
		[["7S", "7H", "7D", "7C", "7S"], Combos.FIVE_OF_A_KIND],
		[["7S", "7S", "7S", "4S", "4S"], Combos.FLUSH_HOUSE],
		[["7S", "7S", "7S", "7S", "7S"], Combos.FLUSH_FIVE],
	]
	for c in cases:
		assert_int(_eval(c[0]).combo).is_equal(c[1])

func test_base_table_matches_gdd() -> void:
	var expected: Array = [[5, 1], [10, 2], [20, 2], [30, 3], [30, 4], [35, 4], [40, 4], [60, 7], [100, 8], [120, 12], [140, 14], [160, 16]]
	for i in 12:
		assert_int(Combos.base_points(i)).is_equal(expected[i][0])
		assert_int(Combos.base_mult(i)).is_equal(expected[i][1])

func test_scoring_cards_exclude_kickers() -> void:
	var r: ComboResult = _eval(["9S", "9H", "4D", "KC", "2C"])
	assert_int(r.combo).is_equal(Combos.PAIR)
	assert_array(r.scoring).is_equal([0, 1])
	var two: ComboResult = _eval(["3S", "9S", "3H", "9H", "KC"])
	assert_array(two.scoring).is_equal([0, 1, 2, 3])
	var trips: ComboResult = _eval(["KC", "5S", "5H", "2D", "5D"])
	assert_int(trips.combo).is_equal(Combos.THREE_OF_A_KIND)
	assert_array(trips.scoring).is_equal([1, 2, 4])
	var four: ComboResult = _eval(["6S", "KC", "6H", "6D", "6C"])
	assert_array(four.scoring).is_equal([0, 2, 3, 4])

func test_high_card_scores_the_highest_points_card_leftmost_on_tie() -> void:
	assert_array(_eval(["3S", "KH", "9D"]).scoring).is_equal([1])
	assert_array(_eval(["QS", "KH", "JD"]).scoring).is_equal([0])
	assert_array(_eval(["9S", "AH"]).scoring).is_equal([1])

func test_straights_are_ace_high_or_low_without_wraparound() -> void:
	assert_int(_eval(["AS", "2H", "3D", "4C", "5S"]).combo).is_equal(Combos.STRAIGHT)
	assert_int(_eval(["TS", "JH", "QD", "KC", "AS"]).combo).is_equal(Combos.STRAIGHT)
	assert_int(_eval(["QS", "KH", "AD", "2C", "3S"]).combo).is_equal(Combos.HIGH_CARD)

func test_straight_and_flush_need_five_cards() -> void:
	assert_int(_eval(["5S", "6H", "7D", "8C"]).combo).is_equal(Combos.HIGH_CARD)
	assert_int(_eval(["2H", "4H", "6H", "8H"]).combo).is_equal(Combos.HIGH_CARD)

func test_flush_with_a_pair_is_a_flush_scoring_all_five() -> void:
	var r: ComboResult = _eval(["2H", "2H", "6H", "8H", "TH"])
	assert_int(r.combo).is_equal(Combos.FLUSH)
	assert_int(r.scoring.size()).is_equal(5)

func test_chameleon_counts_as_every_suit_for_flush_types() -> void:
	assert_int(_eval(["2H", "4H", "6H", "8H", "3D:chameleon"]).combo).is_equal(Combos.FLUSH)
	assert_int(_eval(["2H", "4H", "6H", "8H", "3D"]).combo).is_equal(Combos.HIGH_CARD)
	assert_int(_eval(["5H", "6H", "7H", "8H", "9D:chameleon"]).combo).is_equal(Combos.STRAIGHT_FLUSH)
	assert_int(_eval(["7H", "7H", "7H", "4H", "4D:chameleon"]).combo).is_equal(Combos.FLUSH_HOUSE)

func test_contains_pair_set_matches_gdd() -> void:
	var with_pair: Array = [Combos.PAIR, Combos.TWO_PAIR, Combos.THREE_OF_A_KIND, Combos.FULL_HOUSE, Combos.FOUR_OF_A_KIND,
		Combos.FIVE_OF_A_KIND, Combos.FLUSH_HOUSE, Combos.FLUSH_FIVE]
	for c in 12:
		assert_bool(Combos.contains_pair(c)).is_equal(with_pair.has(c))

func test_special_cards_form_combinations_like_regular_cards() -> void:
	assert_int(_eval(["9H:bonus_points", "9D"]).combo).is_equal(Combos.PAIR)
