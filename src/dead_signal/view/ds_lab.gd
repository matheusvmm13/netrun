class_name DsLab
extends RefCounted
## Combat Lab: set any numbers, equip anything and run a practice breach on a fixed seed.

const PRESETS: Array[StringName] = [&"micro", &"compact", &"tactical", &"extended", &"classic", &"poker"]
const KINDS: Array[StringName] = [&"firewall", &"advanced", &"ice", &"hunter"]
const MODS: Array[StringName] = [&"", &"antivirus", &"scrambler", &"compressor", &"filter", &"amplifier"]
## key, label, min, max
const STEPPERS := [
	["hand", "HAND SIZE", 3, 10], ["registers", "REGISTERS", 1, 5], ["values", "NUMBERS 1-", 3, 13],
	["protocols", "PROTOCOLS", 1, 4], ["bandwidth", "BANDWIDTH", 1, 20], ["discards", "DISCARDS", 0, 9],
	["vuln_bonus", "WEAK BONUS", 0, 12], ["seed", "SEED", 1, 999999],
]

var active := false ## a practice breach is on screen
var preset: StringName = &"tactical"
var rules := DsRules.preset()
var seed := 1
var kind: StringName = &"firewall"
var modifier: StringName = &""
var vuln := 0
var target := 0 ## 0 uses the normal target
var daemons: Array[StringName] = []
var hardware: Array[StringName] = []
var custom: Array = []
var last := ""
var page_daemons := false
var _saved: DsRun
var _saved_screen: StringName = &"title"


func open(g: DsGame) -> void:
	_saved = g.run
	_saved_screen = g.screen
	g.screen = &"lab"
	g.overlay = &""
	last = ""


func leave(g: DsGame) -> void:
	active = false
	g.run = _saved
	g.reset_view()
	g.overlay = &""
	if g.run == null or _saved_screen == &"title":
		g.screen = &"title"
	else:
		g.screen = &"net"
		g._sync_screen()


## The practice breach ended; back to the Lab with its outcome.
func finish(g: DsGame) -> void:
	active = false
	last = "Last practice: %s." % ("breached" if g.run.stats.wins > 0 else "failed")
	g.screen = &"lab"
	g.overlay = &""
	g.chosen.clear()


func _base_target() -> int:
	if preset == &"poker":
		return DsBalance.ENCOUNTERS[kind].target
	return DsProtocolRun.new(seed, rules).target_for(kind)


func practice(g: DsGame) -> void:
	g.reset_view()
	if preset == &"poker":
		var run := DsRun.new(seed)
		run.daemons.assign(daemons.filter(func(d): return DsDaemons.ids().has(d)))
		run.offer = {}
		run._begin_encounter(kind, 0)
		if target > 0:
			run.enc.target = target
		g.run = run
	else:
		var run := DsProtocolRun.new(seed, rules.copy())
		run.daemons.assign(daemons)
		run.hardware.assign(hardware)
		if daemons.has(&"backlash"):
			run.backlashed.assign(["a", "b", "c"])
		run.zero_day_armed = daemons.has(&"zeroday")
		run.lab_encounter(kind, target, modifier, -1 if rules.vuln_bonus == 0 else vuln % rules.protocols, custom)
		g.run = run
	active = true
	g.screen = &""
	g._consume()


