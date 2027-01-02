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
