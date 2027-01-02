class_name DsProtocolScreens
extends RefCounted
## Deck, pickers, help and the tutorial of Protocol Combat.


static func _cards_of(run: DsRun, protocol: int) -> Array:
	var cards: Array = run.deck.filter(func(c): return c.suit == protocol)
	cards.sort_custom(func(a, b): return a.rank < b.rank if a.rank != b.rank else a.uid < b.uid)
	return cards


## One row per protocol. `pickable` cards become click targets.
static func _grid(g: DsGame, at: Vector2, pickable: bool) -> void:
	var ui := g.ui
	var run := g.run as DsProtocolRun
	var in_draw := {}
	if run.enc != null:
		for c in run.enc.draw:
			in_draw[c.uid] = true
	var rows := maxi(3, run.rules.protocols)
	var step := 42.0 if rows == 3 else 34.0
	for p in run.rules.protocols:
		var cards := _cards_of(run, p)
		var y := at.y + p * step
		ui.icon(DsProtocol.ICONS[p], Vector2(at.x + 2, y + 6), DsUi.protocol_light(p))
		ui.text(Vector2(at.x + 5, y + 18), str(cards.size()), DsPalette.MUTED, 1, 1)
		var spacing: float = minf(30.0, 536.0 / maxf(1.0, cards.size()))
		for i in cards.size():
			var c: CardInstance = cards[i]
			var box := Rect2(at.x + 16 + i * spacing, y, 24, step - 6)
			if pickable and g.pick_card == c.uid:
				box.position.y -= 4
			ui.pcard(c, box, run.enc != null and not pickable and not in_draw.has(c.uid))
			if pickable:
				if g.pick_card == c.uid:
					ui.frame(box.grow(2), DsPalette.PLAYER)
				ui.hit(Rect2(box.position, Vector2(spacing, box.size.y)), "pick_card", c.uid, "", DsProtocol.card_name(c))


