extends SceneTree
## Renders a scene to a PNG at its native pixel size (no window scaling), for the art previews.
## usage: xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/art/render_scene.gd -- \
##        res://art_preview/ui_kit.tscn art/style-bible/ui_kit_480x270.png 480x270 [scale] [--focus=NodePath] [--hover=NodePath]
## --focus gives keyboard focus to a node of the scene and --hover moves the mouse over the visible part of it, so tooltips can be rendered.
## The scene renders into a SubViewport of exactly the requested size. The output is RGBA8; an optional integer scale (nearest neighbour) writes a second file `<name>_<scale>x.png`.


func _initialize() -> void:
	var args: Array[String] = []
	var focus_path := ""
	var hover_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--focus="):
			focus_path = arg.substr(8)
		elif arg.begins_with("--hover="):
			hover_path = arg.substr(8)
		else:
			args.append(arg)
	if args.size() < 3:
		push_error("usage: render_scene.gd -- <scene> <out.png> <WxH> [scale]")
		quit(2)
		return
	var dims := args[2].split("x")
	var size := Vector2i(int(dims[0]), int(dims[1]))
	RenderingServer.set_default_clear_color(Palette.BLACK)
	var port := SubViewport.new()
	port.size = size
	port.disable_3d = true
	port.snap_2d_transforms_to_pixel = true
	port.snap_2d_vertices_to_pixel = true
	port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	var packed := load(args[0]) as PackedScene
	if packed == null:
		push_error("cannot load " + args[0])
		quit(3)
		return
	var scene := packed.instantiate()
	port.add_child(scene)
	await create_timer(0.4).timeout
	if focus_path != "":
		(scene.get_node(focus_path) as Control).grab_focus()
	if hover_path != "":
		var target := scene.get_node(hover_path) as Control
		var motion := InputEventMouseMotion.new()
		motion.position = target.get_global_rect().intersection(Rect2(Vector2.ZERO, Vector2(size))).get_center()
		motion.global_position = motion.position
		port.push_input(motion)
	await create_timer(0.4).timeout
	for i in 3:
		await process_frame
	var img := port.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(args[1].get_base_dir())
	img.save_png(args[1])
	if args.size() > 3:
		var k := int(args[3])
		var big := img.duplicate() as Image
		big.resize(size.x * k, size.y * k, Image.INTERPOLATE_NEAREST)
		big.save_png(args[1].get_basename() + "_%dx.png" % k)
	print("rendered %s -> %s (%dx%d)" % [args[0], args[1], size.x, size.y])
	quit()
