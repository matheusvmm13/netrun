extends GdUnitTestSuite


func test_databases_sit_on_the_open_board_with_corner_brackets() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Control
	add_child(screen)
	await get_tree().process_frame
	assert_object(screen.get_node_or_null("Shelf")).is_null()
	assert_object(screen.get_node_or_null("Face")).is_null()
	var zone := screen.get_node("%NodeZone") as Control
	for name in ["Database1", "Database2", "Database3", "Database4"]:
		var db := zone.get_node(name) as DatabaseNode
		assert_float(db.position.y).is_greater_equal(40.0)
		assert_float(db.position.y).is_less(120.0)
		assert_object(db.get_node_or_null("Art")).is_not_null()
	var brackets := zone.get_node("TargetRing") as Control
	assert_bool(brackets.visible).is_true()
	assert_object(brackets.get_script()).is_not_null()


func test_a_guarded_database_swaps_to_the_ice_icon_without_aura_or_seal() -> void:
	var scene := load("res://src/ui/components/database_node.tscn") as PackedScene
	var open := auto_free(scene.instantiate()) as DatabaseNode
	var guarded := auto_free(scene.instantiate()) as DatabaseNode
	add_child(open)
	add_child(guarded)
	for db: DatabaseNode in [open, guarded]:
		db.tier = 2
	guarded.scrape_costs = [40, 50]
	await get_tree().process_frame
	assert_bool(open.is_guarded()).is_false()
	assert_bool(guarded.is_guarded()).is_true()
	assert_object(open.get_node_or_null("Aura")).is_null()
	assert_object(open.get_node_or_null("Seal")).is_null()
	# Defense and ICE stay visible on every Database (constraint-audit fix).
	for db: DatabaseNode in [open, guarded]:
		assert_bool((db.get_node("Defense") as Label).visible).is_true()
		assert_bool((db.get_node("Ice") as Label).visible).is_true()
		assert_str((db.get_node("Defense") as Label).text).starts_with("DEF ")
	assert_str((open.get_node("Ice") as Label).text).is_equal("NO ICE")
	assert_str((guarded.get_node("Ice") as Label).text).is_equal("ICE x2")
	var open_art := (open.get_node("Art") as TextureRect).texture
	var guarded_art := (guarded.get_node("Art") as TextureRect).texture
	assert_object(open_art).is_same(DatabaseNode.OPEN)
	assert_object(guarded_art).is_same(DatabaseNode.GUARDED)
	assert_object(guarded_art).is_not_same(open_art)
	assert_int(guarded.defense()).is_equal(open.defense())


func test_the_gameplay_screen_has_one_guarded_and_one_open_database_and_no_ice_or_server_sprites() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Control
	add_child(screen)
	await get_tree().process_frame
	var guarded := screen.get_node("%NodeZone/Database1") as DatabaseNode
	var open := screen.get_node("%NodeZone/Database2") as DatabaseNode
	assert_array(guarded.scrape_costs).is_equal([40, 50])
	assert_array(open.scrape_costs).is_empty()
	assert_int(screen.get_node("%NodeZone").get_child_count()).is_equal(5)
	assert_bool((screen.get_node("%NodeZone/TargetRing") as Control).get_global_rect().encloses(guarded.get_node("Art").get_global_rect())).is_true()


func test_database_sprites_share_a_native_pixel_grid() -> void:
	assert_vector(DatabaseNode.OPEN.get_size()).is_equal(Vector2(32, 31))
	assert_vector(DatabaseNode.OFFLINE.get_size()).is_equal(DatabaseNode.OPEN.get_size())
	assert_vector(DatabaseNode.OPEN.get_size()).is_equal(DatabaseNode.GUARDED.get_size())


func test_discovery_restores_the_shield_and_scrape_costs() -> void:
	var scene := load("res://src/ui/components/database_node.tscn") as PackedScene
	var db := auto_free(scene.instantiate()) as DatabaseNode
	add_child(db)
	db.scrape_costs = [125, 50]
	db.set_probe_state(DatabaseNode.ProbeState.OFFLINE)
	assert_object(db.get_node("Art").texture).is_same(DatabaseNode.OFFLINE)
	assert_bool(db.get_node("IceCosts").visible).is_false()
	db.set_probe_state(DatabaseNode.ProbeState.ONLINE)
	assert_object(db.get_node("Art").texture).is_same(DatabaseNode.GUARDED)
	assert_bool(db.get_node("IceCosts").visible).is_true()
	assert_str(db.get_node("IceCosts").text).is_equal("125 / 50")
	db.set_guards([])
	assert_object(db.get_node("Art").texture).is_same(DatabaseNode.OPEN)
	assert_bool(db.get_node("IceCosts").visible).is_false()
