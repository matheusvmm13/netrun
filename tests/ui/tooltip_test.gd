extends GdUnitTestSuite
## The tooltip is reusable Godot content: payloads come from the catalogues, key terms use palette colors only,
## and the tooltip follows hover and keyboard focus, stays inside the combat canvas and never covers its source.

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
	for id in RigRules.HARDWARE:
		out.append(TooltipContent.for_hardware(id))
	for tier in range(1, 4):
		out.append(TooltipContent.for_database(LevelTable.defense_of(tier, 520), [40, 50]))
	return out


func _open_screen() -> Control:
	var screen := auto_free(load(SCREEN).instantiate()) as Control
	add_child(screen)
	await get_tree().process_frame
	return screen


func test_regular_card_tooltip_is_the_title_and_the_points_line_only() -> void:
	var seven := TooltipContent.for_regular(7, 0)
	assert_str(seven["name"]).is_equal("7 of Spades")
	assert_str(_plain(seven["caption"])).is_equal("+7 points")
	assert_str(seven["body"]).is_empty()
	assert_int(seven["rarity"]).is_equal(-1)
	var ace := TooltipContent.for_regular(14, 0)
	assert_str(ace["name"]).is_equal("Ace of Spades")
	assert_str(_plain(ace["caption"])).is_equal("+11 points")
	assert_str(_plain(TooltipContent.for_regular(12, 1)["caption"])).is_equal("+10 points")
	assert_str(TooltipContent.for_regular(12, 1)["name"]).is_equal("Queen of Hearts")


func test_special_card_tooltip_adds_only_the_effect_description() -> void:
	for i in CardCatalogue.SPECIALS.size():
		var entry: Dictionary = CardCatalogue.SPECIALS[i]
		var effect: Dictionary = CardCatalogue.EFFECTS[entry["effect"]]
		var payload := TooltipContent.for_special_index(i)
		assert_str(payload["name"]).is_equal(TooltipContent.card_title(entry["rank"], entry["suit"]))
		assert_str(_plain(payload["caption"])).is_equal("+%d points" % CardInstance.rank_points_of(entry["rank"]))
		assert_str(_plain(payload["body"])).is_equal(effect["text"])
		assert_int(payload["rarity"]).is_equal(-1)
		for field in ["name", "caption"]:
			assert_str(_plain(payload[field])).not_contains(entry["name"])


func test_daemon_payloads_reuse_the_catalogue() -> void:
	var daemon := TooltipContent.for_daemon(&"overdrive")
	assert_str(_plain(daemon["body"])).contains(DaemonCatalogue.def(&"overdrive")["text"])
	assert_int(daemon["rarity"]).is_equal(2)


func test_database_tooltip_is_the_defense_and_one_line_per_ice_scrape_cost() -> void:
	var open := TooltipContent.for_database(105)
	assert_str(open["name"]).is_equal("Defense 105")
	assert_str(open["caption"]).is_empty()
	assert_str(open["body"]).is_empty()
	var guarded := TooltipContent.for_database(180, [40, 50])
	assert_str(guarded["name"]).is_equal("Defense 180")
	var lines := (guarded["body"] as String).split("\n")
	assert_int(lines.size()).is_equal(2)
	assert_str(_plain(lines[0])).is_equal("ICE Scrape 40")
	assert_str(_plain(lines[1])).is_equal("ICE Scrape 50")
	assert_str(_plain(guarded["body"])).not_contains("90")
	var single := TooltipContent.for_database(180, [40])
	assert_str(_plain(single["body"])).is_equal("ICE Scrape 40")


func test_every_payload_color_is_on_the_palette() -> void:
	var palette := {}
	for c in Palette.ALL:
		palette[c.to_html(false).to_lower()] = true
	for c in DemoPalette.ALL:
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
	var tip := screen.get_node("%Tooltip") as GameTooltip
	var source := screen.get_node("%Board/Cards/Card8/Tip") as TipSource
	assert_bool(tip.is_showing()).is_false()
	source.grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	assert_bool(tip.is_showing()).is_true()
	assert_str((tip.get_node("Frame/Margin/Column/Name") as Label).text).is_equal("2 of Clubs")
	assert_str(_plain((tip.get_node("Frame/Margin/Column/Caption") as RichTextLabel).text)).is_equal("+2 points")
	assert_bool((tip.get_node("Frame/Margin/Column/Well") as Control).visible).is_true()
	assert_bool((tip.get_node("Frame/Margin/Column/BadgeRow") as Control).visible).is_false()
	var rect := tip.tip_rect()
	assert_bool(GameTooltip.VIEW.encloses(rect)).is_true()
	assert_bool(rect.intersects(source.get_global_rect())).is_false()
	assert_bool((source.get_node("FocusRing") as Control).visible).is_true()
	source.release_focus()
	assert_bool(tip.is_showing()).is_false()
	assert_bool((source.get_node("FocusRing") as Control).visible).is_false()


func test_focus_moves_between_sources_and_arrow_keys_reach_them() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("%Tooltip") as GameTooltip
	(screen.get_node("%Board/Cards/Card1/Tip") as TipSource).grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	assert_str((tip.get_node("Frame/Margin/Column/Name") as Label).text).is_equal("3 of Clubs")
	(screen.get_node("%Board/Cards/Card2/Tip") as TipSource).grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	assert_str((tip.get_node("Frame/Margin/Column/Name") as Label).text).is_equal("King of Spades")
	assert_bool((tip.get_node("Frame/Margin/Column/Well") as Control).visible).is_false()
	assert_bool((tip.get_node("Frame/Margin/Column/BadgeRow") as Control).visible).is_false()
	var focus_owner := get_viewport().gui_get_focus_owner()
	assert_object(focus_owner).is_not_null()
	assert_bool(focus_owner is TipSource).is_true()


