extends GdUnitTestSuite
## The tooltip is reusable Godot content: payloads come from the catalogues, key terms use palette colors only,
## and the tooltip follows hover and keyboard focus, stays inside the 480x270 canvas and never covers its source.

const SCREEN := "res://src/ui/screens/gameplay_screen.tscn"

var _hex_regex := RegEx.create_from_string("#([0-9a-fA-F]{6})")


func _plain(bbcode: String) -> String:
	var out := RegEx.create_from_string("\\[/?[a-z_]+(?:=[^\\]]*)?\\]").sub(bbcode, "", true)
	out = RegEx.create_from_string("\\s+").sub(out, " ", true).strip_edges()
	return RegEx.create_from_string(" ([.;,])").sub(out, "$1", true)


func _all_payloads() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rank in range(2, 15):
		for suit in 4:
			out.append(TooltipContent.for_regular(rank, suit))
	for i in CardCatalogue.SPECIALS.size():
		out.append(TooltipContent.for_special_index(i))
	for id in DaemonCatalogue.ids():
		out.append(TooltipContent.for_daemon(id))
	for id in IceCatalogue.ids():
		out.append(TooltipContent.for_ice(id))
	for tier in range(1, 4):
		out.append(TooltipContent.for_database("Archive-7", tier))
	for id in TooltipContent.RULES:
		out.append(TooltipContent.for_rule(id))
	return out


func _open_screen() -> Control:
	var screen := auto_free(load(SCREEN).instantiate()) as Control
	add_child(screen)
	await get_tree().process_frame
	return screen


func test_special_card_payloads_repeat_the_catalogue_text_and_rarity() -> void:
	for i in CardCatalogue.SPECIALS.size():
		var entry: Dictionary = CardCatalogue.SPECIALS[i]
		var effect: Dictionary = CardCatalogue.EFFECTS[entry["effect"]]
		var payload := TooltipContent.for_special_index(i)
		assert_str(payload["name"]).is_equal(entry["name"])
		assert_int(payload["rarity"]).is_equal(effect["rarity"])
		assert_str(_plain(payload["body"])).is_equal(effect["text"])
		assert_str(_plain(payload["caption"])).contains(TooltipContent.card_title(entry["rank"], entry["suit"]))


func test_regular_card_payloads_have_no_rarity_and_state_the_rank_points() -> void:
	var ace := TooltipContent.for_regular(14, 0)
	assert_str(ace["name"]).is_equal("Ace of Spades")
	assert_int(ace["rarity"]).is_equal(-1)
	assert_str(_plain(ace["body"])).contains("11 Points")
	assert_str(_plain(TooltipContent.for_regular(12, 1)["body"])).contains("10 Points")
	assert_str(_plain(TooltipContent.for_regular(7, 3)["body"])).contains("7 Points")


func test_daemon_ice_and_database_payloads_reuse_existing_facts() -> void:
	var daemon := TooltipContent.for_daemon(&"overdrive")
	assert_str(_plain(daemon["body"])).contains(DaemonCatalogue.def(&"overdrive")["text"])
	assert_int(daemon["rarity"]).is_equal(2)
	var ice := TooltipContent.for_ice(&"tripwire")
	assert_str(_plain(ice["body"])).contains("SR-01 SHRED")
	assert_str(_plain(ice["body"])).contains("The last scoring card loses 5 points.")
	assert_int(ice["rarity"]).is_equal(-1)
	var kill_switch := TooltipContent.for_ice(&"kill_switch")
	assert_str(_plain(kill_switch["body"])).contains("below 30% of the target")
	var database := TooltipContent.for_database("Vault-2", 3)
	assert_str(_plain(database["body"])).contains("1 of 4 data cards")
	assert_str(_plain(TooltipContent.for_rule(&"rationed_net")["body"])).is_equal("2 discards instead of 3.")


