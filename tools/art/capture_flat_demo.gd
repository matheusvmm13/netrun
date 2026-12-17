extends SceneTree
## Capture flat demo combat UI stills for Matheus review.
## Usage: godot --path . -s tools/art/capture_flat_demo.gd -- /out/dir


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "/tmp/flat-caps"
	DirAccess.make_dir_recursive_absolute(out_dir)
	RenderingServer.set_default_clear_color(DemoPalette.NAVY_0)
	var logical := CombatLayout.CANVAS
	root.content_scale_size = logical
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	await process_frame

	# Primary 1280×720 captures
	root.size = logical
	await _shot(out_dir, "flat-combat-default", {})
	await _shot(out_dir, "flat-combat-score-0", {"score": 0})
	await _shot(out_dir, "flat-combat-score-mid", {"score": 240})
	await _shot(out_dir, "flat-combat-score-over", {"score": 560})
	await _shot(out_dir, "flat-combat-score-large", {"score": 12480})
	await _shot(out_dir, "flat-combat-hand-5", {"hand": 5, "select": 5})
	await _shot(out_dir, "flat-combat-hand-8", {"hand": 8, "select": 0})
	await _shot(out_dir, "flat-combat-hand-empty", {"hand": 0})
	await _shot(out_dir, "flat-combat-db-1", {"dbs": 1})
	await _shot(out_dir, "flat-combat-db-2", {"dbs": 2})
	await _shot(out_dir, "flat-combat-db-4", {"dbs": 4})
	await _shot(out_dir, "flat-combat-long-names", {"long_names": true})
	await _shot(out_dir, "flat-combat-pay-scrape", {"pay_scrape": true})

	# Scaled window 1920×1080 (aspect keep → letterbox or scale)
	root.size = Vector2i(1920, 1080)
	await process_frame
	await process_frame
	await _shot(out_dir, "flat-combat-1920x1080", {"score": 240})

	# Hub / Reward spot-checks
	await _scene_shot(out_dir, "flat-spotcheck-hub", "res://src/ui/screens/hub_screen.tscn")
	await _scene_shot(out_dir, "flat-spotcheck-reward", "res://src/ui/screens/reward_pick_screen.tscn")
	quit()


func _shot(out_dir: String, name: String, opts: Dictionary) -> void:
	var packed := load("res://src/ui/screens/gameplay_screen.tscn") as PackedScene
	var screen := packed.instantiate() as GameplayScreen
	root.add_child(screen)
	await process_frame
	await process_frame
	_apply(screen, opts)
	await create_timer(0.35).timeout
	# Default still: intentional peek lift on the middle hand card (Q), not an overlap bug.
	if name == "flat-combat-default":
		var board := screen.get_node("%Board") as HandBoard
		var hand := board.hand_cards()
		if hand.size() >= 2:
			hand[hand.size() / 2].set_peek(true)
			board.layout(false)
	root.warp_mouse(Vector2(2, 2))
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var path := "%s/%s.png" % [out_dir, name]
	img.save_png(path)
	print("wrote ", path, " ", img.get_size())
	screen.queue_free()
	await process_frame


func _scene_shot(out_dir: String, name: String, scene_path: String) -> void:
	root.size = CombatLayout.CANVAS
	var packed := load(scene_path) as PackedScene
	var scene := packed.instantiate()
	root.add_child(scene)
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var path := "%s/%s.png" % [out_dir, name]
	img.save_png(path)
	print("wrote ", path, " ", img.get_size())
	scene.queue_free()
	await process_frame


func _apply(screen: GameplayScreen, opts: Dictionary) -> void:
	var level: LevelState = screen.sample["level"]
	var board := screen.get_node("%Board") as HandBoard
	var hud := screen.get_node("%MainServerHUD") as MainServerHUD
	if opts.has("score"):
		level.score = int(opts["score"])
		hud.set_level(level.main.node_name, level.target_score, level.score)
		screen.preview_scrape()
	if opts.get("long_names", false):
		level.main.node_name = "NightMarket Hypercore Archive Nexus"
		hud.set_level(level.main.node_name, level.target_score, level.score)
		var dbs := screen.get_node("%NodeZone").find_children("*", "DatabaseNode", true, false)
		if dbs.size() > 0:
			dbs[0].node_name = "Deep-Storage-Partition-Alpha-7"
	if opts.has("dbs"):
		_set_db_count(screen, int(opts["dbs"]))
	if opts.has("hand"):
		_set_hand_count(board, int(opts["hand"]), int(opts.get("select", 0)))
	if opts.get("pay_scrape", false):
		var pay := screen.get_node("%PayScrapePrompt") as Control
		pay.visible = true
		var win := screen.get_node("%InteractionWindow") as Control
		win.visible = true


func _set_db_count(screen: GameplayScreen, count: int) -> void:
	var zone := screen.get_node("%NodeZone")
	var dbs: Array = zone.find_children("*", "DatabaseNode", false, false)
	# Hide extras / show first N; for 4, duplicate third if needed.
	for i in dbs.size():
		dbs[i].visible = i < mini(count, dbs.size())
	if count >= 4 and dbs.size() >= 3:
		var extra: DatabaseNode = dbs[2].duplicate()
		extra.node_name = "Mirror-4"
		extra.position = dbs[2].position + Vector2(220, 0)
		zone.add_child(extra)
		dbs[0].visible = true
		dbs[1].visible = true
		dbs[2].visible = true


func _set_hand_count(board: HandBoard, hand_n: int, select_n: int) -> void:
	var cards := board.cards()
	if hand_n <= 0:
		for c in cards:
			c.visible = false
		board.set_selection([])
		return
	while cards.size() > hand_n:
		var c: CardView = cards.pop_back()
		c.queue_free()
	cards = board.cards()
	for c in cards:
		c.visible = true
	var pick: Array[int] = []
	for i in mini(select_n, cards.size()):
		pick.append(i)
	board.set_selection(pick)
	board.layout(false)
