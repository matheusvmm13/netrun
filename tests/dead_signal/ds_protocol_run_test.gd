extends DsTestBase
## Protocol Combat breaches: lifecycle, bandwidth, discards, THE JUDGE, Daemons, hardware and deck changes.


static func breach_run(kind: StringName = &"firewall", seed := 5) -> DsProtocolRun:
	var run := DsProtocolRun.new(seed)
	run.lab_encounter(kind, 0, &"", -1, [])
	return run


## Give the breach an exact hand of [value, protocol] pairs.
static func hand(run: DsProtocolRun, cards: Array) -> Array:
	run.enc.hand.clear()
	var uids: Array = []
	var uid := 900
	for c in cards:
		uid += 1
		run.enc.hand.append(CardInstance.make(uid, c[0], c[1]))
		uids.append(uid)
	return uids


static func every_card(run: DsProtocolRun) -> Array:
	var ids: Array = []
	for pile in [run.enc.hand, run.enc.draw, run.enc.discard_pile]:
		for c in pile:
			ids.append(c.uid)
	ids.sort()
	return ids


func test_a_run_starts_with_27_cards_and_unique_ids() -> void:
	var run := DsProtocolRun.new(3)
	assert_int(run.deck.size()).is_equal(27)
	var ids := {}
	for c in run.deck:
		ids[c.uid] = true
	assert_int(ids.size()).is_equal(27)


func test_the_encounter_deals_and_costs_bandwidth_per_card() -> void:
	var run := breach_run()
	assert_int(run.enc.hand.size()).is_equal(7)
	assert_int(run.enc.bandwidth).is_equal(8)
	assert_int(run.enc.registers).is_equal(4)
	run.enc.target = 9999
	var kept: Array = run.enc.hand.slice(3).map(func(c): return c.uid)
	var result := run.play(run.enc.hand.slice(0, 3).map(func(c): return c.uid))
	assert_str(String(result.outcome)).is_equal("continue")
	assert_int(run.enc.bandwidth).is_equal(5)
	assert_int(run.trace).is_equal(1)
	assert_int(run.enc.hand.size()).is_equal(7)
	for uid in kept:
		assert_bool(run.enc.hand.any(func(c): return c.uid == uid)).is_true()


func test_preview_is_pure_and_equals_the_committed_score() -> void:
	var run := breach_run(&"hunter")
	run.enc.target = 9999
	run.enc.blacklist = [run.enc.hand[0].rank]
	run.daemons.assign([&"cascade", &"fork"])
	var pick: Array = run.enc.hand.slice(0, 4).map(func(c): return c.uid)
	var state := var_to_str([every_card(run), run.enc.score, run.enc.bandwidth, run.trace, run.enc.blacklist])
	var seen := run.preview(pick)
	assert_str(var_to_str([every_card(run), run.enc.score, run.enc.bandwidth, run.trace, run.enc.blacklist])).is_equal(state)
	var played := run.play(pick)
	assert_int(played.total).is_equal(seen.total)
	assert_int(run.enc.score).is_equal(seen.total)


func test_selection_limits_and_refusals() -> void:
	var run := breach_run()
	assert_str(run.play_block([])).is_not_empty()
	assert_str(run.play_block(run.enc.hand.slice(0, 5).map(func(c): return c.uid))).contains("registers")
	run.enc.bandwidth = 2
	var three: Array = run.enc.hand.slice(0, 3).map(func(c): return c.uid)
	assert_str(run.play_block(three)).contains("bandwidth")
	assert_dict(run.play(three)).is_empty()
	assert_int(run.enc.bandwidth).is_equal(2)


func test_the_last_bandwidth_can_still_win() -> void:
	var run := breach_run()
	var uids := hand(run, [[9, 0], [9, 0]])
	run.enc.bandwidth = 2
	run.enc.target = 72
	var result := run.play(uids)
	assert_str(String(result.outcome)).is_equal("win")
	assert_int(run.stats.wins).is_equal(1)


func test_running_out_of_bandwidth_loses_integrity() -> void:
	var run := breach_run()
	var uids := hand(run, [[1, 0]])
	run.enc.bandwidth = 1
	assert_str(String(run.play(uids).outcome)).is_equal("loss")
	assert_int(run.integrity).is_equal(DsBalance.INTEGRITY - 2)
	assert_object(run.enc).is_null()


func test_discards_draw_replacements_without_trace_or_bandwidth() -> void:
	var run := breach_run()
	var thrown: Array = run.enc.hand.slice(0, 3).map(func(c): return c.uid)
	assert_str(run.discard(thrown)).is_empty()
	assert_int(run.enc.hand.size()).is_equal(7)
	assert_int(run.enc.discards).is_equal(1)
	assert_int(run.enc.bandwidth).is_equal(8)
	assert_int(run.trace).is_equal(0)
	for uid in thrown:
		assert_bool(run.enc.hand.any(func(c): return c.uid == uid)).is_false()
	run.discard([run.enc.hand[0].uid])
	assert_str(run.discard([run.enc.hand[0].uid])).contains("No discards")


func test_the_discard_pile_reshuffles_and_no_card_is_lost_or_doubled() -> void:
	var run := breach_run()
	run.deck.resize(15)
	run.lab_encounter(&"firewall", 9999, &"", -1, [])
	run.enc.bandwidth = 60
	run.enc.discards = 30
	var all := every_card(run)
	assert_int(all.size()).is_equal(15)
	for i in 20:
		if i % 3 == 0:
			assert_str(run.discard([run.enc.hand[0].uid, run.enc.hand[1].uid])).is_empty()
		else:
			run.play([run.enc.hand[0].uid, run.enc.hand[1].uid])
		assert_array(every_card(run)).is_equal(all)
		assert_int(run.enc.hand.size()).is_equal(7)


func test_a_tiny_deck_stays_playable() -> void:
	var run := DsProtocolRun.new(2)
	run.deck.resize(4)
	run.lab_encounter(&"firewall", 9999, &"", -1, [])
	assert_int(run.enc.hand.size()).is_equal(4)
	run.play(run.enc.hand.map(func(c): return c.uid))
	assert_int(run.enc.hand.size()).is_equal(4)


func test_blacklist_halves_then_is_replaced_and_discards_keep_it() -> void:
	var run := breach_run(&"hunter")
	run.enc.target = 9999
	var uids := hand(run, [[4, 0], [7, 1], [4, 2], [7, 0], [2, 0]])
	assert_int(run.preview([uids[0]]).total).is_equal(4) # first execution has no penalty
	run.play([uids[0], uids[1]])
	assert_array(run.enc.blacklist).is_equal([4, 7])
	assert_int(run.preview([uids[2]]).total).is_equal(2)
	# a blacklisted number still replicates
	assert_int(run.preview([uids[2], uids[3]]).rep).is_equal(1)
	run.discard([uids[4]])
	assert_array(run.enc.blacklist).is_equal([4, 7])
	run.play([uids[3]])
	assert_array(run.enc.blacklist).is_equal([7])


func test_restrictions_are_fixed_per_node_and_shown_before_the_breach() -> void:
	var run := DsProtocolRun.new(9)
	for i in run.map.nodes.size():
		if not run.map.blocks(i):
			continue
		var info := run.encounter_info(i)
		if info.kind == &"firewall":
			assert_str(String(info.modifier)).is_empty()
		else:
			assert_str(String(info.modifier)).is_not_empty()
		assert_str(String(run.encounter_info(i).modifier)).is_equal(String(info.modifier))
		run.offer = {}
		run._begin_encounter(info.kind, i)
		assert_str(String(run.enc.modifier)).is_equal(String(info.modifier))
		assert_int(run.enc.target).is_equal(info.target)
		assert_int(run.enc.bandwidth).is_equal(info.bandwidth)
		assert_int(run.enc.registers).is_equal(info.registers)
		run.enc = null


func test_hardware_changes_registers_hand_and_bandwidth() -> void:
	var run := DsProtocolRun.new(4)
	run.hardware.assign([&"bus", &"memory"])
	run.lab_encounter(&"firewall", 0, &"", -1, [])
	assert_int(run.enc.registers).is_equal(5)
	assert_int(run.enc.hand.size()).is_equal(8)
	run.hardware.assign([&"battery"])
	run.lab_encounter(&"firewall", 0, &"compressor", -1, [])
	assert_int(run.enc.bandwidth).is_equal(10)
	assert_int(run.enc.registers).is_equal(3)


func test_a_third_hardware_needs_a_slot() -> void:
	var run := DsProtocolRun.new(4)
	run.hardware.assign([&"bus", &"memory"])
	run.offer = {"kind": &"spoils", "node": 0, "title": "", "options": [{"kind": &"hardware", "id": &"battery"}]}
	assert_str(run.choose(0)).contains("slots")
	assert_str(run.choose(0, 1)).is_empty()
	assert_array(run.hardware).is_equal([&"bus", &"battery"])


