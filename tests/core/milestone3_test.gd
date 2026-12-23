extends GdUnitTestSuite
## Demo v0.2 milestone 3: Database categories, initial rewards, ICE roles.


func _demo(seed_value: int = 1) -> JobEngine:
	var engine := JobEngine.create({
		"seed": seed_value, "protocols": true, "rig": true, "routes": true,
		"route_version": NetworkRoutes.VERSION, "unlock_all": false,
	})
	engine.start()
	return engine


func _by_category(level: LevelState, category: StringName) -> Array[TargetNode]:
	var out: Array[TargetNode] = []
	for db in level.databases:
		if db.category == category:
			out.append(db)
	return out


func test_demo_layers_split_databases_into_visible_encrypted_and_hidden() -> void:
	var engine := _demo(1)
	var level := engine.job.level
	assert_int(level.databases.size()).is_equal(3)
	assert_int(_by_category(level, TargetNode.VISIBLE).size()).is_equal(1)
	assert_int(_by_category(level, TargetNode.ENCRYPTED).size()).is_equal(1)
	assert_int(_by_category(level, TargetNode.HIDDEN).size()).is_equal(1)
	assert_int(level.live_databases().size()).is_equal(1)
	var visible: TargetNode = _by_category(level, TargetNode.VISIBLE)[0]
	var encrypted: TargetNode = _by_category(level, TargetNode.ENCRYPTED)[0]
	var hidden: TargetNode = _by_category(level, TargetNode.HIDDEN)[0]
	assert_bool(visible.discovered).is_true()
	assert_bool(visible.locked).is_false()
	assert_str(visible.discover_when).is_empty()
	assert_bool(encrypted.discovered).is_true()
	assert_bool(encrypted.locked).is_true()
	assert_str(encrypted.discover_when).is_not_empty()
	assert_str(DiscoveryRules.partial(encrypted.discover_when)).is_not_empty()
	assert_bool(hidden.discovered).is_false()
	assert_str(hidden.discover_when).is_not_empty()
	assert_object(level.target(visible.uid)).is_not_null()
	assert_object(level.target(encrypted.uid)).is_null()
	assert_object(level.target(hidden.uid)).is_null()


func test_later_layers_keep_one_visible_database_and_do_not_require_every_hidden() -> void:
	for index in [1, 2, 3, 4]:
		var engine := _demo(4)
		if index > 1:
			engine.job.level_number = index - 1
			engine.job.levels_cleared = index - 1
			engine.job.phase = JobState.Phase.ROUTE
			engine.job.level.cleared = true
			engine.job.level.score = engine.job.level.target_score
			engine.apply(Commands.go_deeper())
			if engine.job.phase == JobState.Phase.SHOP:
				engine.apply(Commands.next_level())
		var level := engine.job.level
		assert_int(level.index).is_equal(index)
		assert_int(_by_category(level, TargetNode.VISIBLE).size()).is_equal(1)
		assert_int(_by_category(level, TargetNode.ENCRYPTED).size()).is_equal(1)
		assert_int(_by_category(level, TargetNode.HIDDEN).size()).is_greater_equal(1)
		assert_int(level.live_databases().size()).is_equal(1)


func test_encrypted_unlocks_on_its_condition_and_hidden_stays_concealed() -> void:
	var engine := _demo(3)
	var encrypted: TargetNode = _by_category(engine.job.level, TargetNode.ENCRYPTED)[0]
	var hidden: TargetNode = _by_category(engine.job.level, TargetNode.HIDDEN)[0]
	encrypted.discover_when = "echo"
	hidden.discover_when = "trace"
	var echo: Array[CardInstance] = []
	for a in engine.job.level.hand:
		for b in engine.job.level.hand:
			if a.uid != b.uid and a.rank == b.rank:
				echo = [a, b]
				break
		if echo.size() == 2:
			break
	assert_int(echo.size()).override_failure_message("seed 3 opening hand has no Echo").is_equal(2)
	var events := engine.apply(Commands.run(TargetNode.MAIN_ID, [echo[0].uid, echo[1].uid]))
	assert_bool(GameEvents.is_rejected(events)).is_false()
	assert_bool(encrypted.locked).is_false()
	assert_object(engine.job.level.target(encrypted.uid)).is_not_null()
	assert_bool(hidden.discovered).is_false()
	assert_object(engine.job.level.target(hidden.uid)).is_null()


