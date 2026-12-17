extends GdUnitTestSuite
## Presentation helpers: reduced motion snaps instantly; motion-on tweens settle without orphans.

var _motion_was := false


func before() -> void:
	_motion_was = Juice.reduced_motion


func after() -> void:
	Juice.reduced_motion = _motion_was


func test_reduced_motion_skips_tween_helpers() -> void:
	Juice.reduced_motion = true
	var label := auto_free(Label.new()) as Label
	add_child(label)
	await get_tree().process_frame
	assert_object(Juice.tween(label)).is_null()
	Juice.pulse(label)
	assert_vector(label.scale).is_equal(Vector2.ONE)
	Juice.count_label(label, 0, 99, 0.3, "%d")
	assert_str(label.text).is_equal("99")


func test_motion_on_pulse_settles() -> void:
	Juice.reduced_motion = false
	var label := auto_free(Label.new()) as Label
	add_child(label)
	await get_tree().process_frame
	var t := Juice.pulse(label, 1.2, 0.05)
	assert_object(t).is_not_null()
	await t.finished
	assert_vector(label.scale).is_equal(Vector2.ONE)