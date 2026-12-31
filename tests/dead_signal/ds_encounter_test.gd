extends DsTestBase
## Breach transitions, failure, rewards, deck changes and run endings.

const PAIRS := "KS KH 2D 3C 4S 5H 7D 9C"
const STRONG := "5H 6H 7H 8H 9H 2D 3C 4S"


func _at_wall(daemons: Array = []) -> DsRun:
	var run := toy_run([&"entry", &"firewall", &"relay"])
	run.daemons.assign(daemons)
	assert_str(run.step(1)).is_empty()
	return run


func _play_five(run: DsRun, spec: String) -> Dictionary:
	var uids := deal(run, spec)
	return run.play(uids.slice(0, 5))


func _miss(run: DsRun) -> void:
	while run.enc != null:
		run.play(deal(run, "2S 3D 5C 7H 9S JD KC 4H").slice(0, 1))


func test_win_moves_you_in_pays_and_each_hand_costs_trace() -> void:
	var run := _at_wall()
	assert_int(run.player).is_equal(0)
	var credits := run.credits
	assert_str(String(_play_five(run, STRONG).outcome)).is_equal("win")
	assert_int(run.player).is_equal(1)
	assert_int(run.trace).is_equal(2)
	assert_int(run.credits).is_equal(credits + 5)
	assert_bool(run.map.nodes[1].done).is_true()


func test_failure_keeps_you_out_and_costs_integrity() -> void:
	var run := _at_wall()
	_miss(run)
	assert_int(run.player).is_equal(0)
	assert_int(run.integrity).is_equal(DsBalance.INTEGRITY - 2)
	assert_bool(run.map.blocks(1)).is_true()
	assert_bool(run.busy()).is_false()


func test_sandbox_absorbs_the_first_failure_only() -> void:
	var run := _at_wall([&"sandbox"])
	_miss(run)
	assert_int(run.integrity).is_equal(DsBalance.INTEGRITY)
	run.step(1)
	_miss(run)
	assert_int(run.integrity).is_equal(DsBalance.INTEGRITY - 2)


func test_zero_integrity_ends_the_run() -> void:
	var run := _at_wall()
	run.integrity = 2
	_miss(run)
	assert_bool(run.over).is_true()
	assert_bool(run.won).is_false()


func test_judge_decides_the_run() -> void:
	for win in [true, false]:
		var run := toy_run([&"entry", &"relay"])
		run.hunter_at = 1
		run.step(1)
		assert_str(String(run.enc.kind)).is_equal("hunter")
		if win:
			run.enc.target = 10
			_play_five(run, STRONG)
		else:
			_miss(run)
		assert_bool(run.over).is_true()
		assert_bool(run.won).is_equal(win)


func test_overflow_carries_a_capped_share() -> void:
	var run := _at_wall([&"overflow"])
	var result := _play_five(run, STRONG)
	assert_int(run.overflow).is_equal(mini(150, int((result.total - 180) * 0.25)))
	run.map.nodes[2].type = &"firewall"
	var carried := run.overflow
	run.step(2)
	assert_int(run.enc.score).is_equal(carried)


func test_worm_reveals_a_link_after_a_straight() -> void:
	var run := _at_wall([&"worm"])
	run.map.add_node(&"relay", Vector2i(0, 1), Vector2i(2, 6))
	run.map.add_edge(0, 3, true)
	_play_five(run, "5S 6H 7D 8C 9S 2D 3C 4S")
	assert_bool(run.map.has_link(0, 3)).is_true()


func test_trojan_plants_one_cache_after_a_flush() -> void:
	var run := _at_wall([&"trojan"])
	_play_five(run, "2H 5H 7H 9H KH 2D 3C 4S")
	assert_int(run.map.nodes.filter(func(n): return n.type == &"cache").size()).is_equal(1)
	assert_bool(run.trojan_used).is_true()


func test_ghost_protocol_refunds_trace_on_three_clubs() -> void:
	var run := _at_wall([&"protocol"])
	run.trace = 10
	_play_five(run, "2C 5C 7C 9C KC 2D 3H 4S")
	assert_int(run.trace).is_equal(10 + 1 - DsBalance.PROTOCOL_REFUND)