func press(g: DsGame, arg: Array) -> void:
	match arg[0]:
		"open": open(g)
		"leave": leave(g)
		"practice": practice(g)
		"preset":
			preset = PRESETS[(PRESETS.find(preset) + 1) % PRESETS.size()]
			if preset != &"poker":
				var next := DsRules.preset(preset, rules.sync)
				rules.preset_id = next.preset_id
				rules.hand_size = next.hand_size
				rules.registers = next.registers
				rules.bandwidth = next.bandwidth
		"sync": rules.sync = &"progressive" if rules.sync == &"direct" else &"direct"
		"wild": rules.wild_one = not rules.wild_one
		"step":
			var key: String = arg[1]
			for s in STEPPERS:
				if s[0] == key:
					if key == "seed":
						seed = clampi(seed + arg[2], s[2], s[3])
					else:
						var field: String = "hand_size" if key == "hand" else key
						rules.set(field, clampi(rules.get(field) + arg[2], s[2], s[3]))
			custom = custom.filter(func(c): return c[0] <= rules.values and c[1] < rules.protocols)
		"kind":
			kind = KINDS[(KINDS.find(kind) + 1) % KINDS.size()]
			target = 0
		"modifier": modifier = MODS[(MODS.find(modifier) + 1) % MODS.size()]
		"vuln": vuln = (vuln + 1) % rules.protocols
		"target":
			target = maxi(5, (target if target > 0 else _base_target()) + arg[1])
		"daemons": page_daemons = not page_daemons
		"daemon":
			if daemons.has(arg[1]):
				daemons.erase(arg[1])
			elif daemons.size() < DsBalance.SLOTS:
				daemons.append(arg[1])
		"hardware":
			if hardware.has(arg[1]):
				hardware.erase(arg[1])
			elif hardware.size() < DsBalance.HARDWARE_SLOTS:
				hardware.append(arg[1])
		"hand": g.overlay = &"lab_hand"
		"clear_hand": custom.clear()


func toggle_custom(card: Array) -> void:
	if card.is_empty():
		custom.clear()
	elif custom.size() < rules.hand_size + 1:
		custom.append(card)


