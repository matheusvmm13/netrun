extends DsTestBase
## Drives the real screen: draws it, then clicks the targets it registered.


func _screen() -> DsGame:
	var game: DsGame = auto_free((load("res://src/dead_signal/dead_signal.tscn") as PackedScene).instantiate())
	add_child(game)
	game.legacy = true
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


func _stand_on(game: DsGame, type: StringName) -> void:
	var run := game.run
	run.offer = {}
	for i in run.map.nodes.size():
		if run.map.nodes[i].type == type:
			run.map.nodes[i].seen = true
			run.player = i
			run.open_site()
			return


func test_market_purchase_and_copy_through_the_panel() -> void:
	var game := _screen()
	game.run.credits = 30
	_stand_on(game, &"market")
	assert_bool(await _click(game, "choose", 0)).is_true()
	assert_int(game.run.daemons.size()).is_equal(1)
	assert_bool(await _click(game, "choose", 4)).is_true() # copy a card
	var uid: int = game.run.deck[12].uid
	assert_bool(await _click(game, "pick_card", uid)).is_true()
	assert_bool(await _click(game, "pick_card", uid)).is_true()
	assert_int(game.run.deck.size()).is_equal(53)
	assert_bool(await _click(game, "leave")).is_true()
	assert_bool(game.run.offer.is_empty()).is_true()


func test_workshop_removal_and_full_slot_replacement() -> void:
	var game := _screen()
	_stand_on(game, &"workshop")
	assert_bool(await _click(game, "choose", 1)).is_true()
	var uid: int = game.run.deck[0].uid
	await _click(game, "pick_card", uid)
	await _click(game, "pick_card", uid)
	assert_int(game.run.deck.size()).is_equal(51)
	game.run.daemons.assign(DsDaemons.ids().slice(0, 6))
	_stand_on(game, &"vault")
	var wanted: StringName = game.run.offer.options[0].id
	assert_bool(await _click(game, "choose", 0)).is_true()
	assert_bool(await _click(game, "pick_slot", 3)).is_true()
	assert_str(String(game.run.daemons[3])).is_equal(String(wanted))


func test_safehouse_and_every_overlay_draw() -> void:
	var game := _screen()
	game.run.integrity = 3
	_stand_on(game, &"safehouse")
	assert_bool(await _click(game, "choose", 0)).is_true()
	assert_int(game.run.integrity).is_equal(3 + DsBalance.SAFEHOUSE_HEAL)
	for overlay in [&"help", &"deck", &"debug", &""]:
		game.overlay = overlay
		await _draw_frame(game)
		assert_array(game.ui.hits).is_not_empty()


func test_a_breach_can_be_played_by_clicking() -> void:
	var game := _screen()
	game.reduced_motion = true
	game.act(game.run.debug_encounter)
	game.run.enc.target = 1
	await _draw_frame(game)
	var uid: int = game.hand_sorted()[0].uid
	assert_bool(await _click(game, "card", uid)).is_true()
	assert_bool(await _click(game, "execute")).is_true()
	game.finish_playback()
	assert_str(String(game.screen)).is_equal("net")
	assert_int(game.run.stats.wins).is_equal(1)
