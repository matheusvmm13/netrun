extends GdUnitTestSuite
## The bottom hand is cropped by the viewport; hovering or focusing a card reveals it, and activating a card moves it
## between the selected row and the hand. These tests drive the real gameplay screen scene.

const SCREEN := "res://src/ui/screens/gameplay_screen.tscn"

var _motion_was := false


func before() -> void:
	_motion_was = Juice.reduced_motion
	Juice.reduced_motion = true


func after() -> void:
	Juice.reduced_motion = _motion_was


func _open() -> GameplayScreen:
	var screen := auto_free(load(SCREEN).instantiate()) as GameplayScreen
	add_child(screen)
	await get_tree().process_frame
	return screen


func _card(screen: Control, n: int) -> CardView:
	return screen.get_node("%Board").get_node("Cards/Card%d" % n) as CardView


func _tip(screen: Control, n: int) -> TipSource:
	return screen.get_node("%Board").get_node("Cards/Card%d/Tip" % n) as TipSource


func _click(tip: TipSource) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	tip._gui_input(click)


func _accept(tip: TipSource) -> void:
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	tip._gui_input(accept)


func _hand_text(screen: Control) -> String:
	# Player-facing combo stamp lives on the terminal; banner stays for tier unit tests.
	var combo := (screen.get_node("%TerminalTarget/Combo") as Label).text
	if combo == "—":
		return "No Script"
	return combo.capitalize() if combo != combo.to_lower() else combo


func test_the_screen_opens_with_the_sample_selection_in_the_selected_row() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	assert_array(board.selected_uids()).is_equal([2, 3, 5, 6, 7])
	assert_int(board.hand_cards().size()).is_equal(3)
	for card in board.selected_cards():
		assert_float(card.position.y).is_equal(HandBoard.SELECT_Y)
	for card in board.hand_cards():
		assert_float(card.position.y).is_greater_equal(HandBoard.HAND_REST_Y)
	assert_int(board.selected_cards().size()).is_equal(5)


func test_every_card_is_in_exactly_one_row_with_a_unique_slot() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var seen := {}
	for n in range(1, 9):
		var card := _card(screen, n)
		assert_bool(board.is_selected(card) != (card in board.hand_cards())).is_true()
		var pos := board.rest_position(card)
		assert_bool(seen.has(pos)).override_failure_message("two cards share %s" % pos).is_false()
		seen[pos] = true
	assert_int(board.cards().size()).is_equal(8)
	assert_int(board.selected_cards().size() + board.hand_cards().size()).is_equal(8)


func test_click_and_accept_move_a_card_between_the_rows_without_duplicating_it() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	_click(_tip(screen, 8))
	assert_bool(board.is_selected(_card(screen, 8))).is_false()
	assert_array(board.selected_uids()).is_equal([2, 3, 5, 6, 7])
	_accept(_tip(screen, 7))
	assert_bool(board.is_selected(_card(screen, 7))).is_false()
	assert_array(board.selected_uids()).is_equal([2, 3, 5, 6])
	assert_int(board.hand_cards().size()).is_equal(4)
	assert_int(board.cards().size()).is_equal(8)
	assert_vector(board.rest_position(_card(screen, 7))).is_equal(board.rest_position(board.hand_cards()[board.hand_cards().find(_card(screen, 7))]))
	_accept(_tip(screen, 7))
	assert_bool(board.is_selected(_card(screen, 7))).is_true()
	assert_array(board.selected_uids()).is_equal([2, 3, 5, 6, 7])


func test_a_mouse_click_does_not_leave_the_card_pinned_open_by_focus() -> void:
	var screen := await _open()
	var tip := _tip(screen, 1)
	tip.grab_focus()
	_click(tip)
	assert_bool(tip.has_focus()).is_false()
	tip.grab_focus()
	_accept(tip)
	assert_bool(tip.has_focus()).is_true()


func test_a_deselected_card_returns_to_its_place_in_the_hand_order() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	_click(_tip(screen, 3))
	var hand_uids: Array[int] = []
	for card in board.hand_cards():
		hand_uids.append(board.uid_of(card))
	assert_array(hand_uids).is_equal([1, 3, 4, 8])
	var xs: Array[float] = []
	for card in board.hand_cards():
		xs.append(board.rest_position(card).x)
	assert_bool(xs[0] < xs[1] and xs[1] < xs[2] and xs[2] < xs[3]).is_true()


