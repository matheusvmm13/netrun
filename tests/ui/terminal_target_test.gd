extends GdUnitTestSuite
## Terminal: Main has no defense line; Databases show scrape defense; hand status reacts.

const TERM := "res://src/ui/components/terminal_target.tscn"
const SCREEN := "res://src/ui/screens/gameplay_screen.tscn"

var _motion_was := false


func before() -> void:
	_motion_was = Juice.reduced_motion
	Juice.reduced_motion = true


func after() -> void:
	Juice.reduced_motion = _motion_was


func test_main_server_hides_defense() -> void:
	var term := auto_free(load(TERM).instantiate()) as TerminalTarget
	add_child(term)
	await get_tree().process_frame
	term.set_target("NightMarket Core", -1, true)
	assert_bool((term.get_node("Defense") as Label).visible).is_false()
	assert_str((term.get_node("Target") as Label).text).contains("NIGHTMARKET")


func test_database_shows_defense_value() -> void:
	var term := auto_free(load(TERM).instantiate()) as TerminalTarget
	add_child(term)
	await get_tree().process_frame
	term.set_target("Archive-7", 162, false)
	assert_bool((term.get_node("Defense") as Label).visible).is_true()
	assert_str((term.get_node("DefenseValue") as Label).text).is_equal("162")


func test_hand_status_reacts_to_selection() -> void:
	var term := auto_free(load(TERM).instantiate()) as TerminalTarget
	add_child(term)
	await get_tree().process_frame
	term.set_hand_status("Flush", 5)
	assert_str((term.get_node("Status") as Label).text).is_equal("SCRIPT READY")
	assert_str((term.get_node("Combo") as Label).text).is_equal("FLUSH")
	term.set_hand_status("No Script", 0)
	assert_str((term.get_node("Status") as Label).text).is_equal("NO SCRIPT")
	term.set_hand_eval(65, 4.0, 260, true)
	assert_str((term.get_node("BaseChip/BaseValue") as Label).text).is_equal("65")
	assert_str((term.get_node("OutputValue") as Label).text).is_equal("260")


func test_live_sample_uses_scrape_defense_for_database() -> void:
	var screen := auto_free(load(SCREEN).instantiate()) as GameplayScreen
	add_child(screen)
	await get_tree().process_frame
	var job: JobState = screen.sample["job"]
	var archive: TargetNode = screen.sample["archive"]
	var expected := ScrapeRules.defense_of(job, archive)
	assert_str((screen.get_node("%TerminalTarget/DefenseValue") as Label).text).is_equal(str(expected))
	# With Backdoor installed, scrape defense must differ from the base node value.
	job.daemons.append(&"backdoor")
	screen._select_target(archive.uid)
	await get_tree().process_frame
	var discounted := ScrapeRules.defense_of(job, archive)
	assert_int(discounted).is_less(archive.defense)
	assert_str((screen.get_node("%TerminalTarget/DefenseValue") as Label).text).is_equal(str(discounted))