func test_conversion_and_copy_build_a_synced_pair() -> void:
	var run := DsProtocolRun.new(4)
	var force8 := run.deck.filter(func(c): return c.suit == 0 and c.rank == 8)[0] as CardInstance
	var cache8 := run.deck.filter(func(c): return c.suit == 1 and c.rank == 8)[0] as CardInstance
	run.offer = {"kind": &"spoils", "node": 0, "title": "", "options": [{"kind": &"suit"}]}
	assert_str(run.choose(0, cache8.uid, DsProtocol.FORCE)).is_empty()
	assert_int(DsProtocol.score([force8, cache8]).total).is_equal(64)
	run.offer = {"kind": &"spoils", "node": 0, "title": "", "options": [{"kind": &"upgrade"}]}
	run.choose(0, force8.uid)
	run.offer = {"kind": &"spoils", "node": 0, "title": "", "options": [{"kind": &"duplicate"}]}
	run.choose(0, force8.uid)
	var copy: CardInstance = run.deck.back()
	assert_int(copy.uid).is_not_equal(force8.uid)
	assert_bool(DsProtocol.upgraded(copy)).is_true()
	assert_int(DsProtocol.score([force8, copy]).total).is_equal(88)


func test_removal_stops_at_fifteen_cards() -> void:
	var run := DsProtocolRun.new(4)
	for i in 12:
		run.offer = {"kind": &"spoils", "node": 0, "title": "", "options": [{"kind": &"remove"}]}
		assert_str(run.choose(0, run.deck[0].uid)).is_empty()
	run.offer = {"kind": &"spoils", "node": 0, "title": "", "options": [{"kind": &"remove"}]}
	assert_str(run.choose(0, run.deck[0].uid)).contains("smaller")
	assert_int(run.deck.size()).is_equal(15)


func test_deck_changes_carry_into_the_next_breach() -> void:
	var run := breach_run()
	run.enc = null
	run.offer = {"kind": &"spoils", "node": 0, "title": "", "options": [{"kind": &"card", "value": 9, "protocol": 2, "boost": true}]}
	assert_str(run.choose(0)).is_empty()
	run.lab_encounter(&"firewall", 0, &"", -1, [])
	assert_int(every_card(run).size()).is_equal(28)


func test_winning_effects_follow_rep_and_sync() -> void:
	var run := breach_run()
	run.daemons.assign([&"dividend", &"protocol", &"overflow"])
	run.trace = 10
	var credits := run.credits
	var uids := hand(run, [[9, 1], [9, 1]])
	run.enc.target = 40
	run.play(uids)
	assert_int(run.credits).is_equal(credits + 5 + DsBalance.DIVIDEND_CREDITS)
	assert_int(run.overflow).is_equal((72 - 40) / 4)
	assert_int(run.trace).is_equal(11)
	run.lab_encounter(&"firewall", 100, &"", -1, [])
	assert_int(run.enc.score).is_equal(8)
	assert_int(run.overflow).is_equal(0)
	uids = hand(run, [[9, 2], [9, 2]])
	run.enc.target = 20
	run.play(uids)
	assert_int(run.trace).is_equal(12 - DsBalance.PROTOCOL_REFUND)


func test_zero_day_is_spent_once() -> void:
	var run := breach_run()
	run.daemons.assign([&"zeroday"])
	run.zero_day_armed = true
	run.enc.target = 999
	var uids := hand(run, [[5, 0], [6, 1]])
	assert_int(run.play([uids[0]]).total).is_equal(10)
	assert_int(run.preview([uids[1]]).total).is_equal(6)


func test_the_same_seed_replays_the_same_draws() -> void:
	var a := breach_run(&"ice", 11)
	var b := breach_run(&"ice", 11)
	for i in 3:
		assert_array(a.enc.hand.map(func(c): return c.uid)).is_equal(b.enc.hand.map(func(c): return c.uid))
		a.enc.target = 9999
		b.enc.target = 9999
		a.play([a.enc.hand[0].uid, a.enc.hand[1].uid])
		b.play([b.enc.hand[0].uid, b.enc.hand[1].uid])


func test_the_judge_ends_the_run_either_way() -> void:
	var run := breach_run(&"hunter")
	var uids := hand(run, [[9, 0]])
	run.enc.bandwidth = 1
	run.play(uids)
	assert_bool(run.over).is_true()
	assert_bool(run.won).is_false()
	run = breach_run(&"hunter")
	run.enc.target = 1
	run.play([run.enc.hand[0].uid])
	assert_bool(run.won).is_true()


func test_full_automated_runs_reach_an_end() -> void:
	for seed in [1, 2, 3]:
		var run := DsProtocolRun.new(seed)
		var report := DsProtocolBot.new().play_run(run)
		assert_bool(report.stalled).is_false()
		assert_bool(run.over).is_true()
