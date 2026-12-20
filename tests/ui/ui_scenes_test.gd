extends GdUnitTestSuite
## The UI is real Godot content (scenes and a Theme) built through the editor; these tests keep it loadable and on the Japan Ramen layout.

const SCENES := [
	"res://src/ui/components/card_view.tscn",
	"res://src/ui/components/hand_board.tscn",
	"res://src/ui/components/database_node.tscn",
	"res://src/ui/components/main_server_hud.tscn",
	"res://src/ui/components/hand_name_banner.tscn",
	"res://src/ui/components/system_dock.tscn",
	"res://src/ui/components/draw_dock.tscn",
	"res://src/ui/components/action_pad.tscn",
	"res://src/ui/components/pay_scrape_prompt.tscn",
	"res://src/ui/components/interaction_window.tscn",
	"res://src/ui/components/game_tooltip.tscn",
	"res://src/ui/components/tip_source.tscn",
	"res://src/ui/components/terminal_target.tscn",
	"res://src/ui/screens/gameplay_screen.tscn",
	"res://src/ui/screens/hub_screen.tscn",
	"res://src/ui/screens/reward_pick_screen.tscn",
	"res://src/game/run_flow.tscn",
	"res://art_preview/gameplay_pay_scrape.tscn",
	"res://art_preview/in_pc_hand_preview.tscn",
	"res://art_preview/card_gallery.tscn",
	"res://art_preview/card_samples.tscn",
	"res://art_preview/card_modes.tscn",
	"res://art_preview/ui_kit.tscn",
	"res://art_preview/font_test.tscn",
]
const THEME := "res://src/ui/theme/netrun_theme.tres"


func test_every_ui_scene_loads_and_instantiates() -> void:
	for path in SCENES:
		var packed := load(path) as PackedScene
		assert_object(packed).override_failure_message("cannot load " + path).is_not_null()
		var node := packed.instantiate()
		assert_object(node).is_not_null()
		node.free()


func test_gameplay_screen_is_japan_ramen_without_side_rails() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Control
	assert_object(screen.get_node_or_null("SideRail")).is_null()
	assert_object(screen.get_node_or_null("Environment")).is_not_null()
	assert_object(screen.get_node_or_null("HUD")).is_not_null()
	assert_object(screen.get_node_or_null("OverlayLayer")).is_not_null()
	assert_object(screen.get_node_or_null("%InteractionWindow")).is_not_null()
	assert_object(screen.get_node_or_null("%PayScrapePrompt")).is_not_null()
	assert_object(screen.get_node_or_null("%ExecutionBuffer")).is_not_null()
	assert_vector(screen.get_node("%MainServerHUD").position).is_equal(Vector2(0, 0))
	# Region bounds come from CombatLayout (local positions under LeftColumn / HUD).
	assert_vector(screen.get_node("%Actions").position).is_equal(Vector2(CombatLayout.ACTIONS.position))
	assert_vector(screen.get_node("%Board").position).is_equal(Vector2(CombatLayout.BOARD.position))
	assert_float(screen.get_node("%Board").size.x).is_equal(float(CombatLayout.BOARD.size.x))
	assert_object(screen.get_node_or_null("%TerminalWell")).is_not_null()
	assert_object(screen.get_node_or_null("%TerminalTarget")).is_not_null()
	assert_object(screen.get_node_or_null("%HandName")).is_not_null()
	# Terminal stays inside the reserved left column (Variant B).
	assert_float(screen.get_node("%TerminalTarget").position.x).is_greater_equal(float(CombatLayout.MARGIN))
	assert_float(screen.get_node("%TerminalTarget").get_rect().end.y).is_less_equal(float(CombatLayout.CANVAS.y - CombatLayout.MARGIN))
	# TV-safe: critical docks stay inset from the canvas edges.
	assert_float(screen.get_node("%Actions").get_rect().end.x).is_less_equal(float(CombatLayout.CANVAS.x - CombatLayout.MARGIN))
	assert_float(screen.get_node("%SystemDock").get_global_rect().position.x).is_greater_equal(float(CombatLayout.MARGIN))
	var board := screen.get_node("%Board") as Control
	var actions := screen.get_node("%Actions") as Control
	var buffer := screen.get_node("%ExecutionBuffer") as Control
	assert_float(buffer.position.x).is_equal(float(CombatLayout.BUFFER.position.x))
	# Hand stays on-canvas; actions sit in the right column beside the board (Variant B).
	assert_float(board.position.y + HandBoard.HAND_REST_Y + HandBoard.CARD_SIZE.y).override_failure_message("the hand must stay on screen").is_less_equal(float(CombatLayout.CANVAS.y - CombatLayout.MARGIN))
	assert_float(board.position.y + HandBoard.SELECT_Y + HandBoard.CARD_SIZE.y).override_failure_message("the selected row stays fully visible").is_less_equal(float(CombatLayout.CANVAS.y - CombatLayout.MARGIN))
	assert_float(actions.position.x).is_greater_equal(board.position.x + board.size.x - 8.0)
	assert_vector(screen.get_node("%Room").size).is_equal(Vector2(CombatLayout.CANVAS))


