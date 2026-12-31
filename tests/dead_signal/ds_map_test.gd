extends DsTestBase


func test_same_seed_same_network() -> void:
	for s in [1, 15, 99999]:
		assert_str(DsMapGen.generate(s).signature()).is_equal(DsMapGen.generate(s).signature())
	assert_str(DsMapGen.generate(1).signature()).is_not_equal(DsMapGen.generate(2).signature())


func test_thousand_seeds_meet_every_guarantee() -> void:
	var bad: Array[String] = []
	for s in range(1, 1001):
		var map := DsMapGen.generate(s)
		if map == null:
			bad.append("seed %d: none" % s)
			continue
		for problem in DsMapGen.validate(map):
			bad.append("seed %d: %s" % [s, problem])
	assert_array(bad).is_empty()


func test_every_location_is_reachable_and_the_vault_is_guarded() -> void:
	for s in range(1, 101):
		var map := DsMapGen.generate(s)
		var full := map.distances(0, false)
		for i in map.nodes.size():
			assert_bool(full.has(i) or map.nodes[i].hidden).is_true()
			if map.nodes[i].type == &"vault":
				for guard in map.neighbors(i):
					assert_bool(guard == 0 or map.nodes[guard].type == &"ice" or map.nodes[guard].type != &"relay").is_true()


func test_validation_rejects_a_boxed_in_start() -> void:
	var map := DsMapGen.generate(3)
	for i in map.neighbors(0):
		map.edges[DsMap.key(0, i)].cut = true
	assert_array(DsMapGen.validate(map)).is_not_empty()


func test_path_stops_at_security_and_uses_it_as_destination() -> void:
	var run := toy_run([&"entry", &"relay", &"firewall", &"relay"])
	assert_array(run.map.path(0, 2, true)).contains_exactly([1, 2])
	assert_array(run.map.path(0, 3, true)).is_empty()
	run.map.nodes[2].done = true
	assert_array(run.map.path(0, 3, true)).contains_exactly([1, 2, 3])


func test_link_geometry() -> void:
	var run := toy_run([&"entry", &"relay", &"relay", &"relay"])
	run.map.add_node(&"relay", Vector2i(1, 1), Vector2i(6, 6))
	assert_bool(run.map.linkable(0, 1)).is_false() # already linked
	assert_bool(run.map.linkable(0, 2)).is_false() # node in between
	assert_bool(run.map.linkable(0, 4)).is_false() # diagonal
	assert_bool(run.map.linkable(1, 4)).is_true()
