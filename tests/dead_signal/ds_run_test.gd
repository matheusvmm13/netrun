extends DsTestBase
## Movement, Trace, the Hunter, hacking and the Daemons that act on the map.


func test_each_step_costs_one_and_reading_costs_nothing() -> void:
	var run := toy_run([&"entry", &"relay", &"relay"])
	run.route_to(2)
	run.preview([])
	assert_int(run.trace).is_equal(0)
	assert_str(run.step(1)).is_empty()
	assert_int(run.trace).is_equal(1)
	assert_str(run.step(1)).is_not_empty()
	assert_int(run.trace).is_equal(1)


func test_ghost_makes_every_fourth_step_free() -> void:
	var run := toy_run([&"entry", &"relay"])
	run.daemons.assign([&"ghost"])
	assert_int(run.move_cost(8)).is_equal(6)
	for i in 4:
		run.step(1 - run.player)
	assert_int(run.trace).is_equal(3)


func test_radar_widens_discovery() -> void:
	var run := toy_run([&"entry", &"relay"])
	var base := run.radius()
	run.daemons.assign([&"radar"])
	assert_int(run.radius()).is_equal(base + DsBalance.RADAR_BONUS)


func test_thresholds_fire_once_with_consequences() -> void:
	var run := DsRun.new(4)
	var base := run.target_for(&"firewall")
	run.debug_trace(15)
	assert_array(run.thresholds_hit).contains_exactly([25])
	assert_int(run.target_for(&"firewall")).is_equal(base + DsBalance.MONITOR_TARGET_BONUS)
	var walls := run.map.nodes.filter(func(n): return n.type == &"firewall").size()
	run.debug_trace(15)
	assert_int(run.map.nodes.filter(func(n): return n.type == &"firewall").size()).is_greater(walls)
	run.debug_trace(15)
	assert_int(run.cut_cost()).is_equal(DsBalance.COST_CUT + 1)
	assert_int(run.map.distances(run.player).size()).is_greater_equal(run.map.nodes.filter(func(n): return not n.hidden).size())
	assert_bool(run.deployed()).is_false()
	run.debug_trace(15)
	assert_bool(run.deployed()).is_true()
	assert_int(run.map.distances(run.player)[run.hunter_at]).is_greater_equal(DsBalance.HUNTER_SPAWN_MIN_STEPS)


func _hunted(length: int) -> DsRun:
	var types: Array = [&"entry"]
	for i in length - 1:
		types.append(&"relay")
	var run := toy_run(types)
	run.trace = DsBalance.TRACE_BUDGET
	run.thresholds_hit.assign([25, 50, 75, 100])
	run.hunter_at = length - 1
	return run


func test_hunter_moves_every_second_tick_and_proxy_slows_it() -> void:
	var run := _hunted(9)
	run.debug_trace(4)
	assert_int(run.hunter_at).is_equal(6)
	run = _hunted(9)
	run.daemons.assign([&"proxy"])
	run.debug_trace(6)
	assert_int(run.hunter_at).is_equal(6)


func test_hunter_catches_and_pursuit_cannot_be_dragged_out() -> void:
	var run := _hunted(30)
	var ticks := 0
	while run.enc == null and ticks < 60:
		run.debug_trace(1)
		ticks += 1
	assert_object(run.enc).is_not_null()
	assert_str(String(run.enc.kind)).is_equal("hunter")
	assert_int(ticks).is_less(40)


func test_hunter_reroutes_after_a_cut_and_a_link() -> void:
	var run := _hunted(5)
	run.map.add_node(&"relay", Vector2i(0, 1), Vector2i(2, 6))
	run.map.add_node(&"relay", Vector2i(4, 1), Vector2i(18, 6))
	assert_int(run.hunter_next()).is_equal(3)
	# a new shortcut pulls it onto the lower row
	run.map.add_edge(0, 5, false, false)
	run.map.add_edge(5, 6, false, false)
	run.map.add_edge(6, 4, false, false)
	assert_int(run.hunter_next()).is_equal(6)
	# cutting that row sends it back the long way
	run.map.edges[DsMap.key(5, 6)].cut = true
	assert_int(run.hunter_next()).is_equal(3)


