extends SceneTree
## Corner Ledger clip: hub jack-in → Probe reveal on Main → breach on an open Database.
## Usage: godot --path . --write-movie /out/juice.avi -s tools/art/capture_juice_demo.gd -- /out/dir

const FLOW := "res://src/game/run_flow.tscn"
const WAIT_PROBE := 1.35
const WAIT_BREACH := 1.6


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "/tmp/juice-caps"
	DirAccess.make_dir_recursive_absolute(out_dir)
	Juice.reduced_motion = false
	GameSettings.reduced_motion = false
	RenderingServer.set_default_clear_color(DemoPalette.NAVY_0)
	root.content_scale_size = CombatLayout.CANVAS
	root.size = CombatLayout.CANVAS
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	await process_frame

	var seed := _seed_for_demo()
	if seed < 0:
		push_error("capture_juice_demo: no suitable seed")
		quit(1)
		return

	var flow := (load(FLOW) as PackedScene).instantiate() as RunFlow
	root.add_child(flow)
	await process_frame
	await _shot(out_dir, "juice-01-hub")
	flow.start_job(seed)
	await process_frame
	await create_timer(0.4).timeout
	await _shot(out_dir, "juice-02-combat-start")

	var screen := flow.get_node("Game") as GameplayScreen
	var board := screen.get_node("%Board") as HandBoard
	var level := flow.engine.job.level
	board.set_selection([0])
	await screen.resolve_run()
	await create_timer(WAIT_PROBE).timeout
	await _shot(out_dir, "juice-03-probe-reveal")

	var play := _aim_open_breach(flow)
	if play.is_empty():
		push_error("capture_juice_demo: no breach play after probe")
		quit(1)
		return
	_select(screen, play["cards"])
	await process_frame
	await _shot(out_dir, "juice-04-hand-ready")
	await screen.resolve_run()
	await create_timer(WAIT_BREACH).timeout
	await _shot(out_dir, "juice-05-breach")
	print("capture_juice_demo: seed=", seed, " score=", level.score, " out=", out_dir)
	await create_timer(0.5).timeout
	quit()


func _seed_for_demo() -> int:
	for seed in range(1, 80):
		var engine := JobEngine.create({"seed": seed, "starter_deck": &"standard_issue", "unlock_all": false})
		engine.start()
		var level := engine.job.level
		if level.level_name != "Corner Ledger":
			continue
		# After one main run the offline slot probes open.
		engine.apply(Commands.run(level.main.uid, [level.hand[0].uid]))
		var db := _open_database(level)
		if db == null:
			continue
		var plays: Array = PlayFinder.best_plays(engine.job, db, PlayFinder.subsets(level.hand))
		if plays.is_empty():
			continue
		var comp: RunComputation = plays[0]["comp"]
		if comp.severed or comp.hand_score < db.defense:
			continue
		if comp.hand_score - db.defense >= level.target_score:
			continue
		return seed
	return -1


func _open_database(level: LevelState) -> TargetNode:
	for db in level.databases:
		if db.discovered and db.ice.is_empty() and not db.consumed:
			return db
	return null


func _aim_open_breach(flow: RunFlow) -> Dictionary:
	var level := flow.engine.job.level
	var db := _open_database(level)
	if db == null:
		return {}
	var screen := flow.get_node("Game") as GameplayScreen
	for node_name in ["Database1", "Database2", "Database3"]:
		var node := screen.get_node_or_null("%NodeZone/" + node_name) as DatabaseNode
		if node != null and node.visible and node.target_uid == db.uid:
			node.request_select()
			break
	var plays: Array = PlayFinder.best_plays(flow.engine.job, db, PlayFinder.subsets(level.hand))
	if plays.is_empty():
		return {}
	return {"cards": plays[0]["cards"]}


func _select(screen: GameplayScreen, cards: Array) -> void:
	var board := screen.get_node("%Board") as HandBoard
	var wanted := {}
	for card in cards:
		wanted[(card as CardInstance).uid] = true
	var indices: Array[int] = []
	for i in board.cards().size():
		if wanted.has(board.uid_of(board.cards()[i])):
			indices.append(i)
	board.set_selection(indices)


func _shot(out_dir: String, name: String) -> void:
	root.warp_mouse(Vector2(2, 2))
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var path := "%s/%s.png" % [out_dir, name]
	img.save_png(path)
	print("wrote ", path)