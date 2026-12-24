extends GdUnitTestSuite
## Phase 1: Database categories, reward offers, build choices and ICE roles (demo route version 5).


## The last version with a card, a Daemon and Creds at Jack In, and three cards per clear.
const CARD_OFFERS := ScriptUpgrades.VERSION - 1


func _config(seed_value: int = 1, version: int = NetworkRoutes.VERSION) -> Dictionary:
	return {"seed": seed_value, "protocols": true, "rig": true, "routes": true, "route_version": version,
		"unlock_all": false, "starter_deck": &"standard_issue"}


## A demo Job past the Jack In pick (skipped).
func _job(seed_value: int = 1, version: int = NetworkRoutes.VERSION) -> JobEngine:
	var eng := JobEngine.create(_config(seed_value, version))
	eng.start()
	eng.apply(Commands.pick_data(-1))
	return eng


func _database(eng: JobEngine, category: StringName) -> TargetNode:
	for db in eng.job.level.databases:
		if db.category == category:
			return db
	return null


## Clears the current Server with one Run.
func _clear(eng: JobEngine) -> void:
	var level := eng.job.level
	level.score = level.target_score - 1
	level.main.ice.clear()
	eng.apply(Commands.run(TargetNode.MAIN_ID, [level.hand[0].uid]))


func _breach(eng: JobEngine, db: TargetNode) -> void:
	db.defense = 0
	db.ice.clear()
	db.discovered = true
	db.locked = false
	eng.apply(Commands.run(db.uid, [eng.job.level.hand[0].uid]))


