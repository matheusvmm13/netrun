extends GdUnitTestSuite


func _demo(seed_value: int = 1) -> JobEngine:
	var engine := JobEngine.create({
		"seed": seed_value, "protocols": true, "rig": true, "routes": true,
		"route_version": NetworkRoutes.VERSION, "unlock_all": false,
	})
	engine.start()
	return engine


func test_demo_job_is_one_aurum_trust_contract() -> void:
	var engine := _demo()
	assert_str(engine.job.level.level_name).is_equal("Public Gateway")
	assert_str(Protocols.corp_name(engine.job, 1)).is_equal("Aurum Trust")
	assert_int(engine.job.deck.size()).is_equal(18)
	for card in engine.job.deck:
		assert_str(str(card.effect_id)).is_equal("")
	assert_int(engine.job.level.databases.size()).is_equal(3)
	assert_int(engine.job.level.live_databases().size()).is_equal(1)
	var hidden := 0
	var encrypted := 0
	for db in engine.job.level.databases:
		if db.category == TargetNode.HIDDEN:
			hidden += 1
			assert_bool(db.discovered).is_false()
			assert_str(db.discover_when).is_not_empty()
		elif db.category == TargetNode.ENCRYPTED:
			encrypted += 1
			assert_bool(db.discovered).is_true()
			assert_bool(db.locked).is_true()
			assert_str(db.discover_when).is_not_empty()
	assert_int(hidden).is_equal(1)
	assert_int(encrypted).is_equal(1)


func test_main_damage_does_not_reveal_a_hidden_database() -> void:
	var engine := _demo(3)
	var hidden: TargetNode = engine.job.level.next_undiscovered()
	assert_object(hidden).is_not_null()
	var cards: Array = engine.job.level.hand.slice(0, 1)
	engine.apply(Commands.run(TargetNode.MAIN_ID, [cards[0].uid]))
	assert_bool(hidden.discovered).is_false()


func test_go_deeper_opens_the_market_only_after_the_second_layer() -> void:
	var engine := _demo(7)
	engine.job.level.score = engine.job.level.target_score
	engine.job.phase = JobState.Phase.ROUTE
	engine.job.level.cleared = true
	engine.job.level_number = 1
	engine.job.levels_cleared = 1
	var first := engine.apply(Commands.go_deeper())
	assert_bool(GameEvents.is_rejected(first)).is_false()
	assert_int(engine.job.level_number).is_equal(2)
	assert_int(engine.job.phase).is_equal(JobState.Phase.LEVEL)
	engine.job.phase = JobState.Phase.ROUTE
	engine.job.level.cleared = true
	engine.job.level_number = 2
	var second := engine.apply(Commands.go_deeper())
	assert_bool(GameEvents.is_rejected(second)).is_false()
	assert_int(engine.job.phase).is_equal(JobState.Phase.SHOP)
