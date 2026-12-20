extends GdUnitTestSuite

const SCREEN := preload("res://src/ui/screens/gameplay_screen.tscn")
const PAY := preload("res://art_preview/gameplay_pay_scrape.tscn")
const TIERS := preload("res://src/ui/theme/hand_tiers.tres")


func test_tunable_edges_start_solid_at_25_and_strong_at_60_and_require_a_clear_for_critical() -> void:
	for pair in [[0, "Weak"], [69, "Weak"], [70, "Solid"], [167, "Solid"], [168, "Strong"], [279, "Strong"], [280, "Critical"], [350, "Critical"]]:
		assert_str(TIERS.style_for(pair[0], 280)).is_equal("Hand" + pair[1])
	assert_str(TIERS.style_for(1, 0)).is_equal("HandWeak")
	var tuned := TIERS.duplicate() as HandTiers
	tuned.solid_at_percent = 20
	tuned.strong_above_percent = 50
	assert_str(tuned.style_for(20, 100)).is_equal("HandSolid")
	assert_str(tuned.style_for(51, 100)).is_equal("HandStrong")


func test_the_same_flush_uses_overflow_on_archive_and_net_on_the_main_server() -> void:
	var screen := auto_free(SCREEN.instantiate()) as GameplayScreen
	add_child(screen)
	var level: LevelState = screen.sample["level"]
	var combo := screen.get_node("%TerminalTarget/Combo") as Label
	var outcome := screen.preview_scrape()
	assert_int(outcome.net).is_equal(340)
	assert_int(outcome.main_gain).is_equal(160)
	assert_str(combo.theme_type_variation).is_equal("HandSolid")
	level.score = 300
	screen.preview_scrape()
	assert_str(combo.theme_type_variation).is_equal("HandStrong")
	level.score = 360
	screen.preview_scrape()
	assert_str(combo.theme_type_variation).is_equal("HandCritical")
	level.selected_target = TargetNode.MAIN_ID
	level.score = 240
	(screen.get_node("%Board") as HandBoard).set_selection(screen.initial_selection)
	var main := screen.preview_scrape()
	assert_int(main.main_gain).is_equal(main.net)
	assert_int(main.main_gain).is_equal(270)
	assert_str(combo.theme_type_variation).is_equal("HandStrong")
	assert_int(level.score).is_equal(240)


func test_all_combo_names_fit_and_plate_ink_is_not_filtered() -> void:
	var screen := auto_free(SCREEN.instantiate()) as GameplayScreen
	add_child(screen)
	var banner := screen.get_node("%HandName") as HandNameBanner
	var label := banner.get_node("HandName") as Label
	var plate := banner.get_node("Plate") as Panel
	# Flat demo: smooth filtering (not nearest/pixel).
	assert_int(plate.texture_filter).is_not_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	var sizes := {}
	for gain in [10, 50, 90, 100]:
		banner.show_preview("Flush", gain, 100)
		assert_str(plate.theme_type_variation).is_equal(label.theme_type_variation + "Plate")
		var font := label.get_theme_font("font") as FontFile
		# Flat demo type scale: all hand tiers use Space Grotesk Bold (weight 700+).
		assert_int(font.get_font_weight()).is_greater_equal(700)
		assert_bool(plate.get_theme_stylebox("panel") is StyleBoxEmpty).is_equal(gain == 10)
		for entry in Combos.TABLE:
			banner.show_preview(entry[0], gain, 100)
			assert_str(label.text).is_equal(entry[0])
			var size_px := label.get_theme_font_size("font_size")
			# Tier theme sizes step up; fitting may shrink long names but never below the prior tier's fitted size.
			assert_int(size_px).override_failure_message("%s should grow in %s" % [label.text, label.theme_type_variation]).is_greater_equal(sizes.get(label.text, 0))
			sizes[label.text] = maxi(sizes.get(label.text, 0), size_px)
			assert_int(label.get_line_count()).is_less_equal(2)
			assert_int(label.get_visible_line_count()).is_equal(label.get_line_count())
			assert_bool(plate.get_rect().encloses(label.get_rect())).is_true()


func test_critical_entry_shakes_once_then_resets_even_when_interrupted() -> void:
	var screen := auto_free(SCREEN.instantiate()) as GameplayScreen
	add_child(screen)
	var banner := screen.get_node("%HandName") as HandNameBanner
	var rest := banner.position
	banner.show_preview("Full House", 100, 100)
	banner._motion.custom_step(0.02)
	assert_bool(banner.position != rest).is_true()
	# Pair at 100/101 is Strong: kills the shake and clamp-scales in.
	banner.show_preview("Pair", 100, 101)
	assert_vector(banner.position).is_equal(rest)
	assert_float(banner.scale.x).is_greater(1.0)
	banner._motion.custom_step(0.15)
	assert_vector(banner.scale).is_equal(Vector2.ONE)
	# Clearing again is Critical: shake once, then settle; same tier does not replay.
	banner.show_preview("Flush", 102, 101)
	banner._motion.custom_step(0.02)
	assert_bool(banner.position != rest).is_true()
	banner._motion.custom_step(0.25)
	assert_vector(banner.position).is_equal(rest)
	assert_vector(banner.scale).is_equal(Vector2.ONE)
	banner.show_preview("Flush", 102, 101)
	assert_vector(banner.position).is_equal(rest)
	assert_vector(banner.scale).is_equal(Vector2.ONE)