func test_pay_scrape_prompt_reserves_space_for_ice_details() -> void:
	var prompt := auto_free(load("res://src/ui/components/pay_scrape_prompt.tscn").instantiate()) as Control
	assert_vector(prompt.size).is_equal(Vector2(400, 296))
	var anim := prompt.get_node("AnimationPlayer") as AnimationPlayer
	assert_bool(anim.has_animation(&"open")).is_true()


func test_pay_scrape_costs_are_score_deductions_in_points_not_currency() -> void:
	var prompt := auto_free(load("res://src/ui/components/pay_scrape_prompt.tscn").instantiate()) as Control
	var archive: TargetNode = InPcSample.make()["archive"]
	assert_int(archive.ice.size()).is_equal(2)
	for i in archive.ice.size():
		var cost := prompt.get_node("Slide/Row%d/Cost" % (i + 1)) as Label
		assert_str(cost.text).starts_with("-")
		assert_str(cost.text).ends_with(" pts")
		assert_str(str(cost.theme_type_variation)).is_not_equal("LabelGold")
		assert_object(prompt.get_node_or_null("Slide/Row%d/Coin" % (i + 1))).is_null()
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Control
	var scrape_costs: Array[int] = (screen.get_node("%NodeZone/Database1") as DatabaseNode).scrape_costs
	for i in scrape_costs.size():
		assert_str((prompt.get_node("Slide/Row%d/Cost" % (i + 1)) as Label).text).is_equal("-%d pts" % scrape_costs[i])
	for row in ["Row1", "Row2"]:
		assert_bool(prompt.get_node("Slide/%s/IceMini" % row) is TextureRect).is_true()
	assert_str((prompt.get_node("Slide/Breach") as Label).text).is_equal("BREACH +120")


func test_no_label_is_clipped_in_the_pay_scrape_prompt_and_score_dock() -> void:
	var scenes := [
		"res://src/ui/components/pay_scrape_prompt.tscn",
		"res://src/ui/components/main_server_hud.tscn",
		"res://src/ui/components/system_dock.tscn",
		"res://src/ui/components/draw_dock.tscn",
	]
	for path in scenes:
		var root := auto_free(load(path).instantiate()) as Control
		add_child(root)
		await get_tree().process_frame
		var frame := root.get_node_or_null("Slide/Frame") as Control
		var panel_rect := (frame if frame != null else root).get_global_rect().grow(1.5)
		for label in root.find_children("*", "Label", true, false):
			var l := label as Label
			if l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.text == "":
				continue
			if l.find_parent("RunInfo") != null:
				continue
			if not l.visible:
				continue
			assert_float(l.get_minimum_size().x).override_failure_message("%s: '%s' is wider than its box" % [path, l.text]).is_less_equal(l.size.x + 1.01)
			var box := Rect2(l.global_position, Vector2(l.get_minimum_size().x, l.size.y))
			assert_bool(panel_rect.encloses(box)).override_failure_message("%s: '%s' leaves its panel" % [path, l.text]).is_true()
		root.queue_free()


func test_pay_scrape_moment_keeps_the_actions_and_the_prompt_consistent() -> void:
	var preview := auto_free(load("res://art_preview/gameplay_pay_scrape.tscn").instantiate()) as Control
	add_child(preview)
	await get_tree().process_frame
	await get_tree().process_frame
	var screen := preview.get_node("Screen") as GameplayScreen
	var pad := screen.get_node("%Actions") as ActionPad
	assert_str(pad.run_button.text).contains("2")
	assert_str((screen.get_node("%PayScrapePrompt/Slide/RunsLeft") as Label).text).is_equal("RUNS LEFT 2")
	assert_bool(pad.run_button.disabled).is_true()
	assert_bool(pad.discard_button.disabled).is_true()
	screen.end_pay_scrape()
	assert_bool(pad.run_button.disabled).is_false()
	assert_str(pad.run_button.text).contains("2")


