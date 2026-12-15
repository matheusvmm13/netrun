extends GdUnitTestSuite
## The numbers shown in the HUD mockup (score rail, Database tooltips, pay prompt) are the numbers the engine computes
## for the sample run, so the mockup never teaches a wrong score formula.

const COMPONENTS := "res://src/ui/components/"
const LEVEL_TARGET := 520


func _sample() -> Dictionary:
	var job: JobState = TestFixtures.job(["cache_line"])
	var level: LevelState = TestFixtures.level(LEVEL_TARGET)
	var tripwire: IceInstance = TestFixtures.ice(&"tripwire", 100, LEVEL_TARGET)
	var tarpit: IceInstance = TestFixtures.ice(&"tarpit", 101, LEVEL_TARGET)
	var guarded: TargetNode = TestFixtures.database(1, 2, LEVEL_TARGET, [tripwire, tarpit])
	var bare: TargetNode = TestFixtures.database(2, 2, LEVEL_TARGET, [])
	level.databases.append(guarded)
	var plays := ["KS", "TS", "7S", "3D:chameleon", "5S"]
	return {
		"with_ice": TestFixtures.compute(job, level, guarded, plays),
		"without_ice": TestFixtures.compute(job, level, bare, plays),
		"tripwire": tripwire,
		"defense": guarded.defense,
	}


func _text(scene_path: String, node_path: String) -> String:
	var scene := auto_free(load(scene_path).instantiate()) as Node
	return (scene.get_node(node_path) as Label).text


func _screen_text(screen: Node, node_path: String) -> String:
	return (screen.get_node(node_path) as Label).text


func test_the_engine_agrees_with_the_sample_run() -> void:
	var s := _sample()
	var bare: RunComputation = s["without_ice"]
	var hit: RunComputation = s["with_ice"]
	assert_int(bare.combo).is_equal(Combos.FLUSH)
	assert_int(bare.points).is_equal(90)
	assert_float(bare.mult).is_equal(4.0)
	assert_int(bare.hand_score).is_equal(360)
	assert_int(hit.points).is_equal(85)
	assert_int(hit.hand_score).is_equal(340)
	assert_int(bare.hand_score - hit.hand_score).is_equal(20)


func test_scrape_and_overflow_match_the_pay_prompt() -> void:
	var s := _sample()
	var hit: RunComputation = s["with_ice"]
	var tripwire: IceInstance = s["tripwire"]
	assert_int(s["defense"]).is_equal(180)
	assert_int(tripwire.scrape_cost).is_equal(40)
	var net: int = hit.hand_score - tripwire.scrape_cost
	assert_int(net).is_equal(300)
	assert_int(net - int(s["defense"])).is_equal(120)
	assert_str(_text(COMPONENTS + "pay_scrape_prompt.tscn", "Slide/NetValue")).is_equal(str(net))
	assert_str(_text(COMPONENTS + "pay_scrape_prompt.tscn", "Slide/Breach")).ends_with("+120")


func test_the_rail_shows_the_engine_hand_name_points_and_mult_and_nothing_else() -> void:
	var s := _sample()
	var hit: RunComputation = s["with_ice"]
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Node
	add_child(screen)
	await get_tree().process_frame
	assert_str(_screen_text(screen, "ScoreRail/Hand/HandName")).is_equal(Combos.combo_name(hit.combo))
	assert_str(_screen_text(screen, "ScoreRail/Hand/PointsValue")).is_equal(str(hit.points))
	assert_str(_screen_text(screen, "ScoreRail/Hand/MultValue")).is_equal(str(int(hit.mult)))
	assert_int(hit.points * int(hit.mult)).is_equal(hit.hand_score)
	assert_str(_screen_text(screen, "ScoreRail/ServerName")).is_equal("Main Server")
	assert_str(_screen_text(screen, "ScoreRail/TargetValue")).is_equal(str(LEVEL_TARGET))
	assert_str(_screen_text(screen, "ScoreRail/ScoreValue")).is_equal("240")
	var names: Array[String] = []
	for child in screen.get_node("ScoreRail").get_children():
		names.append(child.name)
	for gone in ["Preview", "Server", "Math", "ScoreBar", "RuleChip", "DeckBack", "LevelName"]:
		assert_bool(names.has(gone)).override_failure_message("%s should be gone from the rail" % gone).is_false()
	assert_bool(screen.get_node("ScoreRail").find_children("*", "ProgressBar", true, false).is_empty()).is_true()
