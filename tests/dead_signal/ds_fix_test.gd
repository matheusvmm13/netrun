extends DsTestBase
## Regressions from the code review.


func _screen(run: DsRun = null) -> DsGame:
	var game: DsGame = auto_free((load("res://src/dead_signal/dead_signal.tscn") as PackedScene).instantiate())
	add_child(game)
	game.legacy = true
	game.start_run(15)
	game.reduced_motion = true
	if run != null:
		game.run = run
	return game


func _draw_frame(game: DsGame) -> void:
	game.queue_redraw()
	await await_millis(60)


func _key(game: DsGame, code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	DsActions.key(game, event)


func _pad(game: DsGame, button: int) -> void:
	await _draw_frame(game)
	DsActions.joy(game, button)


## Walk the focus with the D-pad until it is on the wanted target.
func _focus(game: DsGame, id: String, arg: Variant = null) -> bool:
	var dirs := [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]
	for dir in dirs:
		for i in 16:
			await _pad(game, dir)
			if game.focus_id == id and (arg == null or game.focus_arg == arg):
				return true
	return false


func test_esc_keeps_ice_spoils() -> void:
	var run := toy_run([&"entry", &"ice"])
	var game := _screen(run)
	run.step(1)
	run.enc.target = 1
	run.play([run.enc.hand[0].uid])
	game._consume()
	_key(game, KEY_ESCAPE)
	game.cancel()
	assert_str(String(run.offer.get("kind", ""))).is_equal("spoils")
	await _draw_frame(game)
	assert_bool(await _focus(game, "leave")).is_true()
	await _pad(game, JOY_BUTTON_A)
	assert_bool(run.offer.is_empty()).is_true()


func test_travel_stops_before_a_breach() -> void:
	var run := toy_run([&"entry", &"relay", &"relay", &"ice"])
	for n in run.map.nodes:
		n.seen = true
	var game := _screen(run)
	DsActions.click_node(game, 3)
	DsActions.click_node(game, 3)
	for i in 30:
		game._process(0.2)
	assert_object(run.enc).is_null()
	assert_int(run.player).is_equal(2)
	assert_int(game.selected).is_equal(3)
	DsActions.click_node(game, 3)
	assert_object(run.enc).is_not_null()


func test_a_key_on_the_banner_only_dismisses_it() -> void:
	var game := _screen()
	game.banner = 3.0
	_key(game, KEY_X)
	assert_float(game.banner).is_equal(0.0)
	assert_int(game.run.trace).is_equal(0)


func test_the_move_into_a_firewall_keeps_the_shown_target() -> void:
	var run := toy_run([&"entry", &"firewall"])
	run.trace = 14
	var shown: int = run.encounter_info(1).target
	run.step(1)
	assert_int(run.enc.target).is_equal(shown)
	assert_int(run.trace).is_equal(15)


func test_reconnect_rebuilds_only_the_link_it_needs() -> void:
	var run := toy_run([&"entry", &"relay", &"relay", &"relay", &"relay", &"relay"])
	run.hunter_at = 5
	run.player = 2
	run.map.edges["0-1"].cut = true
	run.map.edges["4-5"].cut = true
	run.debug_trace(DsBalance.HUNTER_RECONNECT)
	assert_bool(run.map.edges["4-5"].cut).is_false()
	assert_bool(run.map.edges["0-1"].cut).is_true()


func test_gamepad_can_take_a_card_reward() -> void:
	var game := _screen()
	var run := game.run
	for i in run.map.nodes.size():
		if run.map.nodes[i].type == &"workshop":
			run.player = i
			break
	run.offer = {}
	run.open_site()
	await _draw_frame(game)
	assert_bool(await _focus(game, "choose", 1)).is_true() # remove a card
	await _pad(game, JOY_BUTTON_A)
	assert_str(String(game.overlay)).is_equal("pick_card")
	for dir in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN]:
		await _pad(game, dir)
	assert_str(game.focus_id).is_equal("pick_card")
	var uid: int = game.focus_arg
	await _pad(game, JOY_BUTTON_A)
	await _pad(game, JOY_BUTTON_A)
	assert_int(run.deck.size()).is_equal(51)
	assert_object(run.card_by_uid(uid)).is_null()
