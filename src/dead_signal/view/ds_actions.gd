class_name DsActions
extends RefCounted
## Maps clicks, keys and pad buttons onto run actions.


static func press(g: DsGame, id: String, arg: Variant) -> void:
	var run := g.run
	AudioManager.sfx(&"ui_press")
	match id:
		"start": g.start_run(g.seed_value)
		"reseed": g.seed_value = DsGame.fresh_seed()
		"seed_step": g.seed_value = maxi(1, g.seed_value + int(arg))
		"crt":
			g.crt = not g.crt
			g.save_settings()
		"motion":
			g.reduced_motion = not g.reduced_motion
			g.save_settings()
		"tips":
			g.tips = not g.tips
			g.save_settings()
		"help": g.overlay = &"" if g.overlay == &"help" else &"help"
		"deck": g.overlay = &"" if g.overlay == &"deck" else &"deck"
		"close": g.overlay = &""
		"title": g.screen = &"title"
		"new_run": g.start_run(DsGame.fresh_seed())
		"replay": g.start_run(g.run.seed_value)
		"copy_seed":
			DisplayServer.clipboard_set(str(run.seed_value))
			g.toast("Seed %d copied." % run.seed_value)
		"node": click_node(g, arg)
		"go": g.travel(arg)
		"step": g.act(func(): return run.step(arg))
		"cancel": g.cancel()
		"use": g.act(run.open_site)
		"cmd": command(g, arg)
		"confirm_link": confirm_link(g, arg)
		"confirm_cut":
			g.mode = &""
			g.act(func(): return run.cut(arg[0], arg[1]))
		"leave": g.act(func(): run.close_offer(); return "")
		"choose": choose(g, arg)
		"pick_card": picked_card(g, arg)
		"pick_suit":
			var index := g.pick_index
			var uid := g.pick_card
			if g.act(func(): return run.choose(index, uid, arg)):
				g.overlay = &""
		"pick_slot":
			var index := g.pick_index
			if g.act(func(): return run.choose(index, arg)):
				g.overlay = &""
		"card": g.toggle_card(arg)
		"execute": g.execute()
		"discard": g.discard()
		"sort": g.sort_by_suit = arg
		"fast": g.fast = not g.fast
		"clear": g.chosen.clear()
		"reg_left":
			var i: int = arg
			if i > 0 and i < g.chosen.size():
				var uid := g.chosen[i]
				g.chosen[i] = g.chosen[i - 1]
				g.chosen[i - 1] = uid
		"legacy":
			g.legacy = not g.legacy
			g.save_settings()
		"preset":
			var all := DsRules.PRESETS
			g.preset = all[(all.find(g.preset) + 1) % all.size()]
			g.save_settings()
		"sync":
			g.sync_variant = &"progressive" if g.sync_variant == &"direct" else &"direct"
			g.save_settings()
		"tutorial":
			g.tutorial_page = 0
			g.tutorial_off.clear()
			g.overlay = &"tutorial"
		"tut":
			if arg == 0:
				g.close_tutorial()
			else:
				g.tutorial_page += arg
				g.tutorial_off.clear()
		"tut_card":
			if g.tutorial_off.has(arg):
				g.tutorial_off.erase(arg)
			else:
				g.tutorial_off[arg] = true
		"lab": g.lab.press(g, arg)
		"lab_card": g.lab.toggle_custom(arg)
		"pick_hw":
			var index := g.pick_index
			if g.act(func(): return g.run.choose(index, arg)):
				g.overlay = &""
		"debug": debug(g, arg)


static func click_node(g: DsGame, id: int) -> void:
	var run := g.run
	if not g.queue.is_empty():
		g.queue.clear()
		return
	if run.busy() or g.animating():
		return
	match g.mode:
		&"link_a":
			g.link_from = id
			g.mode = &"link_b"
		&"link_b":
			if id == g.link_from:
				g.mode = &"link_a"
			elif run.link_check(g.link_from, id) == "":
				if g.selected == id:
					confirm_link(g, [g.link_from, id])
				else:
					g.selected = id
			else:
				g.toast(run.link_check(g.link_from, id), &"warn")
		&"backdoor":
			if run.backdoor_check(id) == "":
				if g.selected == id:
					g.mode = &""
					g.selected = -1
					g.act(func(): return run.backdoor(id))
				else:
					g.selected = id
			else:
				g.toast(run.backdoor_check(id), &"warn")
		&"cut":
			g.toast("Pick a highlighted link.")
		_:
			if id == run.player:
				if not run.map.nodes[id].done:
					g.act(run.open_site)
				g.selected = -1
			elif g.selected == id:
				# Second click commits.
				if run.map.has_link(run.player, id):
					g.selected = -1
					g.act(func(): return run.step(id))
				else:
					g.travel(id)
			else:
				g.selected = id


