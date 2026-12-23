extends GdUnitTestSuite
## Live board: Encrypted Databases are visible and locked; Hidden stay concealed; ICE shows a role.


func _flow() -> RunFlow:
	var flow := auto_free(load("res://src/game/run_flow.tscn").instantiate()) as RunFlow
	add_child(flow)
	await get_tree().process_frame
	flow.start_job(1)
	return flow


func test_encrypted_database_is_visible_and_locked_while_hidden_stays_concealed() -> void:
	var flow := await _flow()
	var game := flow._game
	var job := flow.engine.job
	var encrypted: TargetNode = null
	var hidden: TargetNode = null
	var visible: TargetNode = null
	for db in job.level.databases:
		if db.category == TargetNode.VISIBLE:
			visible = db
		elif db.category == TargetNode.ENCRYPTED:
			encrypted = db
		elif db.category == TargetNode.HIDDEN:
			hidden = db
	assert_object(visible).is_not_null()
	assert_object(encrypted).is_not_null()
	assert_object(hidden).is_not_null()
	var encrypted_node: DatabaseNode = null
	var hidden_node: DatabaseNode = null
	var visible_node: DatabaseNode = null
	for node in game._database_nodes():
		if node.target_uid == encrypted.uid:
			encrypted_node = node
		elif node.target_uid == hidden.uid:
			hidden_node = node
		elif node.target_uid == visible.uid:
			visible_node = node
	assert_bool(visible_node.visible).is_true()
	assert_bool(visible_node.is_offline()).is_false()
	assert_bool(encrypted_node.visible).is_true()
	assert_bool(encrypted_node.is_locked()).is_true()
	assert_str((encrypted_node.get_node("Defense") as Label).text).contains("LOCKED")
	assert_bool(hidden_node.visible).is_false()
	game._select_target(encrypted.uid)
	assert_int(job.level.selected_target).is_not_equal(encrypted.uid)
	assert_int(game._security._strips.size()).is_equal(1)
	assert_str(game._security._strips[0][0]).is_equal("ENCRYPTED")
	assert_str(game._security._strips[0][2]).is_equal(DiscoveryRules.partial(encrypted.discover_when))
	encrypted.discover_when = "echo"
	hidden.discover_when = "trace"
	encrypted.locked = false
	game._refresh_databases([encrypted.uid])
	game._security.reset()
	game._security.forecast(job.level)
	assert_bool(hidden_node.visible).is_false()
	for strip in game._security._strips:
		assert_str(str(strip[0])).is_not_equal("HIDDEN")
		assert_str(str(strip[2])).is_not_equal(DiscoveryRules.label("trace"))


func test_ice_report_shows_role_and_hides_subroutine_until_encounter() -> void:
	var flow := await _flow()
	flow.start_job(2)
	# Transaction Network always has Main ICE. Skip Public Gateway.
	flow.engine.job.level.score = flow.engine.job.level.target_score
	flow.engine.job.phase = JobState.Phase.ROUTE
	flow.engine.job.level.cleared = true
	flow.engine.job.levels_cleared = 1
	flow.engine.apply(Commands.go_deeper())
	flow._open_level()
	var ice: IceInstance = flow.engine.job.level.main.ice[0]
	flow._relay.contact(flow.engine.job, flow.engine.job.level.main, flow.profile)
	var text := ""
	for child in flow._relay.column.get_children():
		if child is Label:
			text += (child as Label).text + "\n"
	assert_str(text).contains(ice.ice_name)
	assert_str(text).contains(IceCatalogue.role_label(IceCatalogue.role(ice.ice_id)))
	assert_str(text).contains("Subroutines unknown until encounter")
	assert_str(text).not_contains("Mult -1")
	flow.profile.remember("ice_sub", str(ice.ice_id))
	flow._relay.contact(flow.engine.job, flow.engine.job.level.main, flow.profile)
	text = ""
	for child in flow._relay.column.get_children():
		if child is Label:
			text += (child as Label).text + "\n"
	assert_str(text).contains(TooltipContent.routine(ice.subs[0], flow.engine.job.level.target_score))
