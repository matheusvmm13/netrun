extends GdUnitTestSuite

func test_indexed_card_uses_hud_font_and_fits_two_digit_rank() -> void:
	var view := auto_free(load("res://src/ui/components/card_view.tscn").instantiate()) as CardView
	add_child(view)
	assert_str(CardView.FONT_RANK.resource_path).is_equal("res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf")
	for rank: String in CardView.RANKS:
		var width := CardView.FONT_RANK.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, ProtocolFace.RANK_SIZE).x
		assert_float(width).is_less(40.0)
	for suit in 4:
		view.show_protocol(CardInstance.make(suit, 10, suit))
		assert_int(view.get_node("Protocol").card.suit).is_equal(suit)
		assert_bool(view.get_node("TopRank").visible).is_false()
		assert_bool(view.get_node("BottomRank").visible).is_false()
	view.kind = CardView.Kind.BACK
	assert_bool(view.get_node("Protocol").visible).is_false()
	assert_bool(view.get_node("Face").visible).is_true()


func test_indexed_atlas_is_pixel_aligned() -> void:
	var sheet := ProtocolFace.ATLAS.get_image()
	assert_vector(sheet.get_size()).is_equal(Vector2i(48, 74))
	for suit in 4:
		var glyph := sheet.get_region(Rect2i(suit * 12, 0, 12, 12))
		assert_bool(glyph.is_invisible()).is_false()
	for y in sheet.get_height():
		for x in sheet.get_width():
			var alpha := sheet.get_pixel(x, y).a
			if alpha != 0.0 and alpha != 1.0:
				fail("Partial alpha at (%d, %d)" % [x, y])
				return


func test_badges_preserve_single_use_alongside_effects() -> void:
	var plain := CardInstance.make(1, 6, 2)
	assert_array(ProtocolFace.badges_for(plain)).is_empty()
	plain.salvage = true
	assert_array(ProtocolFace.badges_for(plain)).contains_exactly([ProtocolFace.Badge.SINGLE_USE])
	for entry in CardCatalogue.SPECIALS:
		var card := CardCatalogue.make_card(entry["id"], 2)
		var breaker := card.entry_id in [&"breaker", &"shielded_chip"]
		var mark := ProtocolFace.Badge.BREAKER if breaker else ProtocolFace.Badge.MODIFIER
		assert_array(ProtocolFace.badges_for(card)).contains_exactly([mark])
		card.salvage = true
		assert_array(ProtocolFace.badges_for(card)).contains_exactly([mark, ProtocolFace.Badge.SINGLE_USE])


func test_badge_sheet_has_three_icons() -> void:
	var sheet := ProtocolFace.BADGES.get_image()
	assert_vector(sheet.get_size()).is_equal(Vector2i(27, 9))
	for index in 3:
		assert_bool(sheet.get_region(Rect2i(index * 9, 0, 9, 9)).is_invisible()).is_false()
