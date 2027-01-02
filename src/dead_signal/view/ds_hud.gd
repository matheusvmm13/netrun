class_name DsHud
extends RefCounted
## The Trace timeline and the player sidebar, shared by Netspace and the breach screen.


static func top(g: DsGame) -> void:
	var run := g.run
	var ui := g.ui
	ui.panel(Rect2(0, 0, 640, 34))
	ui.icon("aurum", Vector2(6, 11), DsPalette.GOLD)
	ui.text(Vector2(24, 4), "AURUM", DsPalette.GOLD, 2)
	ui.text(Vector2(24, 19), "seed %d" % run.seed_value, DsPalette.MUTED, 1)
	ui.hit(Rect2(22, 17, 62, 13), "copy_seed", null, "", "Click to copy the seed.")
	var x := 96.0
	var tick := 6.0
	var budget := DsBalance.TRACE_BUDGET
	ui.text(Vector2(x, 2), "TRACE %d/%d" % [run.trace, budget], DsPalette.DANGER if run.trace * 4 >= budget * 3 else DsPalette.TEXT)
	for i in budget:
		var stage := i * 4 / budget
		var lit := i < run.trace
		var colour: Color = [DsPalette.PLAYER, DsPalette.GOLD, DsPalette.GOLD, DsPalette.DANGER][stage]
		ui.rect(Rect2(x + i * tick, 19, tick - 1, 8), colour if lit else DsPalette.RAISED)
	var marks := {25: "WATCH", 50: "ARMED", 75: "LOCKDOWN", 100: "HUNTER"}
	for pct in marks:
		var at: float = x + budget * tick * pct / 100.0
		ui.rect(Rect2(at - 1, 15, 1, 14), DsPalette.TEXT)
		var last: bool = pct == 100
		ui.text(Vector2(at - 2 if last else at + 3, 5), marks[pct], DsPalette.DANGER if run.thresholds_hit.has(pct) else DsPalette.MUTED, 1, 2 if last else 0)
	ui.hit(Rect2(x, 14, budget * tick, 16), "none", null, "",
		"25%%: firewalls harder. 50%%: new firewalls. 75%%: routes close, LINK/CUT +1. 100%%: THE JUDGE.")
	# Hunter
	var box := Rect2(464, 3, 28, 28)
	ui.rect(box, DsPalette.BG)
	ui.icon("judge", box.position + Vector2(2, 2), DsPalette.DANGER)
	ui.frame(box, DsPalette.DANGER)
	ui.text(Vector2(497, 3), "THE JUDGE", DsPalette.DANGER, 2)
	var status := "deploys in %d" % (budget - run.trace)
	if run.deployed():
		var away: int = run.map.distances(run.hunter_at).get(run.player, -1)
		status = "ISOLATED" if away < 0 else "%d away, %s" % [away, run.hunter_speed_text()]
	ui.text(Vector2(497, 19), status, DsPalette.TEXT, 1)
	var rule := "Boss: playing a hand type a second time halves its score. Target %d in 5 hands." % run.target_for(&"hunter")
	if run is DsProtocolRun:
		rule = "Boss BLACKLIST: numbers you just ran give half Power next time. Target %d, %d bandwidth." % [
			run.target_for(&"hunter"), (run as DsProtocolRun).bandwidth_for(&"hunter")]
	ui.hit(Rect2(464, 3, 130, 28), "none", null, "", rule)
	ui.button(Rect2(602, 8, 32, 18), "HELP", "help")