func test_the_selected_row_holds_at_most_five_cards() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var rejected: Array[CardView] = []
	board.selection_rejected.connect(func(card: CardView): rejected.append(card))
	_click(_tip(screen, 1))
	assert_array(board.selected_uids()).is_equal([2, 3, 5, 6, 7])
	assert_int(rejected.size()).is_equal(1)
	assert_object(rejected[0]).is_same(_card(screen, 1))
	assert_bool(board.is_selected(_card(screen, 1))).is_false()
	_click(_tip(screen, 2))
	_click(_tip(screen, 1))
	assert_array(board.selected_uids()).is_equal([1, 3, 5, 6, 7])
	assert_int(HandBoard.MAX_SELECTED).is_equal(LevelTable.MAX_PLAY_CARDS)


func test_pointer_hover_reveals_a_hand_card_and_leaving_returns_it() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var card := _card(screen, 1)
	var rest := board.rest_position(card)
	var rack := board.get_node("CartridgeRack") as TextureRect
	assert_float(rest.y + HandBoard.CARD_SIZE.y * 0.5).is_equal(rack.position.y)
	assert_float(rack.get_global_rect().end.y).is_equal(float(CombatLayout.CANVAS.y))
	assert_float(rack.size.y).is_equal(float(CombatLayout.RACK_HEIGHT))
	_tip(screen, 1).mouse_entered.emit()
	assert_float(card.position.y).is_equal(rest.y - HandBoard.PEEK_RAISE)
	assert_int(card.z_index).is_equal(HandBoard.Z_PEEK)
	assert_float(card.position.y + board.position.y).override_failure_message("a revealed card stays on screen").is_greater_equal(0.0)
	assert_float(card.position.y + board.position.y + HandBoard.CARD_SIZE.y).is_less_equal(float(CombatLayout.CANVAS.y))
	_tip(screen, 1).mouse_exited.emit()
	assert_vector(card.position).is_equal(rest)
	assert_int(card.z_index).is_equal(HandBoard.Z_HAND)


func test_keyboard_focus_reveals_and_releases_a_hand_card() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var card := _card(screen, 4)
	var rest := board.rest_position(card)
	_tip(screen, 4).grab_focus()
	assert_float(card.position.y).is_equal(rest.y - HandBoard.PEEK_RAISE)
	_tip(screen, 8).grab_focus()
	assert_vector(card.position).is_equal(rest)
	assert_float(_card(screen, 8).position.y).is_equal(board.rest_position(_card(screen, 8)).y - HandBoard.PEEK_RAISE)
	_tip(screen, 8).release_focus()
	assert_vector(_card(screen, 8).position).is_equal(board.rest_position(_card(screen, 8)))


func test_a_selected_card_is_not_raised_when_hovered() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var card := _card(screen, 2)
	_tip(screen, 2).mouse_entered.emit()
	assert_vector(card.position).is_equal(board.rest_position(card))
	assert_int(card.z_index).is_equal(HandBoard.Z_SELECTED)


func test_arrow_keys_stay_in_a_row_and_up_and_down_switch_rows() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var hand := board.hand_cards()
	var first := board.tip_of(hand[0])
	assert_object(first.get_node(first.focus_neighbor_left)).is_same(first)
	assert_object(first.get_node(first.focus_neighbor_right)).is_same(board.tip_of(hand[1]))
	var up := first.get_node(first.focus_neighbor_top) as Control
	assert_bool(board.selected_cards().any(func(c: CardView): return board.tip_of(c) == up)).is_true()
	var picked := board.selected_cards()
	var down := picked[0].get_node("Tip").get_node((picked[0].get_node("Tip") as Control).focus_neighbor_bottom) as Control
	assert_bool(hand.any(func(c: CardView): return board.tip_of(c) == down)).is_true()


func test_tab_visits_every_source_once_in_a_closed_chain() -> void:
	var screen := await _open()
	var start := _tip(screen, 1)
	var visited := {}
	var current: Control = start
	for i in 40:
		assert_bool(visited.has(current)).override_failure_message("chain revisits %s early" % current.get_path()).is_false()
		visited[current] = true
		current = current.get_node(current.focus_next) as Control
		if current == start:
			break
	assert_object(current).is_same(start)
	var sources := screen.find_children("Tip", "TipSource", true, false)
	assert_int(visited.size()).is_greater_equal(sources.size())
	var board := screen.get_node("%Board") as HandBoard
	var chain := board.focus_chain()
	assert_object(chain[0]).is_same(board.tip_of(board.hand_cards()[0]))
	assert_object(chain[board.hand_cards().size()]).is_same(board.tip_of(board.selected_cards()[0]))


