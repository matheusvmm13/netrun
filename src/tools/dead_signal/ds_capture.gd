extends SceneTree
## Screenshots of the real game in set states, for review and documentation.
## xvfb-run -a godot --path . --rendering-driver opengl3 -s res://src/tools/dead_signal/ds_capture.gd -- out=/tmp/shots

var out := "/tmp/shots"
var game: DsGame


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var pair := a.split("=")
		if pair[0] == "out":
			out = pair[1]
	DirAccess.make_dir_recursive_absolute(out)
	_run()


func _wait(n := 6) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _wait()
	var image := root.get_texture().get_image()
	image.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _deal(specs: Array) -> Array:
	var run := game.run as DsProtocolRun
	run.enc.hand.clear()
	var uids: Array = []
	var uid := 500
	for s in specs:
		uid += 1
		var c := CardInstance.make(uid, s[0], s[1], &"boost" if s.size() > 2 else &"")
		run.enc.hand.append(c)
		uids.append(uid)
	return uids


func _breach(kind: StringName) -> void:
	game.start_run(15)
	var run := game.run as DsProtocolRun
	run.events.clear()
	game.toasts.clear()
	for i in run.map.nodes.size():
		if run.map.nodes[i].type == (&"ice" if kind == &"ice" else &"firewall") and not run.map.nodes[i].data.get("advanced", false):
			run.map.nodes[i].vuln = DsProtocol.GHOST
			if kind == &"hunter":
				run.hunter_at = i
				run.trace = DsBalance.TRACE_BUDGET
			game.act(func(): run._begin_encounter(kind, i); return "")
			break
	game.toasts.clear()


func _run() -> void:
	game = (load("res://src/dead_signal/dead_signal.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _wait()
	game.legacy = false
	game.preset = &"tactical"
	game.sync_variant = &"direct"
	game.tips = true
	game.taught = true
	game.crt = true
	await _shot("00-title")
	game.start_run(15)
	await _wait(20)
	game.toasts.clear()
	var run := game.run as DsProtocolRun
	for i in run.map.nodes.size():
		if run.map.blocks(i) and run.map.nodes[i].seen:
			game.selected = i
			break
	if game.selected < 0:
		for i in run.map.nodes.size():
			if run.map.blocks(i):
				run.map.nodes[i].seen = true
				game.selected = i
				break
	await _shot("01-netspace-weakness")
	_breach(&"firewall")
	await _shot("02-opening-hand")
	var u := _deal([[7, 0], [7, 2], [5, 1], [9, 0], [3, 0], [2, 1], [4, 2]])
	game.chosen.assign([u[0], u[1], u[2]])
	await _shot("03-replication")
	_breach(&"firewall")
	u = _deal([[3, 0], [5, 0], [7, 0], [9, 0], [3, 1], [8, 1], [4, 2]])
	game.chosen.assign([u[0], u[1], u[2], u[3]])
	await _shot("04-sync")
	_breach(&"ice")
	u = _deal([[7, 0], [7, 0, 1], [9, 0], [9, 0], [3, 1], [8, 1], [4, 2]])
	(game.run as DsProtocolRun).daemons.assign([&"fork", &"resonance", &"overclock"])
	(game.run as DsProtocolRun).hardware.assign([&"bus"])
	(game.run as DsProtocolRun).enc.registers = 5
	(game.run as DsProtocolRun).enc.modifier = &""
	game.chosen.assign([u[0], u[1], u[2], u[3]])
	await _shot("05-stacked")
	game.chosen.assign([u[0], u[1], u[2]])
	await _wait()
	game.ui.mouse = Vector2.ZERO
	for h in game.ui.hits:
		if h.id == "card" and h.arg == u[4]:
			game.ui.mouse = (h.rect as Rect2).get_center()
	await _shot("06-hover-sync-lost")
	# The same stacked hand mid-playback: on the SYNC step, on a Daemon step, and at the total.
	game.ui.mouse = Vector2(-1, -1)
	game.chosen.assign([u[0], u[1], u[2], u[3]])
	(game.run as DsProtocolRun).enc.target = 5000
	game.reduced_motion = false
	game.execute()
	var steps: Array = game.playback.result.steps
	for wanted: StringName in [&"sync", &"resonance", &"total"]:
		for i in steps.size():
			if steps[i].source == wanted:
				game.playback.beat = i + 1
		if wanted == &"total":
			game.playback.beat = steps.size()
			game.playback.hold = 0.4
		game.playback.clock = 0.15
		game.set_process(false)
		game.queue_redraw()
		await _shot("06b-playback-%s" % wanted)
	game.set_process(true)
	game.finish_playback()
	game.ui.mouse = Vector2(-1, -1)
	game.start_run(15)
	run = game.run
	await _wait()
	run.offer = {}
	for i in run.map.nodes.size():
		if run.map.nodes[i].type == &"workshop":
			run.map.nodes[i].seen = true
			run.player = i
			game.act(run.open_site)
			break
	game.toasts.clear()
	await _shot("07-workshop")
	game.act(func(): return "")
	game.pick_index = 3
	game.pick_card = 8
	game.overlay = &"pick_suit"
	await _shot("08-convert")
	game.overlay = &""
	game.start_run(15)
	run = game.run
	run.offer = {}
	for i in run.map.nodes.size():
		if run.map.nodes[i].type == &"market":
			run.map.nodes[i].seen = true
			run.player = i
			run.credits = 30
			game.act(run.open_site)
			break
	game.toasts.clear()
	await _shot("09-market")
	_breach(&"hunter")
	u = _deal([[4, 0], [7, 2], [9, 1], [9, 0], [3, 0], [2, 1], [4, 2]])
	(game.run as DsProtocolRun).enc.blacklist = [4, 7, 9]
	game.chosen.assign([u[0], u[1]])
	game.banner = 0.0
	await _shot("10-judge-blacklist")
	# The ending shot is a run the simulation bot really won, not a forced one.
	for seed_value in range(1, 60):
		game.start_run(seed_value)
		DsProtocolBot.new().play_run(game.run)
		if game.run.won:
			break
	game.screen = &"end"
	game.overlay = &""
	game.banner = 0.0
	await _shot("11-victory")
	game.run = null
	game.screen = &"title"
	game.overlay = &"tutorial"
	game.tutorial_page = 3
	await _shot("12-tutorial")
	game.overlay = &""
	game.lab.open(game)
	await _shot("13-combat-lab")
	game.overlay = &"lab_hand"
	await _shot("14-lab-hand")
	game.overlay = &""
	game.lab.leave(game)
	_breach(&"firewall")
	game.overlay = &"deck"
	await _shot("15-deck")
	game.overlay = &"help"
	await _shot("16-help")
	game.overlay = &""
	game.legacy = true
	game.start_run(15)
	game.act(game.run.debug_encounter)
	await _shot("17-legacy-breach")
	quit()
