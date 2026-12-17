extends GdUnitTestSuite
## MainServerHUD: score/target ratio, status, rule visibility, count_to.

const HUD := "res://src/ui/components/main_server_hud.tscn"

var _motion_was := false


func before() -> void:
	_motion_was = Juice.reduced_motion


func after() -> void:
	Juice.reduced_motion = _motion_was


func test_bar_fill_matches_score_ratio() -> void:
	var hud := auto_free(load(HUD).instantiate()) as MainServerHUD
	add_child(hud)
	await get_tree().process_frame
	hud.set_level("NightMarket Core", 520, 80)
	var bar := hud.get_node("Pair/Bar") as ProgressBar
	assert_float(bar.max_value).is_equal(520.0)
	assert_float(bar.value).is_equal(80.0)
	assert_float(bar.value / bar.max_value).is_equal_approx(80.0 / 520.0, 0.0001)
	assert_str((hud.get_node("Pair/Slash") as Label).text).is_equal("/")
	assert_str((hud.get_node("Pair/ScoreValue") as Label).text).is_equal("80")
	assert_str((hud.get_node("Pair/TargetValue") as Label).text).is_equal("520")


func test_cleared_uses_gold_bar_and_status() -> void:
	var hud := auto_free(load(HUD).instantiate()) as MainServerHUD
	add_child(hud)
	await get_tree().process_frame
	hud.set_level("Corner Ledger", 300, 300)
	var bar := hud.get_node("Pair/Bar") as ProgressBar
	assert_str(String(bar.theme_type_variation)).is_equal("ProgressBarThinGold")
	hud.set_status(MainServerHUD.Status.CLEARED)
	assert_str((hud.get_node("StatusLine") as Label).text).is_equal("STATUS // CLEARED")


func test_empty_rule_hides_rule_line() -> void:
	var hud := auto_free(load(HUD).instantiate()) as MainServerHUD
	add_child(hud)
	await get_tree().process_frame
	hud.set_rule(&"")
	assert_bool((hud.get_node("RuleLine") as Label).visible).is_false()
	hud.set_rule(&"rationed_net")
	assert_bool((hud.get_node("RuleLine") as Label).visible).is_true()
	assert_str((hud.get_node("RuleLine") as Label).text).contains("RATIONED NET")


func test_count_to_reaches_final_score() -> void:
	var hud := auto_free(load(HUD).instantiate()) as MainServerHUD
	add_child(hud)
	await get_tree().process_frame
	hud.set_level("NightMarket Core", 520, 200)
	hud.count_to(260)
	await get_tree().create_timer(0.5).timeout
	assert_str((hud.get_node("Pair/ScoreValue") as Label).text).is_equal("260")
	assert_float((hud.get_node("Pair/Bar") as ProgressBar).value).is_equal(260.0)


func test_count_to_snaps_when_reduced_motion() -> void:
	Juice.reduced_motion = true
	var hud := auto_free(load(HUD).instantiate()) as MainServerHUD
	add_child(hud)
	await get_tree().process_frame
	hud.set_level("NightMarket Core", 520, 200)
	hud.count_to(260)
	await get_tree().process_frame
	var score := hud.get_node("Pair/ScoreValue") as Label
	var bar := hud.get_node("Pair/Bar") as ProgressBar
	assert_str(score.text).is_equal("260")
	assert_float(bar.value).is_equal(260.0)