func test_main_damage_alone_does_not_reveal_hidden_or_unlock_encrypted() -> void:
	var engine := _demo(3)
	var encrypted: TargetNode = _by_category(engine.job.level, TargetNode.ENCRYPTED)[0]
	var hidden: TargetNode = _by_category(engine.job.level, TargetNode.HIDDEN)[0]
	encrypted.discover_when = "full_house"
	hidden.discover_when = "stream"
	var card: CardInstance = engine.job.level.hand[0]
	engine.apply(Commands.run(TargetNode.MAIN_ID, [card.uid]))
	assert_bool(encrypted.locked).is_true()
	assert_bool(hidden.discovered).is_false()


func test_visible_database_offers_special_cards_before_the_market() -> void:
	var engine := _demo(1)
	var visible: TargetNode = engine.job.level.live_databases()[0]
	visible.defense = 1
	visible.ice.clear()
	var cards: Array = engine.job.level.hand.slice(0, 5)
	var uids: Array = cards.map(func(c: CardInstance) -> int: return c.uid)
	engine.apply(Commands.run(visible.uid, uids))
	assert_int(engine.job.phase).is_equal(JobState.Phase.AWAITING_DATA)
	assert_str(str(engine.job.pending_data.get("kind", ""))).is_equal("specials")
	var offer: Array = engine.job.pending_data["cards"]
	assert_int(offer.size()).is_greater_equal(3)
	for card in offer:
		assert_bool(card.has_effect()).is_true()
	engine.apply(Commands.pick_data(0))
	assert_int(engine.job.daemons.size()).is_equal(0)
	assert_int(engine.job.deck.size()).is_equal(19)


func test_encrypted_and_hidden_rewards_are_daemon_creds_or_trace() -> void:
	var kinds := {}
	for seed_value in range(1, 24):
		var engine := _demo(seed_value)
		for db in engine.job.level.databases:
			if db.category == TargetNode.VISIBLE:
				continue
			db.discovered = true
			db.locked = false
			db.defense = 1
			db.ice.clear()
			engine.job.level.score = 0
			engine.job.phase = JobState.Phase.LEVEL
			engine.job.pending_data = {}
			var cards: Array = engine.job.level.hand.slice(0, mini(5, engine.job.level.hand.size()))
			if cards.is_empty():
				continue
			var uids: Array = cards.map(func(c: CardInstance) -> int: return c.uid)
			engine.apply(Commands.run(db.uid, uids))
			if engine.job.pending_data.is_empty():
				continue
			var kind := str(engine.job.pending_data.get("kind", ""))
			kinds[kind] = true
			assert_bool(kind in ["specials", "daemon", "creds", "trace"]).is_true()
			if kind == "specials":
				for card in engine.job.pending_data["cards"]:
					assert_bool(card.has_effect()).is_true()
			engine.apply(Commands.pick_data(-1))
			if engine.job.level.runs_left <= 1:
				break
	assert_bool(kinds.has("daemon")).is_true()
	assert_bool(kinds.has("creds") or kinds.has("trace")).is_true()


