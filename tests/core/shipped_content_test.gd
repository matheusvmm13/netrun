extends GdUnitTestSuite
## The shipped content is valid and its derived numbers are well-formed.

func test_shipped_content_validates() -> void:
	var r: Dictionary = ContentValidator.validate()
	assert_array(r["errors"]).is_empty()
	assert_array(r["warnings"]).is_empty()

func test_ice_costs_stay_between_the_tier_bands() -> void:
	for li in 4:
		var target: int = LevelTable.target_of(li + 1)
		for id in IceCatalogue.ids():
			var pct: int = int(IceCatalogue.DEFS[id]["scrape_pct"])
			assert_int(pct).is_between(5, 30)
			assert_int(IceCatalogue.scrape_cost(id, target) % 5).is_equal(0)

func test_round_to_5_rounds_halves_up() -> void:
	assert_int(IceCatalogue.round5(33250)).is_equal(335)
	assert_int(IceCatalogue.round5(52250)).is_equal(525)
	assert_int(IceCatalogue.round5(8550)).is_equal(85)
	assert_int(IceCatalogue.round5(4160)).is_equal(40)
	assert_int(IceCatalogue.round5(10400)).is_equal(105)
