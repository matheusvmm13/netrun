extends DsTestBase
## Drives the Protocol Combat screens through the targets they register.


func _screen() -> DsGame:
	var game: DsGame = auto_free((load("res://src/dead_signal/dead_signal.tscn") as PackedScene).instantiate())
	add_child(game)
	game.legacy = false
	game.preset = &"tactical"
	game.sync_variant = &"direct"
	game.taught = true
	game.start_run(15)
	return game


func _draw_frame(game: DsGame) -> void:
	game.queue_redraw()
	await await_millis(60)


func _click(game: DsGame, id: String, arg: Variant = null) -> bool:
	await _draw_frame(game)
	for hit in game.ui.hits:
		if hit.id == id and (arg == null or hit.arg == arg):
			game._press(hit)
			return true
	return false


func _key(game: DsGame, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	DsActions.key(game, event)


func test_select_reorder_clear_and_execute() -> void:
	var game := _screen()
	game.reduced_motion = true
	game.act(game.run.debug_encounter)
	var run := game.run as DsProtocolRun
	run.enc.target = 9999
	var a: int = game.hand_sorted()[0].uid
	var b: int = game.hand_sorted()[1].uid
	assert_bool(await _click(game, "card", a)).is_true()
	assert_bool(await _click(game, "card", b)).is_true()
	assert_bool(await _click(game, "reg_left", 1)).is_true()
	assert_array(game.chosen).is_equal([b, a])
	assert_bool(await _click(game, "clear")).is_true()
	assert_array(game.chosen).is_empty()
	_key(game, KEY_1)
	_key(game, KEY_2)
	var expected: int = run.preview(game.chosen).total
	_key(game, KEY_ENTER)
	game.finish_playback()
	assert_int(run.enc.score).is_equal(expected)
	assert_int(run.enc.bandwidth).is_equal(6)


func test_discard_sort_and_deck_overlay() -> void:
	var game := _screen()
	game.act(game.run.debug_encounter)
	_key(game, KEY_1)
	_key(game, KEY_X)
	assert_int(game.run.enc.discards).is_equal(1)
	_key(game, KEY_T)
	var suits: Array = game.hand_sorted().map(func(c): return c.suit)
	var sorted := suits.duplicate()
	sorted.sort()
	assert_array(suits).is_equal(sorted)
	_key(game, KEY_TAB)
	await _draw_frame(game)
	assert_str(String(game.overlay)).is_equal("deck")
	_key(game, KEY_ESCAPE)
	assert_str(String(game.overlay)).is_empty()


func test_workshop_converts_a_card() -> void:
	var game := _screen()
	var run := game.run as DsProtocolRun
	run.offer = {}
	for i in run.map.nodes.size():
		if run.map.nodes[i].type == &"workshop":
			run.player = i
			run.open_site()
	assert_int(run.offer.options.size()).is_equal(4)
	assert_bool(await _click(game, "choose", 3)).is_true()
	var card: CardInstance = run.deck[0]
	assert_bool(await _click(game, "pick_card", card.uid)).is_true()
	assert_bool(await _click(game, "pick_suit", 2)).is_true()
	assert_int(card.suit).is_equal(2)


func test_tutorial_opens_once_and_can_be_skipped() -> void:
	var game := _screen()
	game.taught = false
	game.tips = true
	game.act(game.run.debug_encounter)
	assert_str(String(game.overlay)).is_equal("tutorial")
	for page in 3:
		assert_bool(await _click(game, "tut", 1)).is_true()
	assert_bool(await _click(game, "tut_card", 0)).is_true()
	assert_bool(await _click(game, "tut", 0)).is_true()
	assert_str(String(game.overlay)).is_empty()
	assert_bool(game.taught).is_true()


func test_combat_lab_practice_returns_to_the_lab_and_the_title() -> void:
	var game := _screen()
	game.screen = &"title"
	game.run = null
	assert_bool(await _click(game, "lab", ["open"])).is_true()
	for preset in DsLab.PRESETS.size():
		assert_bool(await _click(game, "lab", ["preset"])).is_true()
		game.reduced_motion = true
		assert_bool(await _click(game, "lab", ["practice"])).is_true()
		assert_str(String(game.screen)).is_equal("breach")
		game.run.enc.target = 1
		assert_bool(await _click(game, "card", game.hand_sorted()[0].uid)).is_true()
		assert_bool(await _click(game, "execute")).is_true()
		game.finish_playback()
		assert_str(String(game.screen)).is_equal("lab")
	assert_bool(await _click(game, "lab", ["hand"])).is_true()
	assert_bool(await _click(game, "lab_card", [7, 0])).is_true()
	assert_bool(await _click(game, "lab_card", [7, 0])).is_true()
	game.overlay = &""
	assert_bool(await _click(game, "lab", ["practice"])).is_true()
	assert_int(game.run.enc.hand.filter(func(c): return c.rank == 7 and c.suit == 0).size()).is_greater_equal(2)
	assert_bool(await _click(game, "lab", ["leave"])).is_true()
	assert_str(String(game.screen)).is_equal("title")


func test_legacy_mode_is_one_switch_away() -> void:
	var game := _screen()
	game.screen = &"title"
	game.run = null
	assert_bool(await _click(game, "legacy")).is_true()
	assert_bool(await _click(game, "start")).is_true()
	assert_bool(game.proto()).is_false()
	assert_int(game.run.deck.size()).is_equal(52)
	game.legacy = false
	game.save_settings()


## One whole run through the screen: the bot decides, every action goes through a registered target.
func test_a_whole_run_can_be_played_through_the_screen() -> void:
	var game := _screen()
	game.reduced_motion = true
	game.tips = false
	var bot := DsProtocolBot.new()
	var run := game.run as DsProtocolRun
	var seen := {"breach": 0, "panel": 0, "discard": 0, "move": 0}
	for turn in 600:
		if run.over:
			break
		game.banner = 0.0
		if run.enc != null:
			var all := bot.options(run)
			var pick := bot.choose_play(run, all)
			if run.enc.discards > 0 and pick.total < run.enc.target - run.enc.score and seen.discard == 0:
				assert_bool(await _click(game, "card", run.enc.hand[0].uid)).is_true()
				assert_bool(await _click(game, "discard")).is_true()
				seen.discard += 1
				continue
			for card in pick.cards:
				assert_bool(await _click(game, "card", card.uid)).is_true()
			assert_bool(await _click(game, "execute")).is_true()
			game.finish_playback()
			seen.breach += 1
		elif not run.offer.is_empty():
			# Take the first thing on offer that needs no card, else leave.
			var took := false
			for i in run.offer.options.size():
				if run.offer.options[i].kind in [&"daemon", &"credits", &"hardware", &"card", &"heal"] and run.choice_block(i) == "" \
						and run.daemons.size() < DsBalance.SLOTS and run.hardware.size() < DsBalance.HARDWARE_SLOTS:
					took = await _click(game, "choose", i)
					break
			if not took and not run.offer.is_empty():
				assert_bool(await _click(game, "leave")).is_true()
			game.overlay = &""
			seen.panel += 1
		else:
			var to := bot.goal(run)
			var path := run.map.path(run.player, to) if to >= 0 else []
			if path.is_empty():
				run.debug_trace(1)
				game._consume()
				continue
			# First click selects, the second moves.
			if not await _click(game, "node", path[0]):
				run.step(path[0])
				game._consume()
			elif run.player != path[0] and run.enc == null:
				assert_bool(await _click(game, "node", path[0])).is_true()
			seen.move += 1
	assert_bool(run.over).is_true()
	assert_str(String(game.screen)).is_equal("end")
	assert_int(seen.breach).is_greater(2)
	assert_int(seen.panel).is_greater(0)
	assert_int(seen.move).is_greater(10)
	assert_bool(await _click(game, "replay")).is_true()
	assert_int(game.run.deck.size()).is_equal(27)
	assert_int(game.run.trace).is_equal(0)


func _card(uid: int, value: int, protocol: int) -> CardInstance:
	return CardInstance.make(uid, value, protocol, &"")


func test_combinations_are_named_with_the_cards_that_form_them() -> void:
	var pair := DsTerminal.combos(DsProtocol.score([_card(1, 7, 0), _card(2, 5, 1), _card(3, 7, 2)]))
	assert_int(pair.size()).is_equal(1)
	assert_str(pair[0].label).is_equal("PAIR OF 7S")
	assert_array(pair[0].indices).is_equal([0, 2])
	var synced := DsTerminal.combos(DsProtocol.score([_card(1, 3, 0), _card(2, 5, 0), _card(3, 8, 0)]))
	assert_int(synced.size()).is_equal(1)
	assert_str(synced[0].label).is_equal("3 FORCE IN SYNC")
	assert_array(DsTerminal.combos({})).is_empty()


func test_hand_hints_say_what_a_card_would_build() -> void:
	var picked := [_card(1, 7, 0)]
	assert_str(DsTerminal.hint(_card(2, 7, 1), picked)).is_equal("rep")
	assert_str(DsTerminal.hint(_card(3, 2, 0), picked)).is_equal("sync")
	assert_str(DsTerminal.hint(_card(4, 7, 0), picked)).is_equal("both")
	assert_str(DsTerminal.hint(_card(5, 2, 1), picked)).is_equal("")
	assert_str(DsTerminal.hint(_card(6, 7, 1), [])).is_equal("")


func test_playback_calls_out_every_step_then_ends() -> void:
	var game := _screen()
	game.reduced_motion = false
	game.act(game.run.debug_encounter)
	var run := game.run as DsProtocolRun
	run.enc.target = 9999
	game.chosen.assign([game.hand_sorted()[0].uid, game.hand_sorted()[1].uid])
	game.execute()
	var steps: int = game.playback.result.steps.size()
	var seen := {}
	for i in 400:
		if game.playback.is_empty():
			break
		seen[game.playback.beat] = true
		game.queue_redraw()
		game._process(0.05)
		await await_millis(1)
	assert_bool(game.playback.is_empty()).is_true()
	assert_int(seen.size()).is_equal(steps + 1)


func test_a_finger_tap_leaves_nothing_hovering() -> void:
	var game := _screen()
	game.act(game.run.debug_encounter)
	await _draw_frame(game)
	var card: Dictionary = game.ui.hits.filter(func(h): return h.id == "card")[0]
	for pressed in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.device = InputEvent.DEVICE_ID_EMULATION
		tap.position = (card.rect as Rect2).get_center()
		tap.pressed = pressed
		game._gui_input(tap)
	assert_array(game.chosen).is_equal([card.arg])
	assert_int(game.hovered_card()).is_equal(-1)