func test_jack_in_offers_three_downloads_before_the_first_server() -> void:
	var eng := JobEngine.create(_config(1, CARD_OFFERS))
	eng.start()
	assert_int(eng.job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	assert_object(eng.job.level).is_null()
	var pending := eng.job.pending_data
	assert_str(String(pending.source)).is_equal("jack_in")
	assert_str(String(pending.operation)).is_equal("download")
	assert_int(pending.options.size()).is_equal(3)
	var kinds: Array = pending.options.map(func(o: Dictionary) -> String: return str(o.keys()[0]))
	assert_array(kinds).contains_exactly(["card", "daemon", "creds"])


func test_jack_in_card_joins_the_deck_before_level_one_is_dealt() -> void:
	var eng := JobEngine.create(_config(1, CARD_OFFERS))
	eng.start()
	var card: CardInstance = eng.job.pending_data.options[0].card
	eng.apply(Commands.pick_data(0))
	assert_int(eng.job.phase).is_equal(JobState.Phase.LEVEL)
	assert_int(eng.job.level_number).is_equal(1)
	assert_int(eng.job.deck.size()).is_equal(19)
	var piles: Array = eng.job.level.hand + eng.job.level.draw_pile
	assert_array(piles).contains([card])


func test_older_route_versions_have_no_jack_in_and_no_categories() -> void:
	var eng := JobEngine.create(_config(1, 4))
	eng.start()
	assert_int(eng.job.phase).is_equal(JobState.Phase.LEVEL)
	for db in eng.job.level.databases:
		assert_str(String(db.category)).is_empty()
		assert_bool(db.locked).is_false()


func test_each_server_has_one_visible_one_encrypted_and_the_rest_hidden() -> void:
	for seed_value in range(1, 30):
		var eng := _job(seed_value)
		var categories := eng.job.level.databases.map(func(d: TargetNode) -> StringName: return d.category)
		assert_int(categories.count(TargetNode.VISIBLE)).is_equal(1)
		assert_int(categories.count(TargetNode.ENCRYPTED)).is_equal(1)
		assert_int(categories.count(TargetNode.HIDDEN)).is_equal(categories.size() - 2)
		assert_int(eng.job.level.live_databases().size()).is_equal(1)


func test_encrypted_database_cannot_be_targeted_until_its_condition_is_met() -> void:
	var eng := _job()
	var db := _database(eng, TargetNode.ENCRYPTED)
	assert_bool(db.discovered).is_true()
	assert_object(eng.job.level.target(db.uid)).is_null()
	db.discover_when = "trace"
	eng.job.trace = DiscoveryRules.HIGH_TRACE
	eng.apply(Commands.discard([eng.job.level.hand[0].uid]))
	assert_bool(db.locked).is_false()
	assert_object(eng.job.level.target(db.uid)).is_same(db)


func test_visible_database_offers_special_cards() -> void:
	var eng := _job()
	_breach(eng, _database(eng, TargetNode.VISIBLE))
	var pending := eng.job.pending_data
	assert_str(String(pending.source)).is_equal("database")
	assert_int(pending.options.size()).is_greater_equal(3)
	for option in pending.options:
		assert_bool((option.card as CardInstance).has_effect()).is_true()
		assert_bool(DemoPool.CARDS.has((option.card as CardInstance).entry_id)).is_true()


func test_encrypted_database_offers_a_daemon_from_the_demo_pool() -> void:
	var eng := _job()
	_breach(eng, _database(eng, TargetNode.ENCRYPTED))
	var option: Dictionary = eng.job.pending_data.options[0]
	assert_bool(DemoPool.daemons(NetworkRoutes.VERSION).has(option.daemon)).is_true()
	eng.apply(Commands.pick_data(0))
	assert_array(eng.job.daemons).contains_exactly([option.daemon])


func test_encrypted_database_pays_creds_when_ram_is_full() -> void:
	var eng := _job()
	eng.job.daemons.assign([&"overclock", &"duo", &"crowbar"])
	_breach(eng, _database(eng, TargetNode.ENCRYPTED))
	assert_bool(eng.job.pending_data.options[0].has("creds")).is_true()


func test_hidden_database_offers_creds_or_trace_recovery() -> void:
	var eng := _job()
	eng.job.trace = 30
	_breach(eng, _database(eng, TargetNode.HIDDEN))
	var options: Array = eng.job.pending_data.options
	assert_int(options.size()).is_equal(2)
	assert_bool(options[0].has("creds")).is_true()
	var before := eng.job.trace
	eng.apply(Commands.pick_data(1))
	assert_int(eng.job.trace).is_equal(before - int(options[1].trace))


func test_clearing_a_server_offers_three_cards_before_the_extraction_choice() -> void:
	var eng := _job(1, CARD_OFFERS)
	_clear(eng)
	assert_int(eng.job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	assert_str(String(eng.job.pending_data.source)).is_equal("clear")
	assert_int(eng.job.pending_data.options.size()).is_equal(3)
	eng.apply(Commands.pick_data(0))
	assert_int(eng.job.phase).is_equal(JobState.Phase.ROUTE)
	assert_int(eng.job.deck.size()).is_equal(19)


func test_a_breach_that_clears_the_server_offers_both_rewards_in_turn() -> void:
	var eng := _job()
	eng.job.level.score = eng.job.level.target_score
	_breach(eng, _database(eng, TargetNode.VISIBLE))
	assert_str(String(eng.job.pending_data.source)).is_equal("database")
	eng.apply(Commands.pick_data(-1))
	assert_str(String(eng.job.pending_data.source)).is_equal("clear")
	eng.apply(Commands.pick_data(-1))
	assert_int(eng.job.phase).is_equal(JobState.Phase.ROUTE)


func test_the_vault_clear_wins_without_another_offer() -> void:
	var eng := _job()
	eng.job.level.index = LevelTable.FINAL_LEVEL
	_clear(eng)
	assert_int(eng.job.phase).is_equal(JobState.Phase.WON)
	assert_bool(eng.job.pending_data.is_empty()).is_true()


func test_offers_replay_identically() -> void:
	var eng := JobEngine.create(_config(7))
	eng.start()
	eng.apply(Commands.pick_data(0))
	_clear_by_play(eng)
	var again := JobEngine.replay(_config(7), JSON.parse_string(JSON.stringify(eng.job.action_log)))
	assert_int(again.digest()).is_equal(eng.digest())


func _clear_by_play(eng: JobEngine) -> void:
	var bot := JobRunner.make_bot("heuristic", 1)
	while eng.job.phase != JobState.Phase.ROUTE and not eng.job.is_over():
		assert_bool(GameEvents.is_rejected(eng.apply(JobRunner._next_command(eng, bot)))).is_false()


func test_demo_targets_are_raised_to_offset_the_rewards() -> void:
	assert_int(_job(1, CARD_OFFERS).job.level.target_score).is_equal(LevelTable.target_of(1, Rewards.TARGET_PCT))
	var old := JobEngine.create(_config(1, 4))
	old.start()
	assert_int(old.job.level.target_score).is_equal(300)


func test_every_ice_has_a_role_and_black_ice_is_a_severity_tag() -> void:
	var expected := {&"tripwire": "Firewall", &"barrier": "Firewall", &"sentry": "Hunter", &"scrambler": "Scrambler",
		&"wraith": "Scrambler", &"tarpit": "Leech", &"leech": "Leech",
		&"kill_switch": "Black ICE Firewall", &"black_ice": "Black ICE Scrambler"}
	for id in IceCatalogue.ids():
		assert_str(IceCatalogue.role_label(id)).is_equal(expected[id])