func test_databases_sit_on_the_open_board_with_corner_brackets() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Control
	add_child(screen)
	await get_tree().process_frame
	assert_object(screen.get_node_or_null("Shelf")).is_null()
	assert_object(screen.get_node_or_null("Face")).is_null()
	var zone := screen.get_node("%NodeZone") as Control
	for name in ["Database1", "Database2", "Database3"]:
		var db := zone.get_node(name) as DatabaseNode
		assert_float(db.position.y).is_greater_equal(40.0)
		assert_float(db.position.y).is_less(120.0)
		assert_object(db.get_node_or_null("Art")).is_not_null()
	var brackets := zone.get_node("TargetRing") as Control
	assert_bool(brackets.visible).is_true()
	assert_object(brackets.get_script()).is_not_null()


func test_card_view_uses_flat_face_and_special_emblem() -> void:
	var card := auto_free(load("res://src/ui/components/card_view.tscn").instantiate()) as CardView
	add_child(card)
	card.rank_index = 12
	card.suit_index = 3
	assert_object(card.get_node("Face")).is_not_null()
	assert_bool((card.get_node("SuitGlyph") as TextureRect).visible).is_true()
	assert_bool((card.get_node("Emblem") as TextureRect).visible).is_false()
	assert_vector(card.size).is_equal(CardView.CELL)
	card.kind = CardView.Kind.SPECIAL
	card.special_index = 9
	assert_bool(card.is_rare()).is_true()
	assert_bool((card.get_node("SuitGlyph") as TextureRect).visible).is_false()
	assert_bool((card.get_node("Emblem") as TextureRect).visible).is_true()
	var emblem := (card.get_node("Emblem") as TextureRect).texture
	assert_object(emblem).is_not_null()
	assert_str(emblem.resource_path).contains("emblem_mod_")
	card.special_index = 2
	assert_bool(card.is_rare()).is_false()
	card.mini = true
	assert_vector(card.size).is_equal(CardView.MINI_CELL)
	card.queue_free()


func test_theme_uses_only_palette_colors_and_native_type() -> void:
	var theme := load(THEME) as Theme
	assert_object(theme).is_not_null()
	# Flat demo theme may still carry parked pixel Palette button colors alongside DemoPalette labels.
	var allowed := {}
	for c in Palette.ALL:
		allowed[c.to_html(false).to_lower()] = true
	for c in DemoPalette.ALL:
		allowed[c.to_html(false).to_lower()] = true
	for type_name in theme.get_color_type_list():
		for color_name in theme.get_color_list(type_name):
			var c := theme.get_color(color_name, type_name)
			var key := c.to_html(false).to_lower()
			assert_bool(allowed.has(key)).override_failure_message("%s/%s is off palette (%s)" % [type_name, color_name, key]).is_true()
	assert_str(String(theme.get_type_variation_base(&"ButtonLime"))).is_equal("Button")
	assert_str(theme.default_font.resource_path).is_equal("res://assets/fonts/space_grotesk_regular.ttf")
	assert_str(ProjectSettings.get_setting("display/window/stretch/mode")).is_equal("canvas_items")
	assert_str(ProjectSettings.get_setting("display/window/stretch/scale_mode")).is_equal("fractional")
	assert_int(theme.default_font_size).is_equal(14)
	assert_int(Palette.ALL.size()).is_equal(17)
	assert_int(DemoPalette.ALL.size()).is_equal(14)