func test_trace_reward_recovers_trace_without_rewriting_run_trace() -> void:
	var engine := _demo(2)
	engine.job.trace = 40
	var before_base := RigRules.base_trace(engine.job, 1)
	var hidden: TargetNode = _by_category(engine.job.level, TargetNode.HIDDEN)[0]
	hidden.discovered = true
	hidden.locked = false
	hidden.defense = 1
	hidden.ice.clear()
	hidden.reward_kind = &"trace"
	var cards: Array = engine.job.level.hand.slice(0, 5)
	var uids: Array = cards.map(func(c: CardInstance) -> int: return c.uid)
	engine.apply(Commands.run(hidden.uid, uids))
	assert_str(str(engine.job.pending_data.get("kind", ""))).is_equal("trace")
	var trace_at_offer := engine.job.trace
	engine.apply(Commands.pick_data(0))
	assert_int(engine.job.trace).is_equal(maxi(0, trace_at_offer - DatabaseRewards.TRACE_RECOVER))
	assert_int(RigRules.base_trace(engine.job, 1)).is_equal(before_base)


func test_daemon_reward_installs_before_the_market() -> void:
	var engine := _demo(5)
	var encrypted: TargetNode = _by_category(engine.job.level, TargetNode.ENCRYPTED)[0]
	encrypted.locked = false
	encrypted.defense = 1
	encrypted.ice.clear()
	encrypted.reward_kind = &"daemon"
	var cards: Array = engine.job.level.hand.slice(0, 5)
	var uids: Array = cards.map(func(c: CardInstance) -> int: return c.uid)
	engine.apply(Commands.run(encrypted.uid, uids))
	assert_str(str(engine.job.pending_data.get("kind", ""))).is_equal("daemon")
	var daemon_id: StringName = engine.job.pending_data["daemon"]
	assert_bool(DaemonCatalogue.DEFS.has(daemon_id)).is_true()
	engine.apply(Commands.pick_data(0))
	assert_bool(engine.job.daemons.has(daemon_id)).is_true()
	assert_int(engine.job.level_number).is_equal(1)


func test_existing_ice_are_classified_into_the_five_roles() -> void:
	var roles := {}
	var names := {
		&"tripwire": "Tripwire", &"sentry": "Sentry", &"tarpit": "Tarpit",
		&"barrier": "Barrier", &"scrambler": "Scrambler", &"leech": "Leech",
		&"wraith": "Wraith", &"kill_switch": "Kill Switch", &"black_ice": "Black Ice",
	}
	for ice_id in IceCatalogue.ids():
		var role: StringName = IceCatalogue.role(ice_id)
		assert_bool(role in IceCatalogue.ROLES).override_failure_message(str(ice_id)).is_true()
		roles[role] = true
		assert_str(IceCatalogue.role_label(role)).is_not_empty()
		assert_str(str(IceCatalogue.def(ice_id)["name"])).override_failure_message(str(ice_id)).is_equal(str(names[ice_id]))
	for needed in IceCatalogue.ROLES:
		assert_bool(roles.has(needed)).override_failure_message("missing role %s" % needed).is_true()
	assert_str(str(IceCatalogue.role(&"black_ice"))).is_equal("black_ice")
	assert_str(str(IceCatalogue.role(&"leech"))).is_equal("leech")
	assert_str(str(IceCatalogue.role(&"scrambler"))).is_equal("scrambler")
	assert_str(str(IceCatalogue.def(&"wraith")["name"])).is_equal("Wraith")
	assert_str(str(IceCatalogue.def(&"barrier")["name"])).is_equal("Barrier")


func test_legacy_jobs_keep_probe_and_card_offers() -> void:
	var engine := JobEngine.create({"seed": 1, "starter_deck": &"standard_issue", "unlock_all": false})
	engine.start()
	assert_int(engine.job.level.live_databases().size()).is_equal(1)
	var hidden: TargetNode = engine.job.level.next_undiscovered()
	assert_object(hidden).is_not_null()
	assert_str(hidden.category).is_equal("")
	var cards: Array = engine.job.level.hand.slice(0, 1)
	engine.apply(Commands.run(TargetNode.MAIN_ID, [cards[0].uid]))
	assert_bool(hidden.discovered).is_true()