static func sidebar(g: DsGame) -> void:
	var run := g.run
	var ui := g.ui
	ui.panel(Rect2(0, 34, 96, 326))
	ui.icon("heart_ui", Vector2(7, 42), DsPalette.DANGER)
	ui.text(Vector2(18, 39), "%d/%d" % [run.integrity, DsBalance.INTEGRITY], DsPalette.TEXT, 2)
	ui.icon("credit", Vector2(62, 42), DsPalette.GOLD)
	ui.text(Vector2(72, 39), str(run.credits), DsPalette.GOLD, 2)
	ui.hit(Rect2(4, 38, 52, 14), "none", null, "", "Integrity. At zero the run ends.")
	ui.hit(Rect2(58, 38, 34, 14), "none", null, "", "Credits, spent at a Black Market.")
	ui.text(Vector2(6, 55), "DAEMONS", DsPalette.MUTED, 1)
	var armed: Array = []
	if run is DsProtocolRun and g.screen == &"breach" and run.enc != null and g.playback.is_empty():
		armed = (run as DsProtocolRun).preview(g.chosen).get("daemons", [])
	for i in DsBalance.SLOTS:
		var r := Rect2(5 + (i % 2) * 44, 65 + (i / 2) * 36, 42, 34)
		ui.rect(r, DsPalette.BG)
		if i < run.daemons.size():
			var d := run.daemon_def(run.daemons[i])
			var colour := DsPalette.RARE if d.rarity == &"rare" else DsPalette.PLAYER
			var fired := glowing(g, d.id)
			if fired:
				if not g.reduced_motion:
					r.position.x += 3
				ui.rect(r, colour)
				colour = DsPalette.BG
			ui.frame(r, DsPalette.RARE if d.rarity == &"rare" else DsPalette.PLAYER)
			# Lit while the selected cards would trigger it.
			if not fired and armed.has(d.id):
				ui.frame(r.grow(1), DsPalette.TEXT)
				ui.frame(r.grow(-1), DsPalette.TEXT)
			ui.icon(d.id, r.position + Vector2(10, 2), colour, 2)
			ui.text(Vector2(r.get_center().x, r.position.y + 24), short_name(d.name), colour if colour == DsPalette.BG else DsPalette.TEXT, 1, 1)
			ui.hit(r, "none", null, "", "%s: %s" % [d.name, d.text])
		else:
			ui.frame(r, DsPalette.RAISED)
			ui.text(r.get_center() - Vector2(0, 5), str(i + 1), DsPalette.INACTIVE, 1, 1)
	var y := 176.0
	var cmds := [
		[&"link", "LINK [L]", run.link_cost(), "Join two aligned nodes near a Router."],
		[&"cut", "CUT [C]", run.cut_cost(), "Destroy a link near a Router. Reroutes THE JUDGE."],
		[&"scan", "SCAN [X]", DsBalance.COST_SCAN, "Reveal hidden nodes and links nearby."],
		[&"backdoor", "BACKDOOR [B]", DsBalance.COST_BACKDOOR, "Jump between planted Backdoors."],
	]
	for c in cmds:
		var why := run.command_block(c[0]) if g.screen == &"net" else "Only in Netspace."
		var r := Rect2(5, y, 86, 20)
		ui.button(r, "", "cmd", c[0], why, DsPalette.POSITIVE, c[3], g.mode != &"" and String(g.mode).begins_with(String(c[0])))
		var ink := DsPalette.TEXT if why == "" else DsPalette.INACTIVE
		ui.icon("jump" if c[0] == &"backdoor" else String(c[0]), r.position + Vector2(5, 5), ink)
		ui.text(r.position + Vector2(18, 4), String(c[1]), ink, 1)
		ui.text(Vector2(r.end.x - 3, r.position.y + 11), "%dT" % c[2], DsPalette.GOLD if why == "" else DsPalette.INACTIVE, 1, 2)
		y += 23
	if run.tunnel_charges > 0:
		ui.text(Vector2(48, y), "free LINK x%d" % run.tunnel_charges, DsPalette.POSITIVE, 1, 1)
	if run.overflow > 0:
		ui.text(Vector2(48, y + 9), "overflow +%d" % run.overflow, DsPalette.GOLD, 1, 1)
	if run.zero_day_armed and run.has(&"zeroday"):
		ui.text(Vector2(48, y + 18), "ZERO DAY armed", DsPalette.RARE, 1, 1)
	if run is DsProtocolRun:
		var fitted: Array[StringName] = (run as DsProtocolRun).hardware
		for i in DsBalance.HARDWARE_SLOTS:
			var r := Rect2(5 + i * 44, 295, 42, 19)
			ui.rect(r, DsPalette.BG)
			if i < fitted.size():
				var part: Dictionary = DsProtocolRun.HARDWARE[fitted[i]]
				ui.frame(r, DsPalette.ORANGE)
				ui.icon(part.icon, r.position + Vector2(15, 4), DsPalette.ORANGE)
				ui.hit(r, "none", null, "", "%s: %s" % [part.name, part.text])
			else:
				ui.frame(r, DsPalette.RAISED)
				ui.text(Vector2(r.get_center().x, r.position.y + 5), "HW", DsPalette.INACTIVE, 1, 1)
				ui.hit(r, "none", null, "", "Empty hardware slot.")
	ui.button(Rect2(5, 318, 86, 18), "DECK %d  [TAB]" % run.deck.size(), "deck")
	if g.lab.active:
		ui.button(Rect2(5, 340, 86, 16), "EXIT LAB", "lab", ["leave"], "", DsPalette.PLAYER)
	else:
		ui.text(Vector2(48, 343), "F1 debug", DsPalette.INACTIVE, 1, 1)


static func short_name(name: String) -> String:
	return {"TWIN.EXE": "TWIN", "BLOODSPORT": "BLOOD", "OVERFLOW": "OVRFLW", "GHOST PROTOCOL": "PROTO",
		"BACKLASH": "BKLASH", "ZERO DAY": "0-DAY", "SANDBOX": "SNDBOX", "CASCADE": "CASCDE",
		"OVERCLOCK": "OVRCLK", "RESONANCE": "RESON", "UNDERFLOW": "UNDRFL", "COMPRESSION": "COMPRS",
		"MICROCODE": "uCODE", "DIVIDEND": "DIVID"}.get(name, name)


## True while the playing hand is on a step this Daemon caused.
static func glowing(g: DsGame, id: StringName) -> bool:
	if g.playback.is_empty():
		return false
	var steps: Array = g.playback.result.steps
	var beat: int = g.playback.beat - 1
	if beat < 0 or beat >= steps.size():
		return false
	var s: Dictionary = steps[beat]
	var name := String(g.run.daemon_def(id).name)
	# "GHOST" must not light for a GHOST protocol card.
	if g.run is DsProtocolRun:
		return s.source == id or String(s.label).begins_with(name + " ")
	return s.source == id or String(s.label).contains(name)
