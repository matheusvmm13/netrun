extends GdUnitTestSuite

const PAD = preload("res://src/ui/components/action_pad.tscn")


func _make_pad() -> ActionPad:
	var pad := PAD.instantiate() as ActionPad
	auto_free(pad)
	add_child(pad)
	return pad


func test_selection_and_lock_disable_both_commands() -> void:
	var pad := _make_pad()
	pad.set_state(0, 4, 2, false, 6, 3)
	assert_bool(pad.run_button.disabled).is_true()
	assert_bool(pad.discard_button.disabled).is_true()
	pad.set_state(1, 4, 2, true)
	assert_bool(pad.run_button.disabled).is_true()
	assert_bool(pad.discard_button.disabled).is_true()
	pad.set_state(1, 4, 2)
	assert_bool(pad.run_button.disabled).is_false()
	assert_bool(pad.discard_button.disabled).is_false()
	assert_str(pad.run_button.counter).is_equal("4/6")
	assert_str(pad.discard_button.counter).is_equal("2/3")


func test_recovered_card_locks_only_discard_until_deselected() -> void:
	var pad := _make_pad()
	pad.set_state(2, 4, 2, false, 6, 3, true)
	assert_bool(pad.run_button.disabled).is_false()
	assert_bool(pad.discard_button.disabled).is_true()
	assert_bool(pad.discard_button.recovered).is_true()
	assert_str(pad.discard_button.text).contains("RUN ONLY")
	pad.set_state(1, 4, 2)
	assert_bool(pad.discard_button.disabled).is_false()
	assert_bool(pad.discard_button.recovered).is_false()
	assert_str(pad.discard_button.text).contains("2/3")


func test_exhausted_actions_and_maxima_are_independent() -> void:
	var pad := _make_pad()
	pad.set_state(1, 0, 1, false, 6, 4)
	assert_bool(pad.run_button.disabled).is_true()
	assert_bool(pad.discard_button.disabled).is_false()
	assert_str(pad.discard_button.counter).is_equal("1/4")
	pad.set_state(1, 1, 0)
	assert_bool(pad.run_button.disabled).is_false()
	assert_bool(pad.discard_button.disabled).is_true()
	assert_str(pad.discard_button.counter).is_equal("0/4")
	assert_str(pad.run_button.counter).is_equal("1/6")
