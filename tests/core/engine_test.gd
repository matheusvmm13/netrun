extends GdUnitTestSuite
## Turn flow, ICE firing on commit, the pay step after the hand score, Salvage, levels and the shop.

func _engine(seed_value: int = 1, config: Dictionary = {}) -> JobEngine:
	var cfg: Dictionary = {"seed": seed_value}
	cfg.merge(config)
	var e: JobEngine = JobEngine.create(cfg)
	e.start()
	return e

## Replaces the hand with the given cards (uids allocated by the job) and strips the level's ICE and Databases.
func _setup_hand(e: JobEngine, specs: Array) -> Array:
	var level: LevelState = e.job.level
	for c in level.hand:
		level.draw_pile.append(c)
	level.hand.clear()
	var cards: Array = []
	for spec in specs:
		var parts: PackedStringArray = String(spec).split(":")
		var c: CardInstance = CardInstance.parse(parts[0], e.job.new_uid(), StringName(parts[1]) if parts.size() > 1 else &"")
		level.hand.append(c)
		cards.append(c)
	return cards

func _clear_level(e: JobEngine) -> void:
	e.job.level.main.ice.clear()
	e.job.level.databases.clear()

func _uids(cards: Array) -> Array:
	return cards.map(func(c: CardInstance) -> int: return c.uid)

func _types(events: Array) -> Array:
	return events.map(func(ev: GameEvent) -> String: return String(ev.type))

func _find(events: Array, type: StringName) -> GameEvent:
	for ev in events:
		if ev.type == type:
			return ev
	return null

func _add_db(e: JobEngine, tier: int, ice_ids: Array) -> TargetNode:
	var level: LevelState = e.job.level
	var ices: Array = []
	var uid: int = 500 + level.databases.size() * 10
	for id in ice_ids:
		uid += 1
		ices.append(TestFixtures.ice(id, uid, level.target_score))
	var db: TargetNode = TestFixtures.database(level.databases.size() + 1, tier, level.target_score, ices)
	level.databases.append(db)
	return db

# --- start of job -----------------------------------------------------------------------------------

func test_job_start_deals_level_one() -> void:
	var e: JobEngine = _engine(3)
	var lv: LevelState = e.job.level
	assert_int(lv.index).is_equal(1)
	assert_int(lv.target_score).is_equal(LevelTable.target_of(1))
	assert_int(lv.hand.size()).is_equal(8)
	assert_int(lv.draw_pile.size()).is_equal(10)
	assert_int(e.job.deck.size()).is_equal(18)
	assert_int(e.job.creds).is_equal(4)
	assert_int(lv.runs_left).is_equal(4)
	assert_int(lv.discards_left).is_equal(3)

func test_courier_starts_with_extra_creds_and_special_cards() -> void:
	var e: JobEngine = _engine(1, {"starter_deck": "courier"})
	assert_int(e.job.creds).is_equal(10)
	assert_int(e.job.deck.size()).is_equal(15)
	assert_int(e.job.deck.filter(func(c: CardInstance) -> bool: return c.has_effect()).size()).is_equal(2)

# --- the run: no ICE -------------------------------------------------------------------------------------

func test_run_into_main_server_scores_draws_and_spends_a_run() -> void:
	var e: JobEngine = _engine()
	_clear_level(e)
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D", "4C", "6C", "KS", "2H", "7D"])
	var ev: Array = e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	assert_array(_types(ev)).is_equal(["RunCommitted", "HandScored", "ScoreApplied", "CardsDrawn"])
	assert_int(e.job.level.score).is_equal(56)
	assert_int(e.job.level.runs_left).is_equal(3)
	assert_int(e.job.level.hand.size()).is_equal(8)
	assert_int(e.job.level.discard_pile.size()).is_equal(2)

func test_invalid_commands_are_rejected_without_changing_state() -> void:
	var e: JobEngine = _engine()
	var before: int = e.digest()
	assert_str(e.apply(Commands.run(0, [])).front().type).is_equal("CommandRejected")
	assert_str(e.apply(Commands.run(0, [9999])).front().type).is_equal("CommandRejected")
	assert_str(e.apply(Commands.run(42, [e.job.level.hand[0].uid])).front().type).is_equal("CommandRejected")
	var six: Array = _uids(e.job.level.hand.slice(0, 6))
	assert_str(e.apply(Commands.run(0, six)).front().type).is_equal("CommandRejected")
	var dup: int = e.job.level.hand[0].uid
	assert_str(e.apply(Commands.run(0, [dup, dup])).front().type).is_equal("CommandRejected")
	assert_str(e.apply(Commands.pay_scrape([])).front().type).is_equal("CommandRejected")
	assert_str(e.apply(Commands.buy_daemon(0)).front().type).is_equal("CommandRejected")
	assert_int(e.digest()).is_equal(before)
	assert_int(e.job.action_log.size()).is_equal(0)