func test_a_guarded_database_swaps_to_the_ice_icon_without_aura_or_seal() -> void:
	var scene := load("res://src/ui/components/database_node.tscn") as PackedScene
	var open := auto_free(scene.instantiate()) as DatabaseNode
	var guarded := auto_free(scene.instantiate()) as DatabaseNode
	add_child(open)
	add_child(guarded)
	for db: DatabaseNode in [open, guarded]:
		db.tier = 2
	guarded.scrape_costs = [40, 50]
	await get_tree().process_frame
	assert_bool(open.is_guarded()).is_false()
	assert_bool(guarded.is_guarded()).is_true()
	assert_object(open.get_node_or_null("Aura")).is_null()
	assert_object(open.get_node_or_null("Seal")).is_null()
	# Defense and ICE stay visible on every Database (constraint-audit fix).
	for db: DatabaseNode in [open, guarded]:
		assert_bool((db.get_node("Defense") as Label).visible).is_true()
		assert_bool((db.get_node("Ice") as Label).visible).is_true()
		assert_str((db.get_node("Defense") as Label).text).starts_with("DEF ")
	assert_str((open.get_node("Ice") as Label).text).is_equal("NO ICE")
	assert_str((guarded.get_node("Ice") as Label).text).is_equal("ICE×2")
	var open_art := (open.get_node("Art") as TextureRect).texture
	var guarded_art := (guarded.get_node("Art") as TextureRect).texture
	assert_object(open_art).is_same(DatabaseNode.OPEN)
	assert_object(guarded_art).is_same(DatabaseNode.GUARDED)
	assert_object(guarded_art).is_not_same(open_art)
	assert_int(guarded.defense()).is_equal(open.defense())


func test_the_gameplay_screen_has_one_guarded_and_one_open_database_and_no_ice_or_server_sprites() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Control
	add_child(screen)
	await get_tree().process_frame
	var guarded := screen.get_node("%NodeZone/Database1") as DatabaseNode
	var open := screen.get_node("%NodeZone/Database2") as DatabaseNode
	assert_array(guarded.scrape_costs).is_equal([40, 50])
	assert_array(open.scrape_costs).is_empty()
	assert_int(screen.get_node("%NodeZone").get_child_count()).is_equal(4)
	assert_bool((screen.get_node("%NodeZone/TargetRing") as Control).get_global_rect().encloses(guarded.get_global_rect().grow(-1))).is_true()


func test_guarded_and_open_database_icons_are_flat_svgs() -> void:
	assert_str(DatabaseNode.OPEN.resource_path).is_equal("res://assets/ui/flat/icon_database.svg")
	assert_str(DatabaseNode.GUARDED.resource_path).is_equal("res://assets/ui/flat/icon_database_ice.svg")
	assert_vector(DatabaseNode.OPEN.get_size()).is_equal(DatabaseNode.GUARDED.get_size())


func test_rank_labels_are_mirrored_and_follow_regular_and_special_cards() -> void:
	var card := auto_free(load("res://src/ui/components/card_view.tscn").instantiate()) as CardView
	add_child(card)
	var top := card.get_node("TopRank") as Label
	var bottom := card.get_node("BottomRank") as Label
	for small in [false, true]:
		card.mini = small
		card.kind = CardView.Kind.REGULAR
		for suit in 4:
			card.suit_index = suit
			for rank in 13:
				card.rank_index = rank
				assert_str(top.text).is_equal("A 2 3 4 5 6 7 8 9 10 J Q K".split(" ")[rank])
				assert_str(bottom.text).is_equal(top.text)
				assert_bool(top.get_theme_color("font_color") == TooltipContent.SUIT_INK[suit]).is_true()
		card.kind = CardView.Kind.SPECIAL
		for i in CardCatalogue.SPECIALS.size():
			card.special_index = i
			assert_str(top.text).is_equal("9 Q 7 8 8 10 3 3 3 2".split(" ")[i])
			assert_str(bottom.text).is_equal(top.text)
		assert_float(absf(bottom.rotation - PI)).is_less(0.001)
		card.kind = CardView.Kind.BACK
		assert_bool(top.visible or bottom.visible).is_false()


func test_japan_ramen_banks_on_a_top_score_bar_with_terminal_well() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Control
	assert_object(screen.get_node_or_null("SideRail")).is_null()
	assert_object(screen.get_node_or_null("%TerminalWell")).is_not_null()
	assert_object(screen.get_node_or_null("%TerminalTarget")).is_not_null()
	assert_object(screen.get_node_or_null("%MainServerHUD")).is_not_null()
	var bars := screen.find_children("*", "ProgressBar", true, false)
	assert_int(bars.size()).is_equal(1)
	assert_str((screen.get_node("%MainServerHUD/Pair/ScoreValue") as Label).text).is_equal("240")
	assert_str((screen.get_node("%MainServerHUD/Pair/Slash") as Label).text).is_equal("/")
	assert_object(screen.get_node_or_null("%MainServerHUD/Pair/Bar")).is_not_null()
	assert_str((screen.get_node("%MainServerHUD/RuleLine") as Label).text).is_equal("RULE // RATIONED NET")
	assert_str((screen.get_node("%DrawDock/Deck/Count") as Label).text).is_equal("[ 27 ]")
	assert_str((screen.get_node("%DrawDock/Discard/Count") as Label).text).is_equal("[ 5 ]")