func test_run_and_discard_follow_the_selection() -> void:
	var screen := await _open()
	var pad := screen.get_node("%Actions") as ActionPad
	assert_bool(pad.run_button.disabled).is_false()
	assert_bool(pad.discard_button.disabled).is_false()
	(screen.get_node("%Board") as HandBoard).clear_selection()
	assert_bool(pad.run_button.disabled).is_true()
	assert_bool(pad.discard_button.disabled).is_true()
	_click(_tip(screen, 2))
	assert_bool(pad.run_button.disabled).is_false()


func test_action_badges_follow_remaining_uses() -> void:
	var screen := await _open()
	var pad := screen.get_node("%Actions") as ActionPad
	assert_str(pad.run_button.text).is_equal(">> RUN 3/4")
	assert_str(pad.discard_button.text).is_equal("DISCARD 1/2")
	pad.set_state(1, 1, 0, false, 4, 2)
	assert_str(pad.run_button.text).is_equal(">> RUN 1/4")
	assert_str(pad.discard_button.text).is_equal("DISCARD 0/2")
	assert_bool(pad.discard_button.disabled).is_true()


func test_selected_frames_and_empty_slots_track_the_two_rows() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([1, 3] as Array[int])
	for card in board.cards():
		assert_bool(card.selected).is_equal(board.is_selected(card))
	for i in HandBoard.MAX_SELECTED:
		var slot := board.get_node("Slots").get_child(i) as Control
		assert_bool(slot.visible).is_equal(i >= 2)
		if i < 2:
			assert_float(board.rest_position(board.selected_cards()[i]).x).is_equal(slot.position.x)


func test_the_selected_row_shows_no_n_of_five_counter_at_any_count() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	assert_object(board.get_node_or_null("Count")).is_null()
	assert_object(board.get_node_or_null("CountTab")).is_null()
	var counter := RegEx.create_from_string("^\\d+\\s*/\\s*\\d+$")
	for n in [5, 2, 0]:
		var picks: Array[int] = []
		for i in n:
			picks.append(i)
		board.set_selection(picks)
		await get_tree().process_frame
		assert_int(board.selected_cards().size()).is_equal(n)
		var labels := board.find_children("*", "Label", true, false)
		labels.append_array(screen.get_node("%HandName").find_children("*", "Label", true, false))
		for label in labels:
			var text := (label as Label).text
			assert_object(counter.search(text)).override_failure_message("counter-like label '%s' at %d selected" % [text, n]).is_null()
	board.set_selection([0, 1, 2, 3, 4] as Array[int])
	var rejected: Array[CardView] = []
	board.selection_rejected.connect(func(card: CardView): rejected.append(card))
	board.toggle(board.hand_cards()[0])
	assert_int(rejected.size()).is_equal(1)
	assert_int(board.selected_cards().size()).is_equal(HandBoard.MAX_SELECTED)


func test_the_hand_name_previews_the_selection_with_the_engine() -> void:
	var screen := await _open()
	assert_str(_hand_text(screen)).is_equal("Flush")
	var combo := screen.get_node("%TerminalTarget/Combo") as Label
	assert_str(combo.theme_type_variation).is_equal("HandSolid")
	_click(_tip(screen, 7))
	assert_str(combo.theme_type_variation).is_equal("HandWeak")
	assert_str(_hand_text(screen)).is_equal("High Card")
	(screen.get_node("%Board") as HandBoard).clear_selection()
	assert_str(_hand_text(screen)).is_equal("No Script")


func test_tab_with_nothing_focused_starts_on_the_hand_and_shift_tab_on_the_last_stop() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var tab := InputEventAction.new()
	tab.action = &"ui_focus_next"
	tab.pressed = true
	screen._input(tab)
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_same(board.tip_of(board.hand_cards()[0]))
	screen.get_viewport().gui_release_focus()
	var back := InputEventAction.new()
	back.action = &"ui_focus_prev"
	back.pressed = true
	screen._input(back)
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_not_null()
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_not_same(board.tip_of(board.hand_cards()[0]))


func test_card_uids_stay_stable_after_a_run_removes_selected_cards() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var kept := board.hand_cards().duplicate()
	var before: Array[int] = []
	for card in kept:
		before.append(board.uid_of(card))
	await screen.resolve_run()
	assert_int(board.cards().size()).is_equal(LevelTable.HAND_SIZE)
	var after: Array[int] = []
	for card in board.cards():
		after.append(board.uid_of(card))
	for uid in before:
		assert_bool(after.has(uid)).is_true()
	assert_array(before).is_equal([1, 4, 8] as Array[int])