func test_level_cleared_pays_reward_and_opens_the_shop() -> void:
	var e: JobEngine = _engine()
	_clear_level(e)
	e.job.level.score = 290
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D", "4C", "6C", "KS", "2H", "7D"])
	var ev: Array = e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	assert_bool(_types(ev).has("LevelCleared")).is_true()
	assert_int(_find(ev, &"LevelCleared").data["reward"]).is_equal(4 + 2 * 3)
	assert_int(e.job.creds).is_equal(4 + 10)
	assert_int(e.job.phase).is_equal(JobState.Phase.SHOP)
	assert_bool(_types(ev).has("CardsDrawn")).is_false()

func test_running_out_of_runs_loses_the_job() -> void:
	var e: JobEngine = _engine()
	_clear_level(e)
	for i in 4:
		var cards: Array = _setup_hand(e, ["2S", "3H", "5D", "6C", "8C", "KS", "4H", "7D"])
		var ev: Array = e.apply(Commands.run(0, [cards[0].uid]))
		if i == 3:
			assert_bool(_types(ev).has("JobLost")).is_true()
			assert_bool(_types(ev).has("CardsDrawn")).is_true()
			assert_int(e.job.level.hand.size()).is_equal(8)
	assert_int(e.job.phase).is_equal(JobState.Phase.LOST)
	assert_int(e.job.rep_earned()).is_equal(0)

func test_starter_deck_difficulty_scales_the_generated_level() -> void:
	var e: JobEngine = JobEngine.create({"seed": 3, "unlock_all": true, "starter_deck": "monochrome"})
	e.start()
	assert_int(e.job.target_pct).is_equal(int(StarterDecks.DECKS[&"monochrome"]["target_pct"]))
	assert_int(e.job.level.target_score).is_equal(LevelTable.target_of(1, e.job.target_pct))

func test_reward_includes_laundromat() -> void:
	var e: JobEngine = _engine()
	e.job.daemons.append(&"laundromat")
	_clear_level(e)
	e.job.level.score = 299
	var cards: Array = _setup_hand(e, ["9S", "9H"])
	var ev: Array = e.apply(Commands.run(0, _uids(cards)))
	assert_int(_find(ev, &"LevelCleared").data["reward"]).is_equal(4 + 6 + int(DaemonCatalogue.DEFS[&"laundromat"]["n"]))

# --- ICE fire on commit, pay prompt after the hand score ---------------------------------------------------------

func _guard_main(e: JobEngine, ice_ids: Array) -> Array:
	var lv: LevelState = e.job.level
	lv.target_score = 300
	lv.main.ice.clear()
	var out: Array = []
	var uid: int = 700
	for id in ice_ids:
		uid += 1
		var i: IceInstance = TestFixtures.ice(id, uid, 300, CardInstance.HEARTS)
		lv.main.ice.append(i)
		out.append(i)
	return out

func test_ice_fire_on_commit_and_the_pay_prompt_follows_the_hand_score() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var ices: Array = _guard_main(e, [&"tripwire"])
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D", "4C", "6C", "KS", "2H", "7D"])
	var ev: Array = e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	assert_array(_types(ev)).is_equal(["RunCommitted", "SubroutineFired", "HandScored", "PaymentOffered"])
	assert_int(e.job.phase).is_equal(JobState.Phase.AWAITING_PAYMENT)
	assert_int(_find(ev, &"HandScored").data["hand_score"]).is_equal((10 + 9 + 4) * 2)
	assert_int(e.job.level.score).is_equal(0)
	assert_int(e.job.level.runs_left).is_equal(4)
	assert_int(e.job.pending_run["computation"].hand_score).is_equal(46)

func test_commands_other_than_pay_are_rejected_while_payment_is_pending() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	_guard_main(e, [&"tripwire"])
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D"])
	e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	assert_str(e.apply(Commands.run(0, [cards[2].uid])).front().type).is_equal("CommandRejected")
	assert_str(e.apply(Commands.discard([cards[2].uid])).front().type).is_equal("CommandRejected")

func test_paying_nothing_keeps_the_ice_and_it_fires_again() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var ices: Array = _guard_main(e, [&"tripwire"])
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D", "4C", "6C", "KS", "2H", "7D"])
	e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	var ev: Array = e.apply(Commands.pay_scrape([]))
	assert_array(_types(ev)).is_equal(["ScoreApplied", "CardsDrawn"])
	assert_int(e.job.level.score).is_equal(46)
	assert_int(e.job.level.main.ice.size()).is_equal(1)
	var again: Array = _setup_hand(e, ["9S", "9H"])
	var ev2: Array = e.apply(Commands.run(0, _uids(again)))
	assert_int(_find(ev2, &"SubroutineFired").data["ice_uid"]).is_equal(ices[0].uid)