func test_ice_tooltips_never_reveal_salvage_and_database_tooltips_do_not_repeat_the_defense() -> void:
	for id in IceCatalogue.ids():
		var text := _plain(TooltipContent.for_ice(id)["body"]).to_lower()
		assert_bool(text.contains("salvage") or text.contains("drop") or text.contains("chance")).override_failure_message("ICE %s leaks Salvage" % id).is_false()
	for tier in range(1, 4):
		var text := _plain(TooltipContent.for_database("Archive-7", tier)["body"])
		assert_bool(text.contains(str(LevelTable.DB_TIERS[tier]["defense_pct"]))).is_false()


func test_every_payload_color_is_on_the_palette() -> void:
	var palette := {}
	for c in Palette.ALL:
		palette[c.to_html(false).to_lower()] = true
	var seen := 0
	for payload in _all_payloads():
		for m in _hex_regex.search_all(payload["caption"] + payload["body"]):
			seen += 1
			assert_bool(palette.has(m.get_string(1).to_lower())).override_failure_message("off palette: " + m.get_string(0)).is_true()
	assert_int(seen).is_greater(50)


func test_key_terms_get_accents_and_text_colors_never_use_the_forbidden_dark_colors() -> void:
	var mult := TooltipContent.accent("x2 Mult; 25% chance")
	assert_str(mult).contains("bgcolor=" + TooltipContent.hex(Palette.CRIMSON))
	assert_str(mult).contains("color=" + TooltipContent.hex(Palette.FROST))
	assert_str(TooltipContent.accent("+20 Points.")).contains("color=" + TooltipContent.hex(Palette.TEAL))
	assert_str(TooltipContent.accent("+5 Creds at the end")).contains("color=" + TooltipContent.hex(Palette.GOLD))
	assert_str(TooltipContent.accent("Each scoring Spade gives +2 Mult.")).contains("bgcolor=" + TooltipContent.hex(Palette.BONE))
	var forbidden := [Palette.CRIMSON, Palette.VIOLET, Palette.MAGENTA, Palette.ROSE, Palette.SLATE]
	for payload in _all_payloads():
		for m in RegEx.create_from_string("\\[color=#([0-9a-f]{6})\\]").search_all(payload["caption"] + payload["body"]):
			var c := Color(m.get_string(1))
			var on_chip: bool = payload["body"].contains("bgcolor") or payload["caption"].contains("bgcolor")
			if c in forbidden:
				assert_bool(on_chip).override_failure_message("forbidden dark text color without a chip").is_true()


func test_placement_stays_inside_the_canvas_and_clear_of_the_source() -> void:
	var size := Vector2(124, 90)
	var sources := [
		Rect2(0, 0, 20, 20), Rect2(460, 0, 20, 20), Rect2(0, 250, 20, 20), Rect2(460, 250, 20, 20),
		Rect2(230, 0, 36, 36), Rect2(230, 234, 48, 36), Rect2(0, 120, 20, 20), Rect2(460, 120, 20, 20), Rect2(224, 174, 48, 76),
	]
	for src: Rect2 in sources:
		var pos := GameTooltip.place(src, size)
		var rect := Rect2(pos, size)
		assert_bool(GameTooltip.VIEW.grow(-GameTooltip.EDGE + 0.01).encloses(rect)).override_failure_message("outside the canvas for %s" % src).is_true()
		assert_bool(rect.intersects(src)).override_failure_message("covers the source %s" % src).is_false()