func test_isolated_hunter_reconnects_after_a_delay() -> void:
	var run := _hunted(5)
	run.map.edges[DsMap.key(3, 4)].cut = true
	run.debug_trace(DsBalance.HUNTER_RECONNECT - 1)
	assert_int(run.hunter_next()).is_equal(-1)
	run.debug_trace(1)
	assert_int(run.hunter_next()).is_equal(3)


func test_link_and_cut_need_a_router_and_never_strand() -> void:
	var run := toy_run([&"router", &"relay", &"relay"])
	assert_str(run.cut_check(0, 1)).contains("strand")
	run.map.add_node(&"relay", Vector2i(0, 1), Vector2i(2, 6))
	run.map.add_node(&"relay", Vector2i(1, 1), Vector2i(6, 6))
	for n in run.map.nodes:
		n.seen = true
	assert_str(run.link(3, 4)).is_empty()
	assert_int(run.trace).is_equal(DsBalance.COST_LINK)
	run.map.add_edge(0, 3)
	run.map.add_edge(1, 4)
	assert_str(run.cut(0, 1)).is_empty()
	assert_int(run.trace).is_equal(DsBalance.COST_LINK + DsBalance.COST_CUT)
	run.player = 1
	assert_str(run.command_block(&"cut")).contains("Router")
	assert_str(run.command_block(&"link")).contains("Router")


func test_tunnel_gives_a_free_link_anywhere() -> void:
	var run := toy_run([&"entry", &"relay"])
	run.map.add_node(&"relay", Vector2i(0, 1), Vector2i(2, 6))
	run.map.add_node(&"relay", Vector2i(1, 1), Vector2i(6, 6))
	run.map.add_edge(1, 3)
	run.daemons.assign([&"tunnel"])
	for i in DsBalance.TUNNEL_EVERY:
		run.step(1 - run.player)
	assert_int(run.tunnel_charges).is_equal(1)
	var trace := run.trace
	run.map.nodes[2].seen = true
	run.map.nodes[3].seen = true
	assert_str(run.link(0, 2)).is_empty()
	assert_int(run.trace).is_equal(trace)
	assert_int(run.tunnel_charges).is_equal(0)


func test_backlash_counts_each_original_link_once() -> void:
	var run := toy_run([&"router", &"relay"])
	run.map.add_node(&"relay", Vector2i(0, 1), Vector2i(2, 6))
	run.map.add_node(&"relay", Vector2i(1, 1), Vector2i(6, 6))
	run.map.add_edge(0, 2)
	run.map.add_edge(2, 3)
	run.map.add_edge(1, 3)
	for n in run.map.nodes:
		n.seen = true
	run.daemons.assign([&"backlash"])
	for i in 3:
		assert_str(run.cut(0, 1)).is_empty()
		assert_str(run.link(0, 1)).is_empty()
	assert_float(run.backlash_bonus()).is_equal(DsBalance.BACKLASH_STEP)


func test_scan_reveals_hidden_links() -> void:
	var run := toy_run([&"entry", &"relay"])
	run.map.add_node(&"cache", Vector2i(0, 1), Vector2i(2, 6))
	run.map.add_edge(0, 2, true)
	run.map.nodes[2].hidden = true
	run.map.nodes[2].seen = false
	assert_str(run.scan()).is_empty()
	assert_bool(run.map.has_link(0, 2)).is_true()
	assert_bool(run.map.nodes[2].seen).is_true()
	assert_str(run.scan()).is_not_empty()


func test_backdoor_jump_arms_zero_day_for_one_hand() -> void:
	var run := toy_run([&"entry", &"relay", &"relay", &"relay", &"firewall"])
	run.map.nodes[3].type = &"router"
	run.map.nodes[3].seen = true
	run.backdoors.assign([0, 3])
	run.daemons.assign([&"zeroday"])
	assert_str(run.backdoor(3)).is_empty()
	assert_int(run.trace).is_equal(DsBalance.COST_BACKDOOR)
	run.offer = {}
	run.step(4)
	var uids := deal(run, "KS KH 2D 3C 4S 5H 7D 9C")
	assert_int(run.preview([uids[0], uids[1]]).total).is_equal((10 + 20 + 10) * 2 * 3) # the King of Spades hits the weak suit
	run.play([uids[0], uids[1]])
	assert_bool(run.zero_day_armed).is_false()