func test_paid_ice_still_fires_in_the_run_it_is_paid_and_not_in_later_runs() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	_guard_main(e, [&"tripwire"])
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D", "4C", "6C", "KS", "2H", "7D"])
	var run_ev: Array = e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	assert_int(_find(run_ev, &"HandScored").data["hand_score"]).is_equal(46)
	var pay_ev: Array = e.apply(Commands.pay_scrape(e.job.level.main.ice.map(func(i: IceInstance) -> int: return i.uid)))
	assert_array(_types(pay_ev)).is_equal(["IceDestroyed", "ScoreApplied", "CardsDrawn"])
	assert_int(_find(pay_ev, &"ScoreApplied").data["net"]).is_equal(46 - 25)
	assert_int(e.job.level.score).is_equal(21)
	assert_int(e.job.level.main.ice.size()).is_equal(0)
	var again: Array = _setup_hand(e, ["9S", "9H"])
	var ev2: Array = e.apply(Commands.run(0, _uids(again)))
	assert_bool(_types(ev2).has("SubroutineFired")).is_false()
	assert_int(_find(ev2, &"HandScored").data["hand_score"]).is_equal(56)

func test_payment_larger_than_the_hand_score_is_rejected() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var ices: Array = _guard_main(e, [&"tarpit", &"tarpit"])
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D"])
	e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	assert_int(e.job.pending_run["computation"].hand_score).is_greater(30)
	var both: Array = e.apply(Commands.pay_scrape([ices[0].uid, ices[1].uid]))
	assert_str(both.front().type).is_equal("CommandRejected")
	assert_int(e.job.phase).is_equal(JobState.Phase.AWAITING_PAYMENT)
	var one: Array = e.apply(Commands.pay_scrape([ices[0].uid]))
	assert_bool(_types(one).has("IceDestroyed")).is_true()

func test_no_prompt_when_no_ice_is_affordable() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	_guard_main(e, [&"barrier"])
	var cards: Array = _setup_hand(e, ["3S", "4H"])
	assert_int(e.job.level.main.ice[0].scrape_cost).is_greater(10)
	var ev: Array = e.apply(Commands.run(0, [cards[0].uid]))
	assert_bool(_types(ev).has("PaymentOffered")).is_false()
	assert_int(e.job.phase).is_equal(JobState.Phase.LEVEL)

func test_siphon_drain_and_lockout_apply_immediately() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	_guard_main(e, [&"leech", &"scrambler", &"tarpit"])
	e.job.level.main.ice.resize(3)
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D", "4C", "6C", "KS", "2H", "7D"])
	var creds: int = e.job.creds
	var discards: int = e.job.level.discards_left
	var ev: Array = e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	var pen: GameEvent = _find(ev, &"PenaltiesApplied")
	assert_int(pen.data["creds_lost"]).is_equal(3)
	assert_int(e.job.creds).is_equal(creds - 3)
	assert_int(e.job.level.discards_left).is_equal(discards - 1)
	assert_int(e.job.level.drain_pending).is_equal(1)
	if e.job.phase == JobState.Phase.AWAITING_PAYMENT:
		e.apply(Commands.pay_scrape([]))
	assert_int(e.job.level.hand.size()).is_equal(7)

# --- SEVER ---------------------------------------------------------------------------------------------------------------

func test_sever_cancels_the_hand_with_no_score_no_prompt_and_spends_the_run() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var db: TargetNode = _add_db(e, 2, [&"kill_switch"])
	var cards: Array = _setup_hand(e, ["3S", "3H", "4D", "9C"])
	var ev: Array = e.apply(Commands.run(db.uid, _uids(cards.slice(0, 2))))
	assert_array(_types(ev)).is_equal(["RunCommitted", "SubroutineFired", "HandScored", "RunCancelled", "CardsDrawn"])
	assert_int(e.job.phase).is_equal(JobState.Phase.LEVEL)
	assert_int(e.job.level.runs_left).is_equal(3)
	assert_int(e.job.level.score).is_equal(0)
	assert_int(e.job.level.discard_pile.size()).is_equal(2)
	assert_bool(db.consumed).is_false()
	assert_int(db.ice.size()).is_equal(1)