static func deck(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run as DsProtocolRun
	var r := Rect2(30, 8, 580, 344)
	DsScreens._window(g, r, "DECK  %d cards" % run.deck.size())
	if run.enc != null:
		ui.text(Vector2(r.position.x + 130, r.position.y + 7), "dim = not in the draw pile", DsPalette.MUTED, 1)
	_grid(g, r.position + Vector2(10, 28), false)
	var y := r.position.y + 28 + maxi(3, run.rules.protocols) * 42
	var by_value := {}
	var copies := {}
	var upgraded := 0
	for c in run.deck:
		by_value[c.rank] = by_value.get(c.rank, 0) + 1
		var key := "%s %d" % [DsProtocol.NAMES[c.suit], c.rank]
		copies[key] = copies.get(key, 0) + 1
		upgraded += int(DsProtocol.upgraded(c))
	var values: Array = by_value.keys()
	values.sort()
	ui.text(Vector2(r.position.x + 10, y), "BY VALUE  " + "  ".join(values.map(func(v): return "%d:%d" % [v, by_value[v]])), DsPalette.TEXT)
	var doubles: Array = copies.keys().filter(func(k): return copies[k] > 1)
	ui.paragraph(Vector2(r.position.x + 10, y + 12), "Upgraded: %d.  Copies: %s" % [upgraded,
		", ".join(doubles.map(func(k): return "%s x%d" % [k, copies[k]])) if not doubles.is_empty() else "none (a pair can't be both a repeat and synced yet)"], 560, DsPalette.MUTED, 1)
	y += 34
	ui.text(Vector2(r.position.x + 10, y), "DAEMONS", DsPalette.MUTED, 1)
	if run.daemons.is_empty():
		ui.text(Vector2(r.position.x + 10, y + 12), "None installed yet.", DsPalette.INACTIVE)
	for i in run.daemons.size():
		var d := run.daemon_def(run.daemons[i])
		var at := Vector2(r.position.x + 10 + (i / 3) * 285, y + 11 + (i % 3) * 28)
		ui.icon(d.id, at, DsPalette.RARE if d.rarity == &"rare" else DsPalette.PLAYER, 2)
		ui.text(at + Vector2(28, -1), d.name, DsPalette.GOLD)
		ui.paragraph(at + Vector2(28, 10), d.text, 250, DsPalette.TEXT, 1)


static func picker(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run as DsProtocolRun
	var kind: StringName = run.offer.options[g.pick_index].kind
	var r := Rect2(30, 30, 580, 300)
	var what: String = {&"upgrade": "UPGRADE a card (+%d Power)" % DsBalance.PROTOCOL_UPGRADE, &"remove": "REMOVE a card",
		&"duplicate": "COPY a card", &"suit": "CONVERT a card's protocol"}[kind]
	DsScreens._window(g, r, what)
	_grid(g, r.position + Vector2(10, 30), true)
	var card := run.card_by_uid(g.pick_card)
	var y := r.position.y + 210
	if card == null:
		ui.text(Vector2(320, y), "Pick a card.", DsPalette.MUTED, 0, 1)
	elif g.overlay == &"pick_suit":
		ui.text(Vector2(320, y), "Convert %s to:" % DsProtocol.card_name(card), DsPalette.TEXT, 0, 1)
		var count := run.rules.protocols
		for p in count:
			var b := Rect2(320 - count * 45 + p * 90, y + 18, 84, 28)
			ui.button(b, "", "pick_suit", p, "Already that protocol." if p == card.suit else "")
			ui.icon(DsProtocol.ICONS[p], b.position + Vector2(8, 10), DsUi.protocol_light(p))
			ui.text(b.position + Vector2(20, 8), DsProtocol.NAMES[p], DsUi.protocol_light(p))
	else:
		ui.button(Rect2(230, y + 8, 180, 26), "CONFIRM: %s" % DsProtocol.card_name(card), "pick_card", card.uid, "", DsPalette.PLAYER)


static func hardware_picker(g: DsGame) -> void:
	var ui := g.ui
	var run := g.run as DsProtocolRun
	var r := Rect2(100, 110, 440, 110)
	DsScreens._window(g, r, "SLOTS FULL: REPLACE WHICH HARDWARE?")
	for i in run.hardware.size():
		var part: Dictionary = DsProtocolRun.HARDWARE[run.hardware[i]]
		var box := Rect2(r.position.x + 10 + i * 212, r.position.y + 30, 208, 60)
		ui.button(box, "", "pick_hw", i, "", DsPalette.DANGER)
		ui.icon(part.icon, box.position + Vector2(5, 18), DsPalette.ORANGE, 2)
		ui.text(box.position + Vector2(32, 6), part.name, DsPalette.GOLD)
		ui.paragraph(box.position + Vector2(32, 20), part.text, 170, DsPalette.TEXT, 1)


static func help(g: DsGame) -> void:
	var ui := g.ui
	var r := Rect2(60, 8, 520, 344)
	DsScreens._window(g, r, "HOW TO PLAY")
	var direct: bool = g.sync_variant == &"direct"
	var rows := [
		["SCORE", "POWER x REP x SYNC = BREACH."],
		["ADD", "Every selected number adds to POWER."],
		["REPLICATE", "Every repeated number adds 1 to REP."],
		["SYNC", "One protocol only: multiply by the number of cards." if direct else "One protocol only: x2, x2, x3, x4 for 2 to 5 cards."],
		["BANDWIDTH", "Each card run costs 1. Each execution adds 1 Trace."],
		["BREACH", "Reach the target before bandwidth runs out. Unused cards stay in hand."],
		["DISCARD", "Swap selected cards. Costs no bandwidth and no Trace."],
		["THE JUDGE", "BLACKLIST: numbers you just ran give half Power on the next execution."],
		["MOVE", "Click a node, click again to go. WASD / arrows step. 1 Trace per step."],
		["TRACE", "25% harder firewalls, 50% new ones, 75% routes close, 100% the Hunter."],
		["HACKS", "L: LINK. C: CUT (near a Router). X: SCAN. B: jump between Backdoors."],
		["KEYS", "1-9 select, ENTER execute, X discard, ESC clear, R/T sort, TAB deck, E use."],
		["GAMEPAD", "D-pad move, A select/confirm, B cancel, X execute, Y discard, Back deck."],
	]
	var y := r.position.y + 28
	for row in rows:
		ui.text(Vector2(r.position.x + 12, y), row[0], DsPalette.PLAYER, 1)
		y = ui.paragraph(Vector2(r.position.x + 90, y - 1), row[1], r.size.x - 100) + 5
	ui.button(Rect2(250, r.end.y - 24, 140, 18), "INTERACTIVE TUTORIAL", "tutorial", null, "", DsPalette.ORANGE)


## [title, explanation, cards as [value, protocol]]
static func lessons(variant: StringName) -> Array:
	return [
		["ADD", "Every number contributes Power.", [[3, 0], [5, 1], [7, 2]]],
		["REPLICATE", "Every repeated number adds one to REP.", [[7, 0], [7, 2], [5, 1]]],
		["SYNC", "Play a single protocol to multiply by the number of cards." if variant == &"direct"
			else "Play a single protocol to multiply: x2, x2, x3, x4 for 2 to 5 cards.", [[3, 0], [5, 0], [7, 0]]],
		["STACK", "REP and SYNC multiply together. Each card run costs 1 bandwidth, each execution 1 Trace.", [[5, 0], [5, 0], [8, 0]]],
	]


## Four short examples. Click a card to take it out and watch the formula change.
static func tutorial(g: DsGame) -> void:
	var ui := g.ui
	var pages := lessons(g.sync_variant)
	g.tutorial_page = clampi(g.tutorial_page, 0, pages.size() - 1)
	var page: Array = pages[g.tutorial_page]
	var r := Rect2(40, 40, 560, 280)
	DsScreens._window(g, r, "TUTORIAL %d/%d  %s" % [g.tutorial_page + 1, pages.size(), page[0]], "")
	ui.button(Rect2(r.end.x - 78, r.position.y + 5, 70, 14), "SKIP [ESC]", "tut", 0)
	ui.text(Vector2(320, 68), page[1], DsPalette.TEXT, 0, 1)
	var used: Array = []
	var cards: Array = page[2]
	for i in cards.size():
		var c := CardInstance.make(i + 1, cards[i][0], cards[i][1])
		var on := not g.tutorial_off.has(i)
		var box := Rect2(320 - cards.size() * 27 + i * 54 + 3, 88 if on else 96, 46, 62)
		ui.pcard(c, box, not on)
		ui.hit(box, "tut_card", i, "", "Click to take out or put back.")
		if on:
			used.append(c)
	ui.text(Vector2(320, 168), "click a card to take it out", DsPalette.MUTED, 1, 1)
	var result := DsProtocol.score(used, {"sync": g.sync_variant})
	DsTerminal.formula(ui, 186.0, result.power, result.rep, result.sync, str(result.total), not used.is_empty(), -48.0)
	var sum := " + ".join(used.map(func(c): return str(c.rank)))
	ui.text(Vector2(320, 240), "%s = %s,  then x%d x%d" % [sum if sum != "" else "0", DsProtocol.number(result.power), result.rep, result.sync], DsPalette.TEXT, 0, 1)
	ui.button(Rect2(190, 282, 110, 22), "BACK", "tut", -1, "" if g.tutorial_page > 0 else "First page.")
	if g.tutorial_page < pages.size() - 1:
		ui.button(Rect2(340, 282, 110, 22), "NEXT", "tut", 1, "", DsPalette.PLAYER)
	else:
		ui.button(Rect2(340, 282, 110, 22), "JACK IN", "tut", 0, "", DsPalette.PLAYER)
