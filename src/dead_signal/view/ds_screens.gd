class_name DsScreens
extends RefCounted
## Title, end screen and every overlay.

const SUIT_NAMES: Array[String] = ["spade", "heart", "diamond", "club"]


static func _shade(g: DsGame) -> void:
	# Overlays swallow clicks behind them.
	g.ui.hits.clear()
	g.ui.tip = ""
	g.ui.rect(Rect2(Vector2.ZERO, DsGame.VIEW), DsPalette.alpha(DsPalette.BG, 0.82))


static func _window(g: DsGame, r: Rect2, title: String, close_id := "close", edge := DsPalette.GOLD) -> void:
	_shade(g)
	g.ui.panel(r, DsPalette.PANEL, edge)
	g.ui.rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 18)), DsPalette.RAISED)
	g.ui.text(r.position + Vector2(9, 5), title, edge, 2)
	if close_id != "":
		g.ui.button(Rect2(r.end.x - 70, r.position.y + 5, 62, 14), "CLOSE [ESC]", close_id)


static func title(g: DsGame) -> void:
	var ui := g.ui
	# Circuit backdrop.
	for i in 40:
		var x := float((i * 97) % 620) + 6
		var y := float((i * 53) % 340) + 6
		ui.rect(Rect2(x, y, 40 + (i % 3) * 24, 1), DsPalette.CIRCUIT)
		ui.rect(Rect2(x, y, 1, 16 + (i % 4) * 8), DsPalette.CIRCUIT)
		ui.rect(Rect2(x - 1, y - 1, 3, 3), DsPalette.CIRCUIT)
		if not g.reduced_motion:
			var t := fmod(g.time * 30.0 + i * 31, 40.0 + (i % 3) * 24)
			ui.rect(Rect2(x + t, y - 1, 2, 2), DsPalette.GOLD_DARK)
	ui.text(Vector2(323, 27), "DEAD SIGNAL", DsPalette.DANGER, 3, 1)
	ui.text(Vector2(320, 25), "DEAD SIGNAL", DsPalette.TEXT, 3, 1)
	ui.text(Vector2(320, 54), "Explore the AURUM network. Every move leaves a trace.", DsPalette.PLAYER, 0, 1)
	var boss := Rect2(150, 76, 340, 92)
	ui.panel(boss, DsPalette.PANEL, DsPalette.DANGER)
	ui.icon("judge", boss.position + Vector2(10, 10), DsPalette.DANGER, 3)
	ui.text(boss.position + Vector2(96, 10), "HUNTER: THE JUDGE", DsPalette.DANGER, 2)
	var y := ui.paragraph(boss.position + Vector2(96, 30), "Deploys when Trace reaches %d. It walks the network to find you." % DsBalance.TRACE_BUDGET, 232)
	var twist := "A repeated hand type scores half. Target %d." % DsBalance.ENCOUNTERS[&"hunter"].target
	if not g.legacy:
		twist = "BLACKLIST: the numbers you just ran give half Power next time. Target %d." % int(
			DsBalance.PROTOCOL_ENCOUNTERS[&"hunter"].target * DsRules.preset(g.preset, g.sync_variant).target_scale())
	ui.paragraph(Vector2(boss.position.x + 96, y + 3), twist, 232, DsPalette.GOLD)
	ui.text(Vector2(320, 180), "SEED %d" % g.seed_value, DsPalette.GOLD, 2, 1)
	ui.button(Rect2(214, 178, 40, 18), "-1", "seed_step", -1)
	ui.button(Rect2(386, 178, 40, 18), "+1", "seed_step", 1)
	ui.button(Rect2(230, 204, 180, 30), "JACK IN  [ENTER]", "start", null, "", DsPalette.PLAYER)
	ui.button(Rect2(260, 240, 120, 18), "NEW SEED", "reseed")
	ui.button(Rect2(150, 272, 110, 18), "CRT: %s" % ("ON" if g.crt else "OFF"), "crt")
	ui.button(Rect2(265, 272, 110, 18), "MOTION: %s" % ("LOW" if g.reduced_motion else "FULL"), "motion")
	ui.button(Rect2(380, 272, 110, 18), "TIPS: %s" % ("ON" if g.tips else "OFF"), "tips")
	ui.button(Rect2(150, 296, 110, 18), "COMBAT LAB", "lab", ["open"])
	ui.button(Rect2(265, 296, 110, 18), "HOW TO PLAY", "help")
	ui.button(Rect2(380, 296, 110, 18), "MODE: %s" % ("POKER" if g.legacy else "PROTOCOL"), "legacy", null, "", DsPalette.ORANGE,
		"POKER is the earlier prototype, kept to compare.")
	if not g.legacy:
		ui.button(Rect2(200, 318, 116, 18), "DECK: %s" % DsRules.TABLE[g.preset].name, "preset", null, "", DsPalette.GOLD,
			"Hand size, registers and bandwidth of a run.")
		ui.button(Rect2(324, 318, 116, 18), "SYNC: %s" % DsRules.SYNC_NAMES[g.sync_variant], "sync", null, "", DsPalette.PLAYER,
			"DIRECT multiplies by the number of cards. PROGRESSIVE gives x2, x2, x3, x4.")
	ui.text(Vector2(320, 342), "Mouse, keyboard or gamepad. Experimental prototype.", DsPalette.INACTIVE, 1, 1)