func test_system_dock_ram_pips_follow_set_ram() -> void:
	var dock := auto_free(load("res://src/ui/components/system_dock.tscn").instantiate()) as SystemDock
	add_child(dock)
	await get_tree().process_frame
	dock.set_ram(1, 4)
	assert_str((dock.get_node("Amount") as Label).text).is_equal("RAM 1/4")
	var pips := dock.get_node("Pips") as HBoxContainer
	assert_int(pips.get_child_count()).is_greater_equal(4)
	assert_bool((pips.get_child(0) as TextureRect).visible).is_true()
	assert_object((pips.get_child(0) as TextureRect).texture).is_same(SystemDock.PIP_FILLED)
	assert_object((pips.get_child(1) as TextureRect).texture).is_same(SystemDock.PIP_EMPTY)
	assert_bool((pips.get_child(3) as TextureRect).visible).is_true()
	dock.set_ram(2, 3)
	assert_bool((pips.get_child(3) as TextureRect).visible).is_false()
	assert_object((pips.get_child(1) as TextureRect).texture).is_same(SystemDock.PIP_FILLED)


func test_sidebar_action_labels_match_and_badges_have_room() -> void:
	var pad := auto_free(load("res://src/ui/components/action_pad.tscn").instantiate()) as ActionPad
	add_child(pad)
	await get_tree().process_frame
	pad.set_state(1, 3, 1, false, 4, 2)
	assert_str(pad.run_button.text).is_equal(">> RUN            3/4")
	assert_str(pad.discard_button.text).is_equal("DISCARD           1/2")
	assert_object(pad.run_button.get_node_or_null("Count")).is_null()
	assert_object(pad.run_button.get_node(pad.run_button.focus_neighbor_bottom)).is_same(pad.discard_button)
	assert_object(pad.discard_button.get_node(pad.discard_button.focus_neighbor_top)).is_same(pad.run_button)
	for button: Button in [pad.run_button, pad.discard_button]:
		var font_size := button.get_theme_font_size("font_size")
		assert_int(font_size).is_greater_equal(10)
		assert_float(button.size.y).is_greater_equal(16.0)
		var title_width := button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		assert_float(title_width).is_less_equal(button.size.x - 4.0)


func test_begin_pay_scrape_rolls_back_when_present_hosted_fails() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as GameplayScreen
	add_child(screen)
	await get_tree().process_frame
	var level: LevelState = screen.sample["level"]
	var before := level.runs_left
	var win := screen.get_node("%InteractionWindow") as InteractionWindow
	var stub := Control.new()
	stub.custom_minimum_size = Vector2(48, 48)
	assert_bool(win.present("Busy", stub, true)).is_true()
	var after := screen.begin_pay_scrape()
	assert_int(after).is_equal(before)
	assert_int(level.runs_left).is_equal(before)
	assert_bool((screen.get_node("%Board") as HandBoard).interaction_locked).is_false()
	assert_bool((screen.get_node("%Actions") as ActionPad).run_button.disabled).is_false()
	win.dismiss()


func test_scrape_focus_explains_the_guard_without_selecting_it() -> void:
	var prompt := auto_free(load("res://src/ui/components/pay_scrape_prompt.tscn").instantiate()) as PayScrapePrompt
	prompt.auto_open = false
	add_child(prompt)
	prompt.bind_offer([{"name": "Leech", "details": "Lose 3 Creds."},
		{"name": "Black Ice", "details": "Remove the last scoring card until the next Server.\nPower -10%."}])
	var details := prompt.get_node("Slide/Details") as Label
	assert_str(details.text).contains("Leech")
	(prompt.get_node("Slide/Row2/Check") as CheckBox).grab_focus()
	await get_tree().process_frame
	assert_str(details.text).contains("Power -10%")
	assert_float(details.position.y + details.size.y).is_less_equal(202.0)
	assert_array(prompt.paid_rows()).is_empty()
