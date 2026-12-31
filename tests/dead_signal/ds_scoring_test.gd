extends DsTestBase


func _score(spec: String, ctx: Dictionary = {}) -> int:
	return DsScoring.score(cards(spec), ctx).total


func test_hand_table() -> void:
	assert_int(_score("AS 7H")).is_equal((5 + 11) * 1)
	assert_int(_score("KS KH 4D")).is_equal((10 + 20) * 2)
	assert_int(_score("KS KH 4D 4C")).is_equal((20 + 28) * 2)
	assert_int(_score("7S 7H 7D")).is_equal((30 + 21) * 3)
	assert_int(_score("2S 3H 4D 5C 6S")).is_equal((30 + 20) * 4)
	assert_int(_score("2S 4S 6S 8S TS")).is_equal((35 + 30) * 4)
	assert_int(_score("7S 7H 7D 2C 2S")).is_equal((40 + 25) * 4)
	assert_int(_score("9S 9H 9D 9C 2S")).is_equal((60 + 36) * 7)
	assert_int(_score("5H 6H 7H 8H 9H")).is_equal((100 + 35) * 8)


func test_weak_suit_doubles_only_scoring_cards() -> void:
	assert_int(_score("KS KH 4S", {"vuln": CardInstance.SPADES})).is_equal((10 + 20 + 10) * 2)


func test_boosted_card() -> void:
	var hand := cards("KS KH")
	hand[0].effect_id = &"boost"
	assert_int(DsScoring.score(hand, {}).total).is_equal((10 + 20 + DsBalance.UPGRADE_POWER) * 2)


func test_twin_only_pairs() -> void:
	var ctx := {"daemons": [&"twin"]}
	assert_int(_score("KS KH", ctx)).is_equal(120)
	assert_int(_score("KS KH 4D 4C", ctx)).is_equal(96)


func test_snake_makes_four_card_straights() -> void:
	assert_str(DsScoring.score(cards("4S 5H 6D 7C"), {}).name).is_equal("High Card")
	var r := DsScoring.score(cards("4S 5H 6D 7C KS"), {"daemons": [&"snake"]})
	assert_str(r.name).is_equal("Straight")
	assert_array(r.scoring).contains_exactly([0, 1, 2, 3])
	assert_str(DsScoring.score(cards("AS 2H 3D 4C"), {"daemons": [&"snake"]}).name).is_equal("Straight")
	assert_str(DsScoring.score(cards("JS QH KD AC"), {"daemons": [&"snake"]}).name).is_equal("Straight")


func test_cascade_bloodsport_backlash_and_order() -> void:
	assert_int(_score("KS KH", {"daemons": [&"cascade"]})).is_equal((10 + 30) * 2)
	assert_int(_score("KS KH", {"daemons": [&"bloodsport"], "missing": 4})).is_equal((10 + 20 + 12) * 2)
	assert_int(_score("KS KH", {"daemons": [&"backlash"], "backlash": 0.5})).is_equal(int(30 * 2.5))
	# additive amp first, then every multiplier
	var all := {"daemons": [&"backlash", &"twin", &"zeroday"], "backlash": 0.5, "zero_day": true}
	assert_int(_score("KS KH", all)).is_equal(int(30 * 2.5 * 2 * 3))


func test_judge_halves_a_repeated_hand() -> void:
	assert_int(_score("KS KH", {"used_combos": [Combos.PAIR]})).is_equal(30)
	assert_int(_score("KS KH", {"used_combos": [Combos.FLUSH]})).is_equal(60)


func test_preview_equals_the_committed_hand_and_does_not_mutate() -> void:
	for s in range(1, 25):
		var run := DsRun.new(s)
		run.daemons.assign(DsDaemons.ids().slice(0, 6))
		run.debug_encounter()
		var uids := [run.enc.hand[0].uid, run.enc.hand[1].uid, run.enc.hand[2].uid]
		var before := run.enc.score
		var shown: Dictionary = run.preview(uids)
		assert_int(run.enc.score).is_equal(before)
		assert_int(run.enc.hand.size()).is_equal(8)
		var played := run.play(uids)
		assert_int(played.total).is_equal(shown.total)