static func ending(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run
	var colour := DsPalette.POSITIVE if run.won else DsPalette.DANGER
	ui.panel(Rect2(130, 40, 380, 280), DsPalette.PANEL, colour)
	ui.icon("aurum" if run.won else "judge", Vector2(294, 56), colour, 4 if run.won else 2)
	ui.text(Vector2(320, 112), "AURUM BREACHED" if run.won else "SIGNAL LOST", colour, 3, 1)
	ui.text(Vector2(320, 140), run.end_reason, DsPalette.TEXT, 0, 1)
	var best := 0
	for s in run.stats.hand_scores:
		best = maxi(best, s)
	var lines := [
		"Seed %d" % run.seed_value,
		"Trace %d/%d    steps %d" % [run.trace, DsBalance.TRACE_BUDGET, run.stats.steps],
		"Breaches won %d, lost %d" % [run.stats.wins, run.stats.losses],
		"Best %s %d    integrity %d" % ["BREACH" if g.proto() else "hand", best, run.integrity],
		"Daemons: " + (", ".join(run.daemons.map(func(d): return DsHud.short_name(run.daemon_def(d).name))) if not run.daemons.is_empty() else "none"),
	]
	for i in lines.size():
		ui.text(Vector2(320, 162 + i * 15), lines[i], DsPalette.MUTED, 0, 1)
	ui.button(Rect2(170, 248, 140, 26), "NEW SEED  [ENTER]", "new_run", null, "", DsPalette.PLAYER)
	ui.button(Rect2(330, 248, 140, 26), "REPLAY SEED", "replay")
	ui.button(Rect2(260, 282, 120, 18), "TITLE", "title")


static func help(g: DsGame) -> void:
	var ui := g.ui
	var r := Rect2(70, 20, 500, 320)
	_window(g, r, "HOW TO PLAY")
	var rows := [
		["GOAL", "Build a deck and Daemons, then beat THE JUDGE."],
		["MOVE", "Click a node, click again to go. WASD / arrows step. 1 Trace per step."],
		["BREACH", "Pick up to 5 cards. Only cards forming the hand score. 1 Trace per hand."],
		["SCORE", "POWER x AMPLIFICATION. A security's weak suit doubles card rank value."],
		["TRACE", "25% harder firewalls, 50% new ones, 75% routes close, 100% the Hunter."],
		["ROUTER", "L: LINK two aligned nodes. C: CUT a link. Both work near the Router."],
		["SCAN", "X: reveal hidden nodes and links. B: jump between planted Backdoors."],
		["FAILING", "Lose integrity and stay put. Zero integrity or losing to THE JUDGE ends it."],
		["BREACH KEYS", "1-8 or arrows+up select, ENTER execute, X discard, R/T sort."],
		["OTHER", "E use site, TAB deck, ESC cancel, H this help, F1 debug."],
		["GAMEPAD", "D-pad move, A confirm, B cancel, X use/execute, Y scan/discard."],
	]
	var y := r.position.y + 28
	for row in rows:
		ui.text(Vector2(r.position.x + 12, y), row[0], DsPalette.PLAYER, 1)
		y = ui.paragraph(Vector2(r.position.x + 90, y - 1), row[1], r.size.x - 100) + 7


static func deck(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run
	if run == null:
		return
	var r := Rect2(30, 14, 580, 332)
	_window(g, r, "DECK  %d cards" % run.deck.size())
	var in_draw := {}
	if run.enc != null:
		for c in run.enc.draw:
			in_draw[c.uid] = true
		ui.text(Vector2(r.position.x + 130, r.position.y + 7), "dim = already dealt this breach", DsPalette.MUTED, 1)
	_grid(g, r.position + Vector2(10, 28), in_draw, false)
	var y := r.position.y + 214
	ui.text(Vector2(r.position.x + 10, y), "DAEMONS", DsPalette.MUTED, 1)
	if run.daemons.is_empty():
		ui.text(Vector2(r.position.x + 10, y + 12), "None installed yet.", DsPalette.INACTIVE)
	for i in run.daemons.size():
		var d := DsDaemons.get_def(run.daemons[i])
		var at := Vector2(r.position.x + 10 + (i / 3) * 285, y + 12 + (i % 3) * 32)
		ui.icon(d.id, at, DsPalette.RARE if d.rarity == &"rare" else DsPalette.PLAYER, 2)
		ui.text(at + Vector2(28, -1), d.name, DsPalette.GOLD)
		ui.paragraph(at + Vector2(28, 10), d.text, 244, DsPalette.TEXT, 1)


## The deck as four suit rows. `pickable` cards become click targets.
static func _grid(g: DsGame, at: Vector2, in_draw: Dictionary, pickable: bool) -> void:
	var ui := g.ui
	var run := g.run
	for suit in 4:
		var cards: Array = run.deck.filter(func(c): return c.suit == suit)
		cards.sort_custom(func(a, b): return a.rank < b.rank if a.rank != b.rank else a.uid < b.uid)
		var y := at.y + suit * 44
		ui.icon(SUIT_NAMES[suit], Vector2(at.x, y + 9), DsUi.suit_light(suit))
		ui.text(Vector2(at.x + 3, y + 20), str(cards.size()), DsPalette.MUTED, 1, 1)
		var spacing: float = minf(36.0, 536.0 / maxf(1.0, cards.size()))
		for i in cards.size():
			var c: CardInstance = cards[i]
			var box := Rect2(at.x + 14 + i * spacing, y, 26, 36)
			if pickable and g.pick_card == c.uid:
				box.position.y -= 4
			ui.card(c, box, run.enc != null and not in_draw.has(c.uid))
			if pickable:
				if g.pick_card == c.uid:
					ui.frame(box.grow(2), DsPalette.PLAYER)
				ui.hit(Rect2(box.position, Vector2(spacing, 36)), "pick_card", c.uid, "", DsCard.name_of(c))


static func picker(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run
	if run.offer.is_empty():
		g.overlay = &""
		return
	if g.proto():
		DsProtocolScreens.picker(g)
		return
	var kind: StringName = run.offer.options[g.pick_index].kind
	var r := Rect2(30, 30, 580, 300)
	var what: String = {&"upgrade": "UPGRADE a card (+10 power when it scores)", &"remove": "REMOVE a card",
		&"duplicate": "COPY a card", &"suit": "CHANGE a card's suit"}[kind]
	_window(g, r, what)
	_grid(g, r.position + Vector2(10, 30), {}, true)
	var card := run.card_by_uid(g.pick_card)
	var y := r.position.y + 222
	if card == null:
		ui.text(Vector2(320, y), "Pick a card.", DsPalette.MUTED, 0, 1)
	elif g.overlay == &"pick_suit":
		ui.text(Vector2(320, y), "Convert %s to:" % DsCard.name_of(card), DsPalette.TEXT, 0, 1)
		for suit in 4:
			var b := Rect2(214 + suit * 54, y + 18, 46, 28)
			ui.button(b, "", "pick_suit", suit, "Already that suit." if suit == card.suit else "")
			ui.icon(SUIT_NAMES[suit], b.position + Vector2(16, 7), DsUi.suit_light(suit), 2)
	else:
		ui.button(Rect2(230, y + 8, 180, 26), "CONFIRM: %s" % DsCard.name_of(card), "pick_card", card.uid, "", DsPalette.PLAYER)


static func slot_picker(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run
	var r := Rect2(100, 80, 440, 200)
	_window(g, r, "SLOTS FULL: REPLACE WHICH DAEMON?")
	for i in run.daemons.size():
		var d := run.daemon_def(run.daemons[i])
		var box := Rect2(r.position.x + 10 + (i % 2) * 212, r.position.y + 28 + (i / 2) * 54, 208, 50)
		ui.button(box, "", "pick_slot", i, "", DsPalette.DANGER)
		ui.icon(d.id, box.position + Vector2(5, 14), DsPalette.TEXT, 2)
		ui.text(box.position + Vector2(32, 4), d.name, DsPalette.GOLD)
		ui.paragraph(box.position + Vector2(32, 17), d.text, 170, DsPalette.TEXT, 1)


static func _describe(run: DsRun, opt: Dictionary) -> Array:
	match opt.kind:
		&"daemon":
			var d := run.daemon_def(opt.id)
			var text: String = d.text
			if opt.has("bonus"):
				text += " Also +%d credits." % opt.bonus
			return [d.id, d.name, text, DsPalette.RARE if d.rarity == &"rare" else DsPalette.PLAYER, String(d.rarity).to_upper() + " DAEMON"]
		&"credits":
			return ["credit", "%d CREDITS" % opt.amount, "Spend at a Black Market.", DsPalette.GOLD, "FUNDS"]
		&"upgrade":
			var gain: int = DsBalance.PROTOCOL_UPGRADE if run is DsProtocolRun else DsBalance.UPGRADE_POWER
			return ["workshop", "UPGRADE CARD", ("A card gains +%d Power." if run is DsProtocolRun else "A card gains +%d power when it scores.") % gain, DsPalette.RARE, "DECK"]
		&"remove":
			return ["cut", "REMOVE CARD", "Thin the deck (minimum %d)." % run.min_deck(), DsPalette.DANGER, "DECK"]
		&"duplicate":
			return ["cache", "COPY CARD", "Add a second copy of a card.", DsPalette.POSITIVE, "DECK"]
		&"suit":
			if run is DsProtocolRun:
				return ["jump", "CONVERT CARD", "Change a card's protocol.", DsPalette.PLAYER, "DECK"]
			return ["jump", "CHANGE SUIT", "Move a card to another suit.", DsPalette.PLAYER, "DECK"]
		&"card":
			return [DsProtocol.ICONS[opt.protocol], "%s %d%s" % [DsProtocol.NAMES[opt.protocol], opt.value, " +" if opt.boost else ""],
				"Add this card to the deck.", DsUi.protocol_light(opt.protocol), "NEW CARD"]
		&"hardware":
			var part: Dictionary = DsProtocolRun.HARDWARE[opt.id]
			return [part.icon, part.name, part.text, DsPalette.ORANGE, "HARDWARE"]
		&"heal":
			return ["heart_ui", "REPAIRS", "", DsPalette.POSITIVE, ""]
		&"cool":
			return ["scan", "WIPE LOGS", "Trace -%d." % opt.amount, DsPalette.PLAYER, "SAFEHOUSE"]
	return ["unknown", "?", "", DsPalette.TEXT, ""]


static func offer(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run
	var o := run.offer
	var count: int = o.options.size()
	# More than five options wrap onto a second, shorter row.
	var per := count if count <= 5 else (count + 1) / 2
	var rows := 1 if count <= 5 else 2
	var w := 92.0 if rows == 1 else 104.0
	var height := 158.0 if rows == 1 else 130.0
	var total: float = maxf(300.0, per * (w + 6) + 14)
	var r := Rect2(floorf(368 - total / 2), 56 if rows == 1 else 38, total, 38 + rows * (height + 4))
	ui.hits.clear()
	ui.tip = ""
	ui.panel(r, DsPalette.PANEL, DsPalette.GOLD)
	ui.text(r.position + Vector2(10, 6), o.title, DsPalette.GOLD, 2)
	if o.kind == &"market":
		ui.text(Vector2(r.position.x + 110, r.position.y + 8), "you have %d cr" % run.credits, DsPalette.MUTED)
	var leave := "SKIP REWARD" if o.kind == &"spoils" else "LEAVE [ESC]"
	ui.button(Rect2(r.end.x - 76, r.position.y + 6, 68, 14), leave, "leave")
	var x := r.position.x + (total - per * (w + 6) + 6) / 2.0
	for i in count:
		var opt: Dictionary = o.options[i]
		var info := _describe(run, opt)
		if opt.kind == &"heal":
			info = ["heart_ui", "REPAIRS", "Integrity +%d." % opt.amount, DsPalette.POSITIVE, "SAFEHOUSE"]
		var box := Rect2(x + (i % per) * (w + 6), r.position.y + 28 + (i / per) * (height + 4), w, height)
		var why := run.choice_block(i)
		ui.rect(box, DsPalette.BG)
		if why == "" and ui.over(box):
			ui.rect(box, DsPalette.RAISED)
		ui.frame(box, info[3] if why == "" else DsPalette.INACTIVE)
		var scale := 3 if info[0] in ["heart_ui", "credit", "tri", "square", "circle", "diamond"] else 2
		var top := 8.0 if rows == 1 else 4.0
		ui.icon(info[0], box.position + Vector2(box.size.x / 2 - 11, top), info[3] if why == "" else DsPalette.INACTIVE, scale)
		var y := ui.paragraph(Vector2(box.get_center().x, box.position.y + top + 28), info[1], w - 6, DsPalette.GOLD, 0, 1)
		if rows == 1:
			ui.text(Vector2(box.get_center().x, y), info[4], DsPalette.INACTIVE, 1, 1)
			y += 12
		ui.paragraph(Vector2(box.get_center().x, y), info[2], w - 8, DsPalette.TEXT if why == "" else DsPalette.INACTIVE, 1, 1)
		var foot := "[%d] %s" % [i + 1, "BUY %d cr" % opt.price if opt.has("price") else "TAKE"]
		if opt.get("sold", false):
			foot = "SOLD"
		ui.text(Vector2(box.get_center().x, box.end.y - 13), foot, info[3] if why == "" else DsPalette.INACTIVE, 0, 1)
		ui.hit(box, "choose", i, why)


static func hunter_banner(g: DsGame) -> void:
	var ui := g.ui
	var r := Rect2(0, 110, 640, 110)
	ui.hits.clear()
	ui.rect(r, DsPalette.BG)
	ui.rect(Rect2(0, 110, 640, 3), DsPalette.DANGER)
	ui.rect(Rect2(0, 217, 640, 3), DsPalette.DANGER)
	ui.icon("judge", Vector2(110, 129), DsPalette.DANGER, 3)
	ui.text(Vector2(360, 130), "TRACE COMPLETE", DsPalette.TEXT, 2, 1)
	ui.text(Vector2(360, 150), "THE JUDGE IS HUNTING", DsPalette.DANGER, 3, 1)
	ui.text(Vector2(360, 184), "It moves as you act. Red marks its next step.", DsPalette.GOLD, 0, 1)
	ui.text(Vector2(360, 198), "click to continue", DsPalette.MUTED, 1, 1)
	ui.hit(Rect2(Vector2.ZERO, DsGame.VIEW), "none")


static func debug(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run
	if run == null:
		return
	var r := Rect2(150, 50, 340, 260)
	_window(g, r, "DEVELOPER DEBUG (not gameplay)", "close", DsPalette.DANGER)
	var free := run.unowned()
	var next: String = run.daemon_def(free[g.debug_daemon % free.size()]).name if not free.is_empty() else "-"
	var buttons := [
		["copy", "Copy seed %d" % run.seed_value], ["restart", "Restart this seed"],
		["new", "New seed"], ["reveal", "Reveal map"],
		["credits", "+10 credits"], ["drop_daemon", "Uninstall last Daemon"],
		["daemon", "Install " + next], ["next_daemon", "Next Daemon"],
		["encounter", "Trigger a breach"], ["trace", "Advance Trace +5"],
		["hunter", "Spawn the Hunter"], ["win", "Set breach target to 1"],
	]
	for i in buttons.size():
		var box := Rect2(r.position.x + 10 + (i % 2) * 162, r.position.y + 28 + (i / 2) * 26, 158, 22)
		ui.button(box, buttons[i][1], "debug", buttons[i][0], "", DsPalette.DANGER)
	ui.paragraph(r.position + Vector2(10, 192), "Graph: " + run.debug_components(), 320, DsPalette.MUTED)
	ui.text(r.position + Vector2(10, 226), "Map signature %d" % hash(run.map.signature()), DsPalette.INACTIVE, 1)