static func confirm_link(g: DsGame, pair: Array) -> void:
	g.mode = &""
	g.selected = -1
	g.act(func(): return g.run.link(pair[0], pair[1]))


static func command(g: DsGame, cmd: StringName) -> void:
	var run := g.run
	var why := run.command_block(cmd)
	if why != "":
		g.toast(why, &"warn")
		return
	g.selected = -1
	g.queue.clear()
	match cmd:
		&"scan": g.act(run.scan)
		&"link": g.mode = &"" if g.mode == &"link_a" or g.mode == &"link_b" else &"link_a"
		&"cut":
			g.mode = &"" if g.mode == &"cut" else &"cut"
			g.link_from = -1
		&"backdoor": g.mode = &"" if g.mode == &"backdoor" else &"backdoor"


static func choose(g: DsGame, index: int) -> void:
	var run := g.run
	var why := run.choice_block(index)
	if why != "":
		g.toast(why, &"warn")
		return
	var opt: Dictionary = run.offer.options[index]
	g.pick_index = index
	if opt.kind == &"hardware" and (g.run as DsProtocolRun).hardware.size() >= DsBalance.HARDWARE_SLOTS:
		g.overlay = &"pick_hw"
	elif opt.kind in [&"upgrade", &"remove", &"duplicate", &"suit"]:
		g.overlay = &"pick_card"
		g.pick_card = -1
	elif opt.kind == &"daemon" and run.daemons.size() >= DsBalance.SLOTS:
		g.overlay = &"pick_slot"
	else:
		g.act(func(): return run.choose(index))


static func picked_card(g: DsGame, uid: int) -> void:
	var run := g.run
	var kind: StringName = run.offer.options[g.pick_index].kind
	var index := g.pick_index
	if kind == &"suit":
		g.pick_card = uid
		g.overlay = &"pick_suit"
	elif g.pick_card != uid:
		g.pick_card = uid # first click selects, second confirms
	elif g.act(func(): return run.choose(index, uid)):
		g.overlay = &""


static func key(g: DsGame, event: InputEventKey) -> void:
	var code := event.keycode
	g.keys_used = true
	if g.banner > 0.0:
		g.banner = 0.0
		return
	if code == KEY_ESCAPE:
		g.cancel()
		return
	if g.screen == &"title":
		if code in [KEY_ENTER, KEY_SPACE]:
			g.start_run(g.seed_value)
		return
	if code == KEY_F1 or code == KEY_QUOTELEFT:
		g.overlay = &"" if g.overlay == &"debug" else &"debug"
		return
	if code == KEY_H:
		press(g, "help", null)
		return
	if code == KEY_TAB or code == KEY_I:
		press(g, "deck", null)
		return
	if g.in_panel():
		if g.screen == &"lab" and g.overlay == &"" and code == KEY_P:
			g.lab.press(g, ["practice"])
			return
		panel_key(g, code)
		return
	if g.screen == &"end":
		if code == KEY_ENTER:
			g.start_run(DsGame.fresh_seed())
		return
	if g.overlay != &"":
		return
	if g.screen == &"breach":
		breach_key(g, code)
	else:
		net_key(g, code)


const ARROWS := {
	KEY_UP: Vector2.UP, KEY_W: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_S: Vector2.DOWN,
	KEY_LEFT: Vector2.LEFT, KEY_A: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_D: Vector2.RIGHT,
}


static func panel_key(g: DsGame, code: int) -> void:
	if ARROWS.has(code):
		g.move_focus(ARROWS[code])
	elif code in [KEY_ENTER, KEY_SPACE]:
		g.press_focus()
	elif g.overlay == &"" and g.screen == &"net" and code >= KEY_1 and code <= KEY_6 and code - KEY_1 < g.run.offer.options.size():
		choose(g, code - KEY_1)