func test_run_counts_only_resolved_gain_once() -> void:
	var screen := auto_free(SCREEN.instantiate()) as GameplayScreen
	add_child(screen)
	var score := screen.get_node("%MainServerHUD/Pair/ScoreValue") as Label
	var bar := screen.get_node("%MainServerHUD/Pair/Bar") as ProgressBar
	var level: LevelState = screen.sample["level"]
	var run := screen.get_node("%Actions/Run") as Button
	assert_str(score.text).is_equal("240")
	assert_float(bar.value).is_equal(240.0)
	run.pressed.emit()
	assert_str(score.text).is_equal("240")
	assert_int(level.score).is_equal(400)
	assert_int(level.runs_left).is_equal(2)
	assert_bool(run.disabled).is_true()
	run.pressed.emit()
	# Sample the tween directly. A slow frame can otherwise skip the interval entirely.
	var count := (screen.get_node("%MainServerHUD") as MainServerHUD)._count
	count.custom_step(0.12)
	assert_int(score.text.to_int()).is_between(241, 399)
	count.custom_step(0.35)
	assert_str(score.text).is_equal("400")
	assert_float(bar.value).is_equal(400.0)
	assert_int(level.runs_left).is_equal(2)
	await _wait_for_refill(screen)


func _wait_for_refill(screen: GameplayScreen) -> void:
	var deadline := Time.get_ticks_msec() + 4000
	while screen.action_busy() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(screen.action_busy()).is_false()


func test_scrape_changes_only_the_preview_until_confirmed() -> void:
	for skip in [false, true]:
		var preview := auto_free(PAY.instantiate()) as Control
		add_child(preview)
		await get_tree().process_frame
		await get_tree().process_frame
		var screen := preview.get_node("Screen") as GameplayScreen
		var level: LevelState = screen.sample["level"]
		var combo := screen.get_node("%TerminalTarget/Combo") as Label
		var score := screen.get_node("%MainServerHUD/Pair/ScoreValue") as Label
		var prompt := screen.get_node("%PayScrapePrompt") as PayScrapePrompt
		var board := screen.get_node("%Board") as HandBoard
		assert_bool(board.interaction_locked).is_true()
		level.score = 400
		(screen.get_node("%MainServerHUD") as MainServerHUD).set_level(level.main.node_name, level.target_score, level.score)
		(prompt.get_node("Slide/Row2/Check") as CheckBox).button_pressed = true
		assert_str(combo.theme_type_variation).is_equal("HandSolid")
		assert_str((prompt.get_node("Slide/NetValue") as Label).text).is_equal("250")
		(prompt.get_node("Slide/Row1/Check") as CheckBox).button_pressed = false
		assert_str(combo.theme_type_variation).is_equal("HandStrong")
		assert_str((prompt.get_node("Slide/Breach") as Label).text).is_equal("BREACH +110")
		assert_str(score.text).is_equal("400")
		assert_int(level.score).is_equal(400)
		var button := prompt.get_node("Slide/PayNothing" if skip else "Slide/PayAndScore") as Button
		button.pressed.emit()
		assert_bool(prompt.visible).is_false()
		assert_int(level.runs_left).is_equal(2)
		assert_int(level.score).is_equal(560 if skip else 510)
		(screen.get_node("%MainServerHUD") as MainServerHUD)._count.custom_step(0.45)
		await _wait_for_refill(screen)
		assert_str(score.text).is_equal(str(level.score))
		assert_bool(board.interaction_locked).is_false()
		assert_str(combo.text).is_equal("—")
		assert_bool(screen.get_node("%Actions/Run").disabled).is_true()
		preview.queue_free()


func test_pay_scrape_keeps_frozen_preview_if_selection_could_change() -> void:
	var screen := auto_free(SCREEN.instantiate()) as GameplayScreen
	add_child(screen)
	await get_tree().process_frame
	var board := screen.get_node("%Board") as HandBoard
	var before := screen.preview_scrape()
	assert_object(before).is_not_null()
	var net := before.net
	screen.begin_pay_scrape()
	assert_bool(board.interaction_locked).is_true()
	board.toggle(board.selected_cards()[0])
	assert_int(board.selected_cards().size()).is_equal(5)
	var frozen := screen.preview_scrape()
	assert_int(frozen.net).is_equal(net)
	screen.end_pay_scrape()
	assert_bool(board.interaction_locked).is_false()
	assert_bool(screen.get_node("%Actions/Run").disabled).is_false()


func test_discard_spends_a_discard_and_redraws_from_the_deck() -> void:
	var screen := auto_free(SCREEN.instantiate()) as GameplayScreen
	add_child(screen)
	await get_tree().process_frame
	var level: LevelState = screen.sample["level"]
	var board := screen.get_node("%Board") as HandBoard
	var discard := screen.get_node("%DrawDock/Discard/Count") as Label
	var deck := screen.get_node("%DrawDock/Deck/Count") as Label
	assert_str(deck.text).is_equal("[ 27 ]")
	assert_str(discard.text).is_equal("[ 5 ]")
	assert_int(level.discards_left).is_equal(1)
	await screen.resolve_discard()
	assert_int(level.discards_left).is_equal(0)
	assert_int(board.cards().size()).is_equal(LevelTable.HAND_SIZE)
	assert_int(level.hand.size()).is_equal(LevelTable.HAND_SIZE)
	assert_int(level.draw_pile.size()).is_equal(22)
	assert_int(level.discard_pile.size()).is_equal(10)
	assert_str(deck.text).is_equal("[ 22 ]")
	assert_str(discard.text).is_equal("[ 10 ]")
	assert_str((screen.get_node("%TerminalTarget/Combo") as Label).text).is_equal("—")
	assert_bool(screen.get_node("%Actions/Discard").disabled).is_true()
