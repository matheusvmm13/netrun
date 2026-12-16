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


func test_the_rail_previews_only_the_engine_hand_name() -> void:
	var s := _sample()
	var hit: RunComputation = s["with_ice"]
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Node
	add_child(screen)
	await get_tree().process_frame
	assert_str(_screen_text(screen, "ScoreRail/Hand/HandName")).is_equal(Combos.combo_name(hit.combo))
	var hand := screen.get_node("ScoreRail/Hand")
	assert_int(hand.find_children("*", "Label", true, false).size()).is_equal(1)
	for removed in ["PointsValue", "MultValue", "Times"]:
		assert_object(hand.get_node_or_null(removed)).is_null()
	assert_int(hit.points * int(hit.mult)).is_equal(hit.hand_score)
	assert_str(_screen_text(screen, "ScoreRail/ServerName")).is_equal("NightMarket Core")
	assert_str(_screen_text(screen, "ScoreRail/TargetValue")).is_equal(str(LEVEL_TARGET))
	assert_str(_screen_text(screen, "ScoreRail/ScoreValue")).is_equal("240")
	var names: Array[String] = []
	for child in screen.get_node("ScoreRail").get_children():
		names.append(child.name)
	for gone in ["Preview", "Server", "Math", "ScoreBar", "RuleChip", "DeckBack", "LevelName"]:
		assert_bool(names.has(gone)).override_failure_message("%s should be gone from the rail" % gone).is_false()
	assert_bool(screen.get_node("ScoreRail").find_children("*", "ProgressBar", true, false).is_empty()).is_true()


func test_the_rail_shows_the_fixture_main_server_name_without_the_rule_line() -> void:
	var s: Dictionary = InPcSample.make()
	var level: LevelState = s["level"]
	assert_str(level.main.node_name).is_equal(level.level_name)
	assert_str(level.level_name).is_equal("NightMarket Core")
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Node
	add_child(screen)
	await get_tree().process_frame
	var rail := screen.get_node("ScoreRail") as Control
	var label := rail.get_node("ServerName") as Label
	assert_str(label.text).is_equal(level.main.node_name)
	assert_int(label.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	for word in label.text.split(" "):
		assert_float(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x).override_failure_message("'%s' is wider than the rail" % word).is_less_equal(label.size.x)
	assert_int(label.get_line_count()).is_equal(2)
	assert_float(float(label.get_line_count() * label.get_line_height())).is_less_equal(label.size.y)
	var bg := (rail.get_node("Bg") as TextureRect).texture.get_image()
	var gap_start := int(label.position.y + label.size.y)
	var gap_end := int(rail.get_node("TargetCaption").position.y)
	var rule_visible := false
	for y in range(gap_start, gap_end):
		if bg.get_pixel(40, y) == Palette.NAVY:
			rule_visible = true
	assert_bool(rule_visible).is_true()
	assert_bool(label.get_global_rect().end.x <= rail.get_global_rect().end.x).is_true()
	for label_node: Node in rail.find_children("*", "Label", true, false):
		assert_str((label_node as Label).text).not_contains(String(level.rule).replace("_", " ").capitalize())
		assert_str((label_node as Label).text).not_contains("Rationed")
	assert_object(rail.find_child("RuleChip", true, false)).is_null()