func test_sever_passes_with_a_strong_enough_hand() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var db: TargetNode = _add_db(e, 2, [&"kill_switch"])
	var cards: Array = _setup_hand(e, ["5S", "6H", "7D", "8C", "9S", "KS", "2H", "7C"])
	var ev: Array = e.apply(Commands.run(db.uid, _uids(cards.slice(0, 5))))
	assert_bool(_types(ev).has("RunCancelled")).is_false()

# --- Databases ---------------------------------------------------------------------------------------------------------------

func test_breach_consumes_the_database_and_vanishes_its_ice_without_salvage() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	e.job.level.target_score = 600
	var db: TargetNode = _add_db(e, 1, [&"tarpit"])
	db.ice[0].salvage_card = CardInstance.parse("6H", 999)
	var cards: Array = _setup_hand(e, ["KS", "KH", "KD", "3C", "4C", "5H", "2D", "7D"])
	var ev: Array = e.apply(Commands.run(db.uid, _uids(cards.slice(0, 3))))
	assert_bool(_types(ev).has("PaymentOffered")).is_true()
	var ice_uid: int = db.ice[0].uid
	var ev2: Array = e.apply(Commands.pay_scrape([]))
	var breach: GameEvent = _find(ev2, &"DatabaseBreached")
	assert_that(breach).is_not_null()
	assert_array(breach.data["ice_vanished"]).is_equal([ice_uid])
	assert_bool(db.consumed).is_true()
	assert_int(db.ice.size()).is_equal(0)
	assert_bool(_types(ev2).has("SalvageDropped")).is_false()
	assert_int(e.job.level.salvage.size()).is_equal(0)
	assert_int(e.job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	assert_int(e.job.level.score).is_equal(180 - 120)

func test_failed_breach_loses_the_points_and_keeps_the_database() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var db: TargetNode = _add_db(e, 2, [])
	var cards: Array = _setup_hand(e, ["3S", "4H", "9D"])
	var ev: Array = e.apply(Commands.run(db.uid, [cards[2].uid]))
	assert_bool(_types(ev).has("BreachFailed")).is_true()
	assert_bool(db.consumed).is_false()
	assert_int(e.job.level.score).is_equal(0)
	assert_int(e.job.level.runs_left).is_equal(3)

func test_overflow_goes_to_the_main_server_and_data_can_be_picked_or_skipped() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var db: TargetNode = _add_db(e, 1, [])
	var cards: Array = _setup_hand(e, ["KS", "KH", "KD", "3C"])
	var ev: Array = e.apply(Commands.run(db.uid, _uids(cards.slice(0, 3))))
	assert_int(_find(ev, &"DatabaseBreached").data["overflow"]).is_equal(180 - 60)
	assert_int(e.job.level.score).is_equal(120)
	var offer: Array = e.job.pending_data["cards"]
	assert_int(offer.size()).is_equal(3)
	var deck_before: int = e.job.deck.size()
	e.apply(Commands.pick_data(1))
	assert_int(e.job.deck.size()).is_equal(deck_before + 1)
	assert_bool(e.job.deck.has(offer[1])).is_true()
	assert_int(e.job.phase).is_equal(JobState.Phase.LEVEL)
	assert_bool(e.job.level.discard_pile.has(offer[1])).is_true()

func test_skipping_data_adds_nothing() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var db: TargetNode = _add_db(e, 1, [])
	var cards: Array = _setup_hand(e, ["KS", "KH", "KD", "3C"])
	e.apply(Commands.run(db.uid, _uids(cards.slice(0, 3))))
	var before: int = e.job.deck.size()
	e.apply(Commands.pick_data(-1))
	assert_int(e.job.deck.size()).is_equal(before)


func test_probe_rejects_an_undiscovered_database() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var known: TargetNode = _add_db(e, 1, [])
	var hidden: TargetNode = _add_db(e, 1, [])
	hidden.discovered = false
	assert_object(e.job.level.target(hidden.uid)).is_null()
	var ev: Array = e.apply(Commands.select_target(hidden.uid))
	assert_str(String(ev[0].type)).is_equal("CommandRejected")
	assert_object(e.job.level.target(known.uid)).is_not_null()


func test_a_main_hit_probes_the_next_offline_database() -> void:
	var e: JobEngine = _engine()
	assert_int(e.job.level.databases.size()).is_equal(2)
	assert_int(e.job.level.live_databases().size()).is_equal(1)
	var hidden: TargetNode = e.job.level.next_undiscovered()
	assert_object(hidden).is_not_null()
	var cards: Array = _setup_hand(e, ["KS", "KH"])
	var ev: Array = e.apply(Commands.run(TargetNode.MAIN_ID, _uids(cards)))
	assert_bool(_types(ev).has("DatabaseDiscovered")).is_true()
	assert_bool(hidden.discovered).is_true()
	assert_int(_find(ev, &"DatabaseDiscovered").data["target"]).is_equal(hidden.uid)
	assert_int(e.job.level.live_databases().size()).is_equal(2)


func test_a_breach_probes_the_next_offline_database() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var known: TargetNode = _add_db(e, 1, [])
	var hidden: TargetNode = _add_db(e, 1, [])
	hidden.discovered = false
	e.job.level.target_score = 5000
	var cards: Array = _setup_hand(e, ["KS", "KH", "KD", "3C"])
	var ev: Array = e.apply(Commands.run(known.uid, _uids(cards.slice(0, 3))))
	assert_bool(_types(ev).has("DatabaseBreached")).is_true()
	assert_bool(_types(ev).has("DatabaseDiscovered")).is_true()
	assert_bool(hidden.discovered).is_true()
	assert_int(e.job.level.live_databases().size()).is_equal(1)


func _breach_with(e: JobEngine, specs: Array) -> TargetNode:
	e.job.level.databases.clear()
	var db: TargetNode = _add_db(e, 1, [])
	e.job.level.target_score = 5000
	var cards: Array = _setup_hand(e, specs)
	e.apply(Commands.run(db.uid, _uids(cards)))
	return db

func test_data_offer_never_repeats_an_entry() -> void:
	for s in 30:
		var e: JobEngine = _engine(s + 1)
		_breach_with(e, ["KS", "KH", "KD", "3C", "3S"])
		var offer: Array = e.job.pending_data["cards"]
		assert_int(offer.size()).is_equal(3)
		var seen: Dictionary = {}
		for c: CardInstance in offer:
			assert_bool(seen.has(c.entry_id)).is_false()
			seen[c.entry_id] = true

func test_wide_net_reveals_one_extra_data_card() -> void:
	var plain: JobEngine = _engine()
	_breach_with(plain, ["KS", "KH", "KD", "3C", "3H"])
	assert_int(plain.job.pending_data["cards"].size()).is_equal(3)
	var net: JobEngine = _engine()
	_breach_with(net, ["KS", "KH", "KD", "3C:wide_net", "3H"])
	assert_int(net.job.pending_data["cards"].size()).is_equal(4)

func test_payload_pays_creds_on_a_breach() -> void:
	var e: JobEngine = _engine()
	var creds: int = e.job.creds
	_breach_with(e, ["KD:payload", "KS"])
	assert_int(e.job.creds).is_equal(creds + 2)

# --- Salvage ----------------------------------------------------------------------------------------------------------------

func test_paying_an_ice_drops_its_hidden_salvage_card_which_is_playable_once() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var ices: Array = _guard_main(e, [&"tarpit"])
	var salvage: CardInstance = CardInstance.parse("9D", e.job.new_uid())
	salvage.salvage = true
	ices[0].salvage_card = salvage
	var cards: Array = _setup_hand(e, ["KS", "KH", "9S", "3C", "4C", "5H", "2D", "7D"])
	e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	var ev: Array = e.apply(Commands.pay_scrape([ices[0].uid]))
	assert_bool(_types(ev).has("SalvageDropped")).is_true()
	assert_array(e.job.level.salvage).is_equal([salvage])
	var play: Array = _setup_hand(e, ["9S", "3C"])
	var ev2: Array = e.apply(Commands.run(0, [play[0].uid, salvage.uid]))
	assert_str(_find(ev2, &"RunCommitted").data["combo_name"]).is_equal("Pair")
	assert_int(e.job.level.salvage.size()).is_equal(0)
	assert_bool(e.job.level.discard_pile.has(salvage)).is_false()
	assert_bool(e.job.deck.has(salvage)).is_false()

func test_salvage_cards_play_to_the_right_of_hand_cards() -> void:
	var salvage: CardInstance = CardInstance.parse("9D", 90)
	salvage.salvage = true
	var hand_card: CardInstance = CardInstance.parse("9S", 91)
	var ordered: Array = RunResolver.normalize_play([salvage, hand_card])
	assert_array(ordered).is_equal([hand_card, salvage])

func test_salvage_slots_replace_the_oldest_when_full() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	var lv: LevelState = e.job.level
	for k in 3:
		var c: CardInstance = CardInstance.parse("5D", e.job.new_uid())
		c.salvage = true
		lv.salvage.append(c)
	var first: CardInstance = lv.salvage[0]
	var ices: Array = _guard_main(e, [&"tarpit"])
	var drop: CardInstance = CardInstance.parse("8C", e.job.new_uid())
	drop.salvage = true
	ices[0].salvage_card = drop
	var cards: Array = _setup_hand(e, ["KS", "KH"])
	e.apply(Commands.run(0, _uids(cards)))
	e.apply(Commands.pay_scrape([ices[0].uid]))
	assert_int(lv.salvage.size()).is_equal(3)
	assert_bool(lv.salvage.has(first)).is_false()
	assert_bool(lv.salvage.has(drop)).is_true()

func test_salvage_is_generated_hidden_and_follows_the_pool_rules() -> void:
	var drops: int = 0
	var total: int = 0
	for s in 120:
		var job: JobState = TestFixtures.job([], s + 1)
		var level: LevelState = LevelGenerator.generate(job, 3)
		for t in [level.main] + level.databases:
			for ice: IceInstance in t.ice:
				var spec: Dictionary = IceCatalogue.DEFS[ice.ice_id]["salvage"]
				assert_bool(ice.may_drop).is_equal(int(spec["chance"]) > 0)
				if ice.salvage_card == null:
					continue
				drops += 1
				assert_bool(ice.salvage_card.salvage).is_true()
				if spec["kind"] == &"regular":
					assert_int(ice.salvage_card.rank).is_between(int(spec["rank_lo"]), int(spec["rank_hi"]))
					assert_bool(ice.salvage_card.has_effect()).is_false()
				else:
					var r: int = CardCatalogue.rarity_of(ice.salvage_card.entry_id)
					assert_int(r).is_between(int(spec["rarity_lo"]), int(spec["rarity_hi"]))
			total += t.ice.size()
	assert_int(drops).is_greater(0)

# --- discards, piles --------------------------------------------------------------------------------------------------------------

func test_discard_replaces_cards_and_uses_a_discard_not_a_run() -> void:
	var e: JobEngine = _engine()
	var lv: LevelState = e.job.level
	var gone: Array = _uids(lv.hand.slice(0, 3))
	var ev: Array = e.apply(Commands.discard(gone))
	assert_array(_types(ev)).is_equal(["DiscardUsed", "CardsDrawn"])
	assert_int(lv.discards_left).is_equal(2)
	assert_int(lv.runs_left).is_equal(4)
	assert_int(lv.hand.size()).is_equal(8)
	for uid in gone:
		assert_bool(lv.hand.any(func(c: CardInstance) -> bool: return c.uid == uid)).is_false()

func test_discard_limits() -> void:
	var e: JobEngine = _engine()
	var lv: LevelState = e.job.level
	assert_str(e.apply(Commands.discard([])).front().type).is_equal("CommandRejected")
	assert_str(e.apply(Commands.discard(_uids(lv.hand.slice(0, 6)))).front().type).is_equal("CommandRejected")
	for i in 3:
		assert_str(e.apply(Commands.discard(_uids(lv.hand.slice(0, 1)))).front().type).is_equal("DiscardUsed")
	assert_str(e.apply(Commands.discard(_uids(lv.hand.slice(0, 1)))).front().type).is_equal("CommandRejected")

func test_recycler_draws_one_extra_card_when_discarded() -> void:
	var e: JobEngine = _engine()
	var cards: Array = _setup_hand(e, ["QC:recycler", "3S", "4H", "5D", "6C", "7S", "8H", "9D"])
	var ev: Array = e.apply(Commands.discard([cards[0].uid]))
	assert_int(_find(ev, &"CardsDrawn").data["cards"].size()).is_equal(2)
	assert_int(e.job.level.hand.size()).is_equal(9)

func test_draw_pile_reshuffles_the_discard_pile_when_empty() -> void:
	var e: JobEngine = _engine()
	var lv: LevelState = e.job.level
	for i in 3:
		e.apply(Commands.discard(_uids(lv.hand.slice(0, 5))))
	assert_int(lv.hand.size()).is_equal(8)
	assert_int(lv.hand.size() + lv.draw_pile.size() + lv.discard_pile.size()).is_equal(18)

func test_hand_never_holds_duplicate_cards() -> void:
	var e: JobEngine = _engine(8)
	var lv: LevelState = e.job.level
	for i in 3:
		e.apply(Commands.discard(_uids(lv.hand.slice(0, 5))))
	var seen: Dictionary = {}
	for c: CardInstance in lv.hand + lv.draw_pile + lv.discard_pile:
		assert_bool(seen.has(c.uid)).is_false()
		seen[c.uid] = true

# --- card consequences -------------------------------------------------------------------------------------------------------------

func test_glass_cannon_destruction_removes_it_from_the_deck_at_the_stated_rate() -> void:
	var destroyed: int = 0
	for s in 400:
		var e: JobEngine = _engine(s + 1)
		_clear_level(e)
		var gc: CardInstance = CardCatalogue.make_card(&"glass_cannon", e.job.new_uid())
		e.job.deck.append(gc)
		var lv: LevelState = e.job.level
		lv.hand.append(gc)
		var ev: Array = e.apply(Commands.run(0, [gc.uid]))
		if _types(ev).has("CardDestroyed"):
			destroyed += 1
			assert_bool(e.job.deck.has(gc)).is_false()
		else:
			assert_bool(e.job.deck.has(gc)).is_true()
	assert_int(destroyed).is_between(70, 130)

func test_quarantine_exiles_the_last_scoring_card_until_the_level_ends() -> void:
	var e: JobEngine = _engine()
	e.job.level.databases.clear()
	_guard_main(e, [&"black_ice"])
	e.job.level.main.ice[0].scrape_cost = 9999
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D", "4C", "6C", "KS", "2H", "7D"])
	e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	assert_bool(e.job.level.exiled.has(cards[1])).is_true()
	assert_bool(e.job.level.discard_pile.has(cards[1])).is_false()

# --- aegis ---------------------------------------------------------------------------------------------------------------------

func test_aegis_rule_marks_used_combinations_per_level() -> void:
	var e: JobEngine = _engine()
	_clear_level(e)
	e.job.level.rule = &"aegis_adaptive"
	e.job.level.target_score = 5000
	var cards: Array = _setup_hand(e, ["9S", "9H", "3D", "4C"])
	var ev: Array = e.apply(Commands.run(0, _uids(cards.slice(0, 2))))
	assert_int(_find(ev, &"HandScored").data["hand_score"]).is_equal(56)
	var again: Array = _setup_hand(e, ["9S", "9H"])
	var ev2: Array = e.apply(Commands.run(0, _uids(again)))
	assert_int(_find(ev2, &"HandScored").data["hand_score"]).is_equal(28)

# --- progression ---------------------------------------------------------------------------------------------------------------------

func _win_level(e: JobEngine) -> void:
	_clear_level(e)
	e.job.level.score = e.job.level.target_score - 1
	var cards: Array = _setup_hand(e, ["9S"])
	e.apply(Commands.run(0, _uids(cards)))

func test_full_job_win_pays_rep() -> void:
	var e: JobEngine = _engine()
	for i in 3:
		_win_level(e)
		assert_int(e.job.phase).is_equal(JobState.Phase.SHOP)
		e.apply(Commands.next_level())
		assert_int(e.job.level_number).is_equal(i + 2)
	_win_level(e)
	assert_int(e.job.phase).is_equal(JobState.Phase.WON)
	assert_int(e.job.rep_earned()).is_equal(80)

func test_level_rules_apply() -> void:
	var e: JobEngine = _engine()
	_win_level(e)
	e.apply(Commands.next_level())
	assert_int(e.job.level.discards_left).is_equal(2)
	assert_str(e.job.level.rule).is_equal("rationed_net")
	_win_level(e)
	e.apply(Commands.next_level())
	assert_str(e.job.level.rule).is_equal("hardened_perimeter")
	assert_int(e.job.level.main.ice.size()).is_equal(1)
	assert_int(e.job.level.main.ice[0].tier).is_equal(2)
	_win_level(e)
	e.apply(Commands.next_level())
	assert_bool(e.job.level.boss).is_true()
	assert_int(e.job.level.main.ice.size()).is_equal(2)
	assert_str(e.job.level.main.ice[1].ice_id).is_equal("black_ice")

func test_abandoning_counts_as_a_loss() -> void:
	var e: JobEngine = _engine()
	e.apply(Commands.abandon())
	assert_int(e.job.phase).is_equal(JobState.Phase.LOST)
	assert_str(e.apply(Commands.abandon()).front().type).is_equal("CommandRejected")

# --- shop ----------------------------------------------------------------------------------------------------------------------------------

func _shop(e: JobEngine, creds: int = 50) -> void:
	_win_level(e)
	e.job.creds = creds

func test_shop_buy_sell_and_ram_limit() -> void:
	var e: JobEngine = _engine()
	_shop(e)
	e.job.shop.daemon_slots = [&"overclock", &"cache_line"]
	e.job.daemons.assign([&"duo", &"black_hat", &"crowbar"])
	assert_str(e.apply(Commands.buy_daemon(0)).front().type).is_equal("CommandRejected")
	var ev: Array = e.apply(Commands.sell_daemon(2))
	assert_int(_find(ev, &"DaemonSold").data["price"]).is_equal(4)
	assert_int(e.job.creds).is_equal(54)
	e.apply(Commands.buy_daemon(0))
	assert_array(e.job.daemons).is_equal([&"duo", &"black_hat", &"overclock"])
	assert_int(e.job.creds).is_equal(54 - int(DaemonCatalogue.DEFS[&"overclock"]["price"]))

func test_daemon_sell_prices_are_half_rounded_down() -> void:
	for id in DaemonCatalogue.ids():
		assert_int(DaemonCatalogue.sell_price(id)).is_equal(int(DaemonCatalogue.DEFS[id]["price"]) / 2)
	assert_int(DaemonCatalogue.sell_price(&"overdrive")).is_equal(int(DaemonCatalogue.DEFS[&"overdrive"]["price"]) / 2)

func test_shop_card_purchase_and_prices() -> void:
	var e: JobEngine = _engine()
	_shop(e)
	e.job.shop.card_slots = [&"breaker", &"7H"]
	var deck: int = e.job.deck.size()
	var creds: int = e.job.creds
	e.apply(Commands.buy_card(0))
	e.apply(Commands.buy_card(1))
	assert_int(e.job.deck.size()).is_equal(deck + 2)
	assert_int(e.job.creds).is_equal(creds - 6 - 2)

func test_purge_price_grows_and_the_deck_has_a_floor() -> void:
	var e: JobEngine = _engine()
	_shop(e)
	var creds: int = e.job.creds
	e.apply(Commands.purge(e.job.deck[0].uid))
	e.apply(Commands.purge(e.job.deck[0].uid))
	assert_int(e.job.creds).is_equal(creds - 4 - 6)
	assert_int(ShopGenerator.purge_price(e.job)).is_equal(8)
	while e.job.deck.size() > Economy.MIN_DECK_SIZE:
		e.job.creds = 99
		e.apply(Commands.purge(e.job.deck[0].uid))
	e.job.creds = 99
	assert_str(e.apply(Commands.purge(e.job.deck[0].uid)).front().type).is_equal("CommandRejected")
	assert_int(e.job.deck.size()).is_equal(12)

func test_reroll_price_rises_within_a_visit_and_resets_next_visit() -> void:
	var e: JobEngine = _engine()
	_shop(e)
	var creds: int = e.job.creds
	e.apply(Commands.reroll())
	e.apply(Commands.reroll())
	e.apply(Commands.reroll())
	assert_int(e.job.creds).is_equal(creds - 3 - 4 - 5)
	e.apply(Commands.next_level())
	_shop(e)
	assert_int(e.job.shop.reroll_price()).is_equal(3)

func test_data_pack_offers_three_and_can_be_bought_once() -> void:
	var e: JobEngine = _engine()
	_shop(e)
	var creds: int = e.job.creds
	e.apply(Commands.buy_pack())
	assert_int(e.job.creds).is_equal(creds - 5)
	assert_int(e.job.pending_data["cards"].size()).is_equal(3)
	assert_str(e.apply(Commands.next_level()).front().type).is_equal("CommandRejected")
	var deck: int = e.job.deck.size()
	e.apply(Commands.pick_data(0))
	assert_int(e.job.deck.size()).is_equal(deck + 1)
	assert_int(e.job.phase).is_equal(JobState.Phase.SHOP)
	assert_str(e.apply(Commands.buy_pack()).front().type).is_equal("CommandRejected")

func test_cannot_overspend() -> void:
	var e: JobEngine = _engine()
	_shop(e, 1)
	e.job.shop.daemon_slots = [&"overclock", &""]
	assert_str(e.apply(Commands.buy_daemon(0)).front().type).is_equal("CommandRejected")
	assert_str(e.apply(Commands.reroll()).front().type).is_equal("CommandRejected")

func test_shop_never_offers_owned_or_duplicate_daemons_or_locked_content() -> void:
	for s in 60:
		var job: JobState = TestFixtures.job(["overclock", "duo"], s + 1)
		job.unlocked_daemons = Unlocks.start_daemons()
		job.unlocked_cards = Unlocks.start_cards()
		var shop := ShopState.new()
		ShopGenerator.fill(job, shop)
		for d in shop.daemon_slots:
			assert_bool(job.daemons.has(d)).is_false()
			assert_bool(job.unlocked_daemons.has(d)).is_true()
		assert_bool(shop.daemon_slots[0] != shop.daemon_slots[1]).is_true()
		for c in shop.card_slots:
			if CardCatalogue.is_special(c):
				assert_bool(job.unlocked_cards.has(c)).is_true()

func test_reorder_daemons() -> void:
	var e: JobEngine = _engine()
	_shop(e)
	e.job.daemons.assign([&"overclock", &"duo", &"crowbar"])
	e.apply(Commands.reorder_daemons([2, 0, 1]))
	assert_array(e.job.daemons).is_equal([&"crowbar", &"overclock", &"duo"])
	assert_str(e.apply(Commands.reorder_daemons([0, 0, 1])).front().type).is_equal("CommandRejected")