static func breach_key(g: DsGame, code: int) -> void:
	if not g.playback.is_empty():
		g.finish_playback()
		return
	var hand := g.hand_sorted()
	if code >= KEY_1 and code <= KEY_9:
		if code - KEY_1 < hand.size():
			g.toggle_card(hand[code - KEY_1].uid)
		return
	match code:
		KEY_LEFT, KEY_A: g.cursor = posmod(g.cursor - 1, maxi(1, hand.size()))
		KEY_RIGHT, KEY_D: g.cursor = posmod(g.cursor + 1, maxi(1, hand.size()))
		KEY_UP, KEY_DOWN, KEY_W, KEY_S:
			if g.cursor < hand.size():
				g.toggle_card(hand[g.cursor].uid)
		KEY_ENTER, KEY_SPACE, KEY_E: g.execute()
		KEY_X, KEY_BACKSPACE: g.discard()
		KEY_R: g.sort_by_suit = false
		KEY_T: g.sort_by_suit = true


static func net_key(g: DsGame, code: int) -> void:
	var run := g.run
	if not run.offer.is_empty():
		return
	match code:
		KEY_W, KEY_UP: direction(g, Vector2.UP)
		KEY_S, KEY_DOWN: direction(g, Vector2.DOWN)
		KEY_A, KEY_LEFT: direction(g, Vector2.LEFT)
		KEY_D, KEY_RIGHT: direction(g, Vector2.RIGHT)
		KEY_ENTER, KEY_SPACE:
			if g.selected >= 0:
				click_node(g, g.selected)
		KEY_E: g.act(run.open_site)
		KEY_L: command(g, &"link")
		KEY_C: command(g, &"cut")
		KEY_X: command(g, &"scan")
		KEY_B: command(g, &"backdoor")


## WASD: step along the link leaving in that direction. Breaches ask for a second press.
static func direction(g: DsGame, dir: Vector2) -> void:
	var run := g.run
	if run.busy() or g.animating() or g.mode != &"":
		return
	g.queue.clear()
	var best := -1
	var best_score := 0.3
	for id in run.map.neighbors(run.player):
		var points := run.map.route_points(run.player, id)
		var first := (points[1] - points[0]).normalized()
		var whole := (points[points.size() - 1] - points[0]).normalized()
		var score := maxf(first.dot(dir), whole.dot(dir) * 0.9) + whole.dot(dir) * 0.1
		if score > best_score:
			best = id
			best_score = score
	if best < 0:
		return
	if (run.map.blocks(best) or best == run.hunter_at) and g.selected != best:
		g.selected = best
		return
	g.selected = -1
	g.act(func(): return run.step(best))


static func joy(g: DsGame, button: int) -> void:
	var map := {
		JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
		JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
		JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_X: KEY_E,
		JOY_BUTTON_Y: KEY_X, JOY_BUTTON_BACK: KEY_TAB, JOY_BUTTON_START: KEY_H,
	}
	if map.has(button):
		var event := InputEventKey.new()
		event.keycode = map[button]
		event.pressed = true
		if g.screen == &"breach" and button == JOY_BUTTON_A:
			event.keycode = KEY_UP
		elif g.screen == &"breach" and button == JOY_BUTTON_X:
			event.keycode = KEY_ENTER
		key(g, event)


static func debug(g: DsGame, what: String) -> void:
	var run := g.run
	if run == null:
		return
	match what:
		"copy": press(g, "copy_seed", null)
		"restart": g.start_run(run.seed_value)
		"new": g.start_run(DsGame.fresh_seed())
		"reveal": run.debug_reveal()
		"credits": run.credits += 10
		"daemon":
			var free := run.unowned()
			if run.daemons.size() < DsBalance.SLOTS and not free.is_empty():
				run.daemons.append(free[g.debug_daemon % free.size()])
		"next_daemon": g.debug_daemon += 1
		"drop_daemon":
			if not run.daemons.is_empty():
				run.daemons.pop_back()
		"encounter":
			g.act(run.debug_encounter)
			g.overlay = &""
		"trace":
			g.act(func(): run.debug_trace(5); return "")
		"hunter":
			g.act(func(): run.debug_trace(DsBalance.TRACE_BUDGET); return "")
			g.overlay = &""
		"win":
			if run.enc != null:
				run.enc.target = 1