func test_discard_refills_and_runs_out() -> void:
	var run := _at_wall()
	for i in 2:
		assert_str(run.discard([run.enc.hand[0].uid])).is_empty()
		assert_int(run.enc.hand.size()).is_equal(8)
	assert_str(run.discard([run.enc.hand[0].uid])).is_not_empty()
	assert_int(run.trace).is_equal(1)


func test_deck_changes_persist_into_later_breaches() -> void:
	var run := toy_run([&"workshop", &"firewall"])
	run.open_site()
	var card: CardInstance = run.deck[0]
	assert_str(run.choose(1, card.uid)).is_empty()
	assert_int(run.deck.size()).is_equal(51)
	assert_bool(run.map.nodes[0].done).is_true()
	assert_str(run.open_site()).is_not_empty()
	run.step(1)
	assert_int(run.enc.draw.size() + run.enc.hand.size()).is_equal(51)


func test_each_card_operation() -> void:
	var run := toy_run([&"workshop"])
	var card: CardInstance = run.deck[5]
	run.open_site()
	assert_str(run.choose(0, card.uid)).is_empty()
	assert_bool(DsCard.boosted(card)).is_true()
	run.map.nodes[0].done = false
	run.open_site()
	assert_str(run.choose(2, card.uid)).is_empty()
	assert_int(run.deck.size()).is_equal(53)
	assert_bool(DsCard.boosted(run.deck[52])).is_true()
	assert_int(run.deck[52].uid).is_not_equal(card.uid)
	run.offer = {"kind": &"market", "node": 0, "title": "M", "options": [{"kind": &"suit", "price": 3, "sold": false}]}
	assert_str(run.choose(0, card.uid, card.suit)).is_not_empty()
	assert_str(run.choose(0, card.uid, 3)).is_empty()
	assert_int(card.suit).is_equal(3)
	assert_int(run.credits).is_equal(0)


func test_market_and_full_slots() -> void:
	var run := toy_run([&"market"])
	run.daemons.assign(DsDaemons.ids().slice(0, 6))
	run.credits = 20
	run.open_site()
	var item: Dictionary = run.offer.options[0]
	assert_str(run.choose(0)).contains("replace")
	assert_str(run.choose(0, 2)).is_empty()
	assert_str(String(run.daemons[2])).is_equal(String(item.id))
	assert_int(run.daemons.size()).is_equal(6)
	assert_int(run.credits).is_equal(20 - item.price)
	assert_str(run.choice_block(0)).contains("Sold")


func test_cache_offers_three_and_keeps_them() -> void:
	var run := DsRun.new(15)
	var id := -1
	for i in run.map.nodes.size():
		if run.map.nodes[i].type == &"cache":
			id = i
	run.player = id
	run.open_site()
	assert_int(run.offer.options.size()).is_equal(3)
	var first := str(run.offer.options)
	run.close_offer()
	run.open_site()
	assert_str(str(run.offer.options)).is_equal(first)


func test_replaying_a_seed_repeats_the_run() -> void:
	var bot := DsBot.new()
	bot.max_actions = 40
	var a := DsRun.new(77)
	var b := DsRun.new(77)
	bot.play_run(a)
	bot.play_run(b)
	assert_str(a.map.signature()).is_equal(b.map.signature())
	assert_int(a.trace).is_equal(b.trace)
	assert_str(str(a.daemons)).is_equal(str(b.daemons))
	assert_str(str(a.stats)).is_equal(str(b.stats))


func test_bot_runs_always_finish() -> void:
	var bot := DsBot.new()
	for s in range(1, 9):
		var report := bot.play_run(DsRun.new(s))
		assert_bool(report.stalled).is_false()


func test_fifteen_daemons_have_icons() -> void:
	assert_int(DsDaemons.LIST.size()).is_equal(15)
	for id in DsDaemons.ids():
		assert_bool(DsArt.ICONS.has(String(id))).is_true()
