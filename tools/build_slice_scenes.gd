extends SceneTree
## One-shot saver: writes the slice scenes through Godot so they are real PackedScenes.
## Run: godot --headless --path . -s res://tools/build_slice_scenes.gd


func _init() -> void:
	_save(_hub(), "res://src/ui/screens/hub_screen.tscn", true)
	_save(_reward(), "res://src/ui/screens/reward_pick_screen.tscn", true)
	_save(_flow(), "res://src/game/run_flow.tscn", false)
	quit()


func _save(root: Node, path: String, own_descendants: bool) -> void:
	if own_descendants:
		_own(root, root)
	else:
		for child in root.get_children():
			child.owner = root
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("pack failed %s (%s)" % [path, err])
		return
	err = ResourceSaver.save(packed, path)
	if err != OK:
		push_error("save failed %s (%s)" % [path, err])


func _own(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner
		_own(child, owner)


func _full(node: Control) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH


func _hub() -> Control:
	var root := Control.new()
	root.name = "HubScreen"
	root.set_script(load("res://src/ui/screens/hub_screen.gd"))
	_full(root)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.unique_name_in_owner = true
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(dim)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(center)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 8)
	center.add_child(box)
	var title := Label.new()
	title.name = "Title"
	title.text = "NETRUN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 24)
	box.add_child(title)
	var status := Label.new()
	status.name = "Status"
	status.unique_name_in_owner = true
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(240, 48)
	box.add_child(status)
	var button := Button.new()
	button.name = "NewJob"
	button.unique_name_in_owner = true
	button.text = "NEW JOB"
	button.theme_type_variation = &"ButtonLime"
	button.custom_minimum_size = Vector2(120, 22)
	box.add_child(button)
	return root


func _reward() -> Control:
	var root := Control.new()
	root.name = "RewardPickScreen"
	root.set_script(load("res://src/ui/screens/reward_pick_screen.gd"))
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full(root)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.unique_name_in_owner = true
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_full(dim)
	root.add_child(dim)
	var title := Label.new()
	title.name = "Title"
	title.text = "PICK 1"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -80
	title.offset_right = 80
	title.offset_top = 6
	title.offset_bottom = 22
	root.add_child(title)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.unique_name_in_owner = true
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	row.offset_left = -220
	row.offset_right = 220
	row.offset_top = 28
	row.offset_bottom = 236
	root.add_child(row)
	var skip := Button.new()
	skip.name = "Skip"
	skip.unique_name_in_owner = true
	skip.text = "SKIP"
	skip.theme_type_variation = &"ButtonSage"
	skip.custom_minimum_size = Vector2(72, 22)
	skip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	skip.offset_left = -36
	skip.offset_top = -26
	skip.offset_right = 36
	skip.offset_bottom = -6
	root.add_child(skip)
	return root


func _flow() -> Control:
	var root := Control.new()
	root.name = "RunFlow"
	root.set_script(load("res://src/game/run_flow.gd"))
	_full(root)
	var hub := (load("res://src/ui/screens/hub_screen.tscn") as PackedScene).instantiate()
	hub.name = "Hub"
	hub.unique_name_in_owner = true
	_full(hub)
	root.add_child(hub)
	var game := (load("res://src/ui/screens/gameplay_screen.tscn") as PackedScene).instantiate()
	game.name = "Game"
	game.unique_name_in_owner = true
	game.set("use_sample", false)
	game.visible = false
	root.add_child(game)
	var reward := (load("res://src/ui/screens/reward_pick_screen.tscn") as PackedScene).instantiate()
	reward.name = "Reward"
	reward.unique_name_in_owner = true
	reward.visible = false
	_full(reward)
	root.add_child(reward)
	return root