func test_run_redraws_to_hand_size_and_updates_draw_dock() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var level: LevelState = screen.sample["level"]
	var deck := screen.get_node("%DrawDock/Deck/Count") as Label
	var discard := screen.get_node("%DrawDock/Discard/Count") as Label
	assert_str(deck.text).is_equal("[ 27 ]")
	assert_str(discard.text).is_equal("[ 5 ]")
	assert_int(board.cards().size()).is_equal(8)
	await screen.resolve_run()
	assert_int(board.cards().size()).is_equal(LevelTable.HAND_SIZE)
	assert_int(level.hand.size()).is_equal(LevelTable.HAND_SIZE)
	assert_int(level.draw_pile.size()).is_equal(22)
	assert_int(level.discard_pile.size()).is_equal(10)
	assert_str(deck.text).is_equal("[ 22 ]")
	assert_str(discard.text).is_equal("[ 10 ]")
	assert_int(board.selected_cards().size()).is_equal(0)


func test_refill_reshuffles_discard_when_the_draw_pile_is_empty() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	var level: LevelState = screen.sample["level"]
	var deck := screen.get_node("%DrawDock/Deck/Count") as Label
	var discard := screen.get_node("%DrawDock/Discard/Count") as Label
	level.draw_pile.clear()
	screen._refresh_draw_dock()
	assert_str(deck.text).is_equal("[ 0 ]")
	assert_int(level.discard_pile.size()).is_equal(5)
	board.set_selection([0, 1] as Array[int])
	await screen.resolve_run()
	assert_int(board.cards().size()).is_equal(LevelTable.HAND_SIZE)
	assert_int(level.hand.size()).is_equal(LevelTable.HAND_SIZE)
	# Spent 2 into discard (was 5), then reshuffled all 7 and drew 2 → draw 5, discard 0.
	assert_int(level.draw_pile.size()).is_equal(5)
	assert_int(level.discard_pile.size()).is_equal(0)
	assert_str(deck.text).is_equal("[ 5 ]")
	assert_str(discard.text).is_equal("[ 0 ]")


func test_sort_keeps_selected_script_order() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as GameplayScreen
	add_child(screen)
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([0, 2, 4])
	var before := board.selected_uids()
	board.sort_hand(false)
	assert_array(board.selected_uids()).is_equal(before)
	board.sort_hand(true)
	assert_array(board.selected_uids()).is_equal(before)


func test_sort_shortcut_alternates_and_keeps_the_rig_order() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([0, 3])
	var selected := board.selected_uids()
	var key := InputEventKey.new()
	key.keycode = KEY_S
	key.pressed = true
	for by_protocol in [false, true]:
		screen._input(key)
		var prev := -1
		for view in board.hand_cards():
			var card: CardInstance = view.to_instance(0)
			var value := card.suit * 16 + card.rank if by_protocol else card.rank * 4 + card.suit
			assert_int(value).is_greater_equal(prev)
			prev = value
		assert_array(board.selected_uids()).is_equal(selected)


func test_rig_meter_tracks_preview_and_clears_with_the_hand() -> void:
	var screen := await _open()
	var board := screen.get_node("%Board") as HandBoard
	board.set_selection([0, 2])
	assert_int(board.signal_cells).is_greater(0)
	board.clear_selection()
	assert_int(board.signal_cells).is_equal(0)
	var comp := RunComputation.new()
	for i in 5:
		comp.hand_score = [1, 25, 60, 100, 150][i]
		var tier := TerminalTarget.signal_tier(comp, 100)
		assert_int(tier).is_equal(i + 1)
		board.set_signal_strength(tier)
		assert_int(board.signal_cells).is_equal([5, 13, 20, 25, 30][i])


func test_side_dock_fits_four_daemons_clear_of_the_rig() -> void:
	var screen := await _open()
	var dock := screen.get_node("%SystemDock") as SystemDock
	dock.bind_programs([&"crowbar", &"ghost_protocol"], 4)
	assert_bool(dock.get_global_rect().intersects(screen.get_node("%Board").get_global_rect())).is_false()
	for i in 4:
		var slot := dock.get_node("DaemonSlot%d" % (i + 1)) as Control
		assert_bool(slot.visible).is_true()
		assert_bool(dock.get_global_rect().encloses(slot.get_global_rect().grow(5))).is_true()
