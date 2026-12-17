extends SceneTree
## Render real canvas_items frames, never nearest-upscale an already rasterized font.
## Usage: -s tools/art/render_scene.gd -- scene.tscn output.png 480x270 3 [--focus=...] [--hover=...] [--score=...]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("Expected scene, output, logical size and integer scale")
		quit(2)
		return
	var dims := args[2].split("x")
	var logical := Vector2i(int(dims[0]), int(dims[1]))
	var packed := load(args[0]) as PackedScene
	if packed == null:
		quit(3)
		return
	RenderingServer.set_default_clear_color(Palette.BLACK)
	root.content_scale_size = logical
	root.position = Vector2i.ZERO
	var scale := int(args[3])
	var sizes := [1, scale] if scale > 1 else [1]
	await process_frame
	await process_frame
	for k: int in sizes:
		root.size = logical * k
		var scene := packed.instantiate()
		root.add_child(scene)
		for arg in args.slice(4):
			if arg.begins_with("--score="):
				var screen := scene as GameplayScreen
				var level: LevelState = screen.sample["level"]
				level.score = arg.trim_prefix("--score=").to_int()
				(screen.get_node("%MainServerHUD") as MainServerHUD).set_level(level.main.node_name, level.target_score, level.score)
				screen.preview_scrape()
		await create_timer(0.4).timeout
		# The Xvfb cursor must not accidentally hover a card on resize.
		root.warp_mouse(Vector2(2, 2))
		await process_frame
		await process_frame
		for arg in args.slice(4):
			if arg.begins_with("--focus="):
				(scene.get_node(arg.substr(8)) as Control).grab_focus()
			elif arg.begins_with("--hover="):
				var target := scene.get_node(arg.substr(8)) as Control
				root.warp_mouse(target.get_global_rect().intersection(Rect2(Vector2.ZERO, Vector2(logical))).get_center())
		await create_timer(0.2).timeout
		for sprite in scene.find_children("*", "AnimatedSprite2D", true, false):
			sprite.stop()
		# Black/white ink measures actual glyph coverage. Transparent ink leaves all
		# art, button plates and rich-text backgrounds in place.
		for pass_name: String in ["color", "art", "black", "white"]:
			if pass_name != "color":
				_set_ink(scene, {"art": Color.TRANSPARENT, "black": Color.BLACK, "white": Color.WHITE}[pass_name])
			for i in 3:
				await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var suffix := "" if k == 1 else "_%dx" % k
			var file := args[1].get_basename() + suffix + "." + pass_name + ".png"
			if img.get_size() != logical * k or img.save_png(file) != OK:
				push_error("Failed to render %s at %dx" % [file, k])
				quit(4)
				return
		scene.free()
	quit()


func _set_ink(scene: Node, ink: Color) -> void:
	for label in scene.find_children("*", "Label", true, false):
		label.add_theme_color_override("font_color", ink)
	for button in scene.find_children("*", "Button", true, false):
		for state in ["", "_disabled", "_focus", "_hover", "_hover_pressed", "_pressed"]:
			button.add_theme_color_override("font%s_color" % state, ink)
	var tags := RegEx.create_from_string("\\[color=#[0-9a-fA-F]+\\]")
	for rich in scene.find_children("*", "RichTextLabel", true, false):
		rich.add_theme_color_override("default_color", ink)
		rich.text = tags.sub(rich.text, "[color=#%s]" % ink.to_html(), true)
