extends GdUnitTestSuite
## The numbers shown in the HUD mockup (preview strip, left panel, pay prompt) are the numbers the engine computes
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


func test_the_preview_strip_reads_base_minus_ice_equals_hand_score() -> void:
	var s := _sample()
	var bare: RunComputation = s["without_ice"]
	var hit: RunComputation = s["with_ice"]
	var strip := COMPONENTS + "preview_strip.tscn"
	assert_str(_text(strip, "Bg/Base")).is_equal(str(bare.hand_score))
	assert_str(_text(strip, "Bg/IceTag")).is_equal("ICE")
	assert_str(_text(strip, "Bg/IceNum")).is_equal(str(bare.hand_score - hit.hand_score))
	assert_str(_text(strip, "Bg/Score")).is_equal(str(hit.hand_score))
	var packed := load(strip) as PackedScene
	var node := auto_free(packed.instantiate()) as Node
	var minus := node.get_node("Bg/Minus") as ColorRect
	assert_vector(minus.size).is_equal(Vector2(7, 2))
	assert_bool(node.has_node("Bg/IceArrow1")).is_false()
	assert_bool(_text(strip, "Bg/Breach").ends_with("+120")).is_true()


func test_the_left_panel_and_pay_prompt_show_the_same_run() -> void:
	var s := _sample()
	var bare: RunComputation = s["without_ice"]
	assert_str(_text(COMPONENTS + "left_panel.tscn", "Math/PointsValue")).is_equal(str(bare.points))
	assert_str(_text(COMPONENTS + "left_panel.tscn", "Math/MultValue")).is_equal(str(int(bare.mult)))
	assert_str(_text(COMPONENTS + "left_panel.tscn", "Math/HandName")).is_equal(Combos.combo_name(bare.combo))
	assert_str(_text(COMPONENTS + "pay_scrape_prompt.tscn", "Slide/NetValue")).is_equal("300")
	assert_str(_text(COMPONENTS + "pay_scrape_prompt.tscn", "Slide/Breach")).ends_with("+120")