func draw(g: DsGame) -> void:
	var ui := g.ui
	ui.panel(Rect2(4, 4, 632, 352), DsPalette.PANEL, DsPalette.PLAYER)
	ui.text(Vector2(14, 9), "COMBAT LAB", DsPalette.PLAYER, 2)
	var direct: bool = rules.sync == &"direct"
	var poker := preset == &"poker"
	var formula := "legacy poker scoring" if poker else "POWER x REP x SYNC.  REP = 1 + repeats.  SYNC %s" % ("= cards, one protocol" if direct else "= 1,2,2,3,4, one protocol")
	ui.text(Vector2(100, 11), formula, DsPalette.MUTED, 1)
	ui.button(Rect2(552, 8, 76, 16), "BACK [ESC]", "lab", ["leave"])
	ui.button(Rect2(14, 30, 130, 20), "PRESET: %s" % ("POKER" if poker else DsRules.TABLE[preset].name), "lab", ["preset"])
	ui.button(Rect2(148, 30, 150, 20), "SYNC: %s" % ("A PROGRESSIVE" if not direct else "B DIRECT"), "lab", ["sync"], "Poker has no Sync." if poker else "", DsPalette.PLAYER)
	ui.button(Rect2(302, 30, 110, 20), "WILD ONE: %s" % ("ON" if rules.wild_one else "OFF"), "lab", ["wild"], "Poker only." if poker else "", DsPalette.ORANGE, "Experimental: a 1 copies another number for REP.")
	var y := 58.0
	for s in STEPPERS:
		var key: String = s[0]
		var value: int = seed if key == "seed" else rules.get("hand_size" if key == "hand" else key)
		ui.text(Vector2(14, y + 4), s[1], DsPalette.TEXT, 1)
		var why := "Fixed in legacy poker." if poker and key != "seed" else ""
		ui.button(Rect2(92, y, 20, 17), "-", "lab", ["step", key, -1], why)
		ui.text(Vector2(134, y + 3), str(value), DsPalette.GOLD, 0, 1)
		ui.button(Rect2(156, y, 20, 17), "+", "lab", ["step", key, 1], why)
		y += 20
	# Enemy
	ui.text(Vector2(190, 60), "ENEMY", DsPalette.DANGER)
	ui.button(Rect2(190, 74, 150, 18), "%s" % (DsBalance.PROTOCOL_ENCOUNTERS[kind].name), "lab", ["kind"], "", DsPalette.DANGER)
	var mod_name: String = "none" if modifier == &"" else DsProtocol.MODIFIERS[modifier].name
	ui.button(Rect2(190, 95, 150, 18), "RULE: %s" % mod_name, "lab", ["modifier"], "Protocol only." if poker else "", DsPalette.ORANGE,
		"" if modifier == &"" else DsProtocol.MODIFIERS[modifier].text)
	ui.button(Rect2(190, 116, 150, 18), "WEAK: %s" % ("none" if rules.vuln_bonus == 0 or kind == &"hunter" else DsProtocol.NAMES[vuln % rules.protocols]), "lab", ["vuln"], "Protocol only." if poker else "")
	ui.text(Vector2(190, 142), "TARGET", DsPalette.TEXT, 1)
	ui.button(Rect2(232, 138, 24, 17), "-10", "lab", ["target", -10])
	ui.text(Vector2(282, 141), str(target if target > 0 else _base_target()), DsPalette.GOLD, 0, 1)
	ui.button(Rect2(308, 138, 24, 17), "+10", "lab", ["target", 10])
	ui.text(Vector2(190, 164), "HARDWARE (2)", DsPalette.ORANGE, 1)
	var hy := 175.0
	for id in DsProtocolRun.HARDWARE:
		ui.button(Rect2(190, hy, 150, 16), DsProtocolRun.HARDWARE[id].name, "lab", ["hardware", id], "Protocol only." if poker else "", DsPalette.ORANGE, DsProtocolRun.HARDWARE[id].text, hardware.has(id))
		if hardware.has(id):
			ui.rect(Rect2(193, hy + 5, 5, 5), DsPalette.ORANGE)
		hy += 19
	ui.text(Vector2(190, 238), "OPENING HAND", DsPalette.TEXT, 1)
	ui.button(Rect2(190, 249, 150, 18), "CHOOSE CARDS (%d)" % custom.size(), "lab", ["hand"], "Protocol only." if poker else "")
	# Daemons
	ui.text(Vector2(354, 60), "DAEMONS %d/%d" % [daemons.size(), DsBalance.SLOTS], DsPalette.RARE)
	var list: Array = DsDaemons.LIST if poker else DsDaemons.PROTOCOL
	for i in list.size():
		var d: Array = list[i]
		var box := Rect2(354 + (i % 2) * 138, 74 + (i / 2) * 21, 134, 18)
		var on := daemons.has(d[0])
		ui.button(box, d[1], "lab", ["daemon", d[0]], "", DsPalette.RARE, d[4], on)
		if on:
			ui.rect(Rect2(box.position + Vector2(3, 6), Vector2(5, 5)), DsPalette.RARE)
	ui.button(Rect2(190, 310, 150, 32), "PRACTICE  [P]", "lab", ["practice"], "", DsPalette.PLAYER)
	ui.text(Vector2(190, 290), "Same seed replays the same draw.", DsPalette.MUTED, 1)
	ui.text(Vector2(354, 322), last, DsPalette.GOLD)


## The opening-hand picker: click cards in the order you want them.
func draw_hand(g: DsGame) -> void:
	var ui := g.ui
	var r := Rect2(20, 40, 600, 280)
	DsScreens._window(g, r, "OPENING HAND  %d of %d" % [custom.size(), rules.hand_size])
	var step := minf(40.0, 560.0 / rules.values)
	for p in rules.protocols:
		ui.icon(DsProtocol.ICONS[p], Vector2(30, 78 + p * 42), DsUi.protocol_light(p))
		for v in range(1, rules.values + 1):
			var box := Rect2(44 + (v - 1) * step, 68 + p * 42, minf(34.0, step - 2), 36)
			ui.pcard(CardInstance.make(1, v, p), box)
			ui.hit(box, "lab_card", [v, p], "", "Add %s %d. Pick it twice for a copy." % [DsProtocol.NAMES[p], v])
	var x := 40.0
	for c in custom:
		ui.pcard(CardInstance.make(1, c[0], c[1]), Rect2(x, 250, 24, 36))
		x += 28
	ui.button(Rect2(520, 292, 90, 20), "EMPTY HAND", "lab_card", [])
