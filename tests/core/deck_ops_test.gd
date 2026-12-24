extends GdUnitTestSuite
## Phase 5a spike: Patch and Overwrite change one card in place.


func _engine(seed_value := 15, on := true) -> JobEngine:
	var eng := JobEngine.create({"seed": seed_value, "protocols": true, "rig": true, "routes": true,
		"route_version": NetworkRoutes.VERSION, "unlock_all": false, "starter_deck": &"standard_issue", "deck_ops": on})
	eng.start()
	eng.apply(Commands.pick_data(-1))
	return eng


func _breach(eng: JobEngine, category: StringName) -> void:
	var level := eng.job.level
	for db in level.databases:
		if db.category == category:
			db.locked = false
			db.discovered = true
			db.defense = 0
			db.ice.clear()
			eng.apply(Commands.run_with_scrape(db.uid, [level.hand[0].uid], []))
			return


func _uids(cards: Array) -> Array:
	return cards.map(func(c: CardInstance) -> int: return c.uid)


func _index(eng: JobEngine, key: String) -> int:
	var options: Array = eng.job.pending_data.options
	for i in options.size():
		if options[i].has(key):
			return i
	return -1


func test_visible_offers_patches_and_encrypted_offers_overwrites() -> void:
	for seed_value in range(1, 21):
		var eng := _engine(seed_value)
		_breach(eng, TargetNode.VISIBLE)
		var kinds: Array = eng.job.pending_data.options.map(func(o: Dictionary) -> String: return o.keys()[0])
		assert_array(kinds).contains_exactly(["patch", "patch", "card"])
		for option: Dictionary in eng.job.pending_data.options:
			assert_array(DeckOps.NEVER_PATCHED).not_contains([option.get("patch", &"")])
		eng = _engine(seed_value)
		_breach(eng, TargetNode.ENCRYPTED)
		assert_int(eng.job.pending_data.options.filter(func(o: Dictionary) -> bool: return o.has("overwrite")).size()).is_equal(2)


func test_patch_keeps_rank_protocol_place_and_deck_size() -> void:
	var eng := _engine()
	_breach(eng, TargetNode.VISIBLE)
	var card: CardInstance = eng.job.level.hand.filter(func(c: CardInstance) -> bool: return not c.has_effect())[0]
	var before := [card.rank, card.suit, eng.job.level.hand.find(card)]
	var deck := _uids(eng.job.deck)
	var effect: StringName = eng.job.pending_data.options[0].patch
	var events := eng.apply(Commands.pick_data(0, card.uid))
	assert_bool(GameEvents.is_rejected(events)).is_false()
	assert_array([card.rank, card.suit, eng.job.level.hand.find(card)]).is_equal(before)
	assert_str(String(card.effect_id)).is_equal(String(effect))
	assert_array(_uids(eng.job.deck)).is_equal(deck)
	assert_str(CardCatalogue.special_name(card)).contains("Patch")


func test_overwrite_swaps_the_card_and_keeps_the_deck_size() -> void:
	var eng := _engine()
	_breach(eng, TargetNode.ENCRYPTED)
	var index := _index(eng, "overwrite")
	var id: StringName = eng.job.pending_data.options[index].overwrite
	var card: CardInstance = eng.job.level.hand[0]
	var deck := _uids(eng.job.deck)
	eng.apply(Commands.pick_data(index, card.uid))
	assert_str(String(card.entry_id)).is_equal(String(id))
	assert_int(card.rank).is_equal(int(CardCatalogue.entry(id).rank))
	assert_array(_uids(eng.job.deck)).is_equal(deck)


func test_a_bad_choice_is_refused_and_changes_nothing() -> void:
	var eng := _engine()
	_breach(eng, TargetNode.VISIBLE)
	var before := eng.digest()
	var special: CardInstance = eng.job.deck[0]
	for uid in [-1, 99999]:
		assert_bool(GameEvents.is_rejected(eng.apply(Commands.pick_data(0, uid)))).is_true()
	assert_int(eng.digest()).is_equal(before)
	special.effect_id = &"breaker"
	assert_bool(GameEvents.is_rejected(eng.apply(Commands.pick_data(0, special.uid)))).is_true()


func test_changes_replay_and_show_in_the_digest() -> void:
	var patched := 0
	for seed_value in range(1, 31):
		var eng := _engine(seed_value)
		var level := eng.job.level
		var db: TargetNode = level.databases.filter(func(d: TargetNode) -> bool: return d.category == TargetNode.VISIBLE)[0]
		var play: Dictionary = PlayFinder.best_plays(eng.job, db, PlayFinder.subsets(level.hand, true))[0]
		eng.apply(Commands.run_with_scrape(db.uid, PlayFinder.uids(play.cards), []))
		if not eng.job.pending_data.is_empty() and _index(eng, "patch") >= 0:
			var plain := eng.digest()
			var target: CardInstance = eng.job.deck.filter(func(c: CardInstance) -> bool: return not c.has_effect())[0]
			eng.apply(Commands.pick_data(_index(eng, "patch"), target.uid))
			assert_int(eng.digest()).is_not_equal(plain)
			patched += 1
		assert_int(JobEngine.replay(eng.config, eng.job.action_log).digest()).is_equal(eng.digest())
	assert_int(patched).is_greater(3)


func test_normal_jobs_never_see_the_new_rewards() -> void:
	var eng := _engine(15, false)
	_breach(eng, TargetNode.VISIBLE)
	assert_int(_index(eng, "patch")).is_equal(-1)
