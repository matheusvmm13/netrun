extends GdUnitTestSuite
## InteractionWindow: mandatory modal, one-at-a-time, focus restore.

const WINDOW := "res://src/ui/components/interaction_window.tscn"


func test_mandatory_window_blocks_a_second_present() -> void:
	var win := auto_free(load(WINDOW).instantiate()) as InteractionWindow
	add_child(win)
	win.size = Vector2(CombatLayout.CANVAS)
	await get_tree().process_frame
	var a: Button = auto_free(Button.new())
	a.text = "A"
	var b: Button = auto_free(Button.new())
	b.text = "B"
	assert_bool(win.present_hosted(a, true)).is_true()
	assert_bool(win.is_open()).is_true()
	assert_bool(win.present_hosted(b, true)).is_false()
	assert_bool(a.visible).is_true()
	assert_object(b.get_parent()).is_null()
	assert_int(win.get_node("Host").get_child_count()).is_equal(1)
	win.dismiss()
	assert_bool(win.is_open()).is_false()


func test_dismiss_restores_enabled_focus_not_disabled() -> void:
	var win := auto_free(load(WINDOW).instantiate()) as InteractionWindow
	add_child(win)
	win.size = Vector2(CombatLayout.CANVAS)
	var outside: Button = auto_free(Button.new())
	outside.text = "OUT"
	add_child(outside)
	outside.grab_focus()
	await get_tree().process_frame
	var inner: Button = auto_free(Button.new())
	inner.text = "IN"
	assert_bool(win.present_hosted(inner, true)).is_true()
	await get_tree().process_frame
	outside.disabled = true
	win.dismiss()
	await get_tree().process_frame
	var owner := get_tree().root.get_viewport().gui_get_focus_owner()
	assert_object(owner).is_not_same(outside)