func test_keyboard_focus_shows_the_tooltip_and_losing_focus_hides_it() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("Tooltip") as GameTooltip
	var source := screen.get_node("Hand/Card8/Tip") as TipSource
	assert_bool(tip.is_showing()).is_false()
	source.grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	assert_bool(tip.is_showing()).is_true()
	assert_str((tip.get_node("Frame/Margin/Column/Name") as Label).text).is_equal("Glass Cannon")
	assert_bool((tip.get_node("Frame/Margin/Column/BadgeRow") as Control).visible).is_true()
	assert_str((tip.get_node("Frame/Margin/Column/BadgeRow/Badge/Label") as Label).text).is_equal("Rare")
	var rect := tip.tip_rect()
	assert_bool(GameTooltip.VIEW.encloses(rect)).is_true()
	assert_bool(rect.intersects(source.get_global_rect())).is_false()
	assert_bool((source.get_node("FocusRing") as Control).visible).is_true()
	source.release_focus()
	assert_bool(tip.is_showing()).is_false()
	assert_bool((source.get_node("FocusRing") as Control).visible).is_false()


func test_focus_moves_between_sources_and_arrow_keys_reach_them() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("Tooltip") as GameTooltip
	(screen.get_node("Hand/Card1/Tip") as TipSource).grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	assert_str((tip.get_node("Frame/Margin/Column/Name") as Label).text).is_equal("Surge Chip")
	(screen.get_node("Hand/Card2/Tip") as TipSource).grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	assert_str((tip.get_node("Frame/Margin/Column/Name") as Label).text).is_equal("King of Spades")
	assert_bool((tip.get_node("Frame/Margin/Column/BadgeRow") as Control).visible).is_false()
	var focus_owner := get_viewport().gui_get_focus_owner()
	assert_object(focus_owner).is_not_null()
	assert_bool(focus_owner is TipSource).is_true()


func test_mouse_hover_shows_and_leaving_hides_the_tooltip() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("Tooltip") as GameTooltip
	var source := screen.get_node("NodeZone/Database1Ice1/Tip") as TipSource
	source.mouse_entered.emit()
	await await_signal_on(tip, "placed", [], 2000)
	assert_str((tip.get_node("Frame/Margin/Column/Name") as Label).text).is_equal("Tripwire")
	assert_bool(tip.tip_rect().intersects(source.get_global_rect())).is_false()
	assert_bool((tip.get_node("Frame/Margin/Column/BadgeRow") as Control).visible).is_false()
	source.mouse_exited.emit()
	assert_bool(tip.is_showing()).is_false()


func test_hover_keeps_the_tooltip_while_the_source_still_has_focus() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("Tooltip") as GameTooltip
	var source := screen.get_node("TopBar/DaemonSlot2/Tip") as TipSource
	source.grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	source.mouse_entered.emit()
	source.mouse_exited.emit()
	assert_bool(tip.is_showing()).is_true()
	source.release_focus()
	assert_bool(tip.is_showing()).is_false()


func test_escape_dismisses_until_the_source_is_left() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("Tooltip") as GameTooltip
	var source := screen.get_node("Hand/Card3/Tip") as TipSource
	source.grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	tip._unhandled_input(cancel)
	assert_bool(tip.is_showing()).is_false()
	source.mouse_entered.emit()
	await get_tree().process_frame
	assert_bool(tip.is_showing()).is_false()
	source.release_focus()
	source.mouse_exited.emit()
	source.grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	assert_bool(tip.is_showing()).is_true()


func test_accept_and_click_toggle_the_card_selection() -> void:
	var screen := await _open_screen()
	var card := screen.get_node("Hand/Card4") as CardView
	var source := screen.get_node("Hand/Card4/Tip") as TipSource
	assert_bool(card.selected).is_false()
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	source._gui_input(accept)
	assert_bool(card.selected).is_true()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	source._gui_input(click)
	assert_bool(card.selected).is_false()


func test_every_hand_card_ice_database_and_daemon_is_a_focusable_tooltip_source() -> void:
	var screen := await _open_screen()
	var sources := screen.find_children("Tip", "TipSource", true, false)
	assert_int(sources.size()).is_equal(17)
	for s in sources:
		assert_int((s as Control).focus_mode).is_equal(Control.FOCUS_ALL)
		assert_str((s as TipSource).content()["name"]).is_not_empty()