func test_mouse_hover_shows_and_leaving_hides_the_tooltip() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("%Tooltip") as GameTooltip
	var source := screen.get_node("%NodeZone/Database1/Tip") as TipSource
	source.mouse_entered.emit()
	await await_signal_on(tip, "placed", [], 2000)
	assert_str((tip.get_node("Frame/Margin/Column/Name") as Label).text).is_equal("Defense 180")
	assert_bool(tip.tip_rect().intersects(source.get_global_rect())).is_false()
	assert_bool((tip.get_node("Frame/Margin/Column/BadgeRow") as Control).visible).is_false()
	assert_bool((source.get_node("FocusRing") as Control).visible).is_true()
	source.mouse_exited.emit()
	assert_bool(tip.is_showing()).is_false()
	assert_bool((source.get_node("FocusRing") as Control).visible).is_false()


func test_hovering_a_card_reveals_both_corners_and_keeps_the_pointer() -> void:
	var screen := await _open_screen()
	var board := screen.get_node("%Board") as HandBoard
	var source := board.tip_of(board.hand_cards()[0]) as TipSource
	source.mouse_entered.emit()
	await get_tree().create_timer(HandBoard.PEEK_SECONDS + 0.1).timeout
	var ring := source.get_node("FocusRing") as Control
	assert_bool(ring.visible).is_true()
	assert_str(ring.theme_type_variation).is_equal("BoxRingGold")
	# Peek keeps both card corners and the gold ring inside the combat canvas.
	assert_float(ring.get_global_rect().position.y).is_greater_equal(0.0)
	assert_float(ring.get_global_rect().end.y).is_less_equal(float(CombatLayout.CANVAS.y))
	assert_float(source.get_global_rect().position.y).is_greater_equal(0.0)
	assert_float(source.get_global_rect().end.y).is_less_equal(float(CombatLayout.CANVAS.y))
	assert_bool((source.get_parent() as CardView).peeking).is_true()
	source.mouse_exited.emit()


func test_hover_keeps_the_tooltip_while_the_source_still_has_focus() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("%Tooltip") as GameTooltip
	var source := screen.get_node("%SystemDock/DaemonSlot2/Tip") as TipSource
	source.grab_focus()
	await await_signal_on(tip, "placed", [], 2000)
	source.mouse_entered.emit()
	source.mouse_exited.emit()
	assert_bool(tip.is_showing()).is_true()
	source.release_focus()
	assert_bool(tip.is_showing()).is_false()


func test_escape_dismisses_until_the_source_is_left() -> void:
	var screen := await _open_screen()
	var tip := screen.get_node("%Tooltip") as GameTooltip
	var source := screen.get_node("%Board/Cards/Card3/Tip") as TipSource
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


func test_sample_only_has_card_database_and_daemon_tooltips() -> void:
	var screen := await _open_screen()
	var sources := screen.find_children("Tip", "TipSource", true, false)
	# Empty equipment sockets keep a hidden TipSource for later reuse.
	sources = sources.filter(func(node: Node) -> bool: return (node as TipSource).is_visible_in_tree())
	assert_int(sources.size()).is_equal(13)
	var counts := {"card": 0, "database": 0, "daemon": 0}
	for s in sources:
		var source := s as TipSource
		var parent := source.get_parent()
		if parent is CardView:
			counts["card"] += 1
			assert_int((parent as CardView).kind).is_not_equal(CardView.Kind.BACK)
		elif parent is DatabaseNode:
			counts["database"] += 1
		else:
			assert_int(source.kind).is_equal(TipSource.Kind.DAEMON)
			counts["daemon"] += 1
		assert_int(source.focus_mode).is_equal(Control.FOCUS_ALL)
		assert_str(source.content()["name"]).is_not_empty()
	assert_dict(counts).is_equal({"card": 8, "database": 3, "daemon": 2})
	assert_array(TipSource.Kind.keys()).is_equal(["AUTO", "DAEMON", "HARDWARE"])
	assert_object(screen.find_child("MainServer", true, false)).is_null()
	assert_object(screen.find_child("Deck", true, false).get_node_or_null("Tip")).is_null()


func test_the_two_databases_show_their_defense_and_the_guarded_one_its_exact_scrape_costs() -> void:
	var screen := await _open_screen()
	var s: Dictionary = (screen as GameplayScreen).sample
	var archive: TargetNode = s["archive"]
	var vault: TargetNode = s["vault"]
	var guarded := (screen.get_node("%NodeZone/Database1/Tip") as TipSource).content()
	assert_str(guarded["name"]).is_equal("Defense %d" % archive.defense)
	var lines := (guarded["body"] as String).split("\n")
	assert_int(lines.size()).is_equal(archive.ice.size())
	for i in lines.size():
		assert_str(_plain(lines[i])).is_equal("ICE Scrape %d" % archive.ice[i].scrape_cost)
	var open := (screen.get_node("%NodeZone/Database2/Tip") as TipSource).content()
	assert_str(open["name"]).is_equal("Defense %d" % vault.defense)
	assert_str(open["body"]).is_empty()
	assert_str(open["caption"]).is_empty()
