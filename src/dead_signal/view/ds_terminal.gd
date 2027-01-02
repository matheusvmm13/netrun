class_name DsTerminal
extends RefCounted
## The Protocol Combat cyberdeck: security, registers, POWER x REP x SYNC = BREACH, and the hand.

const CARD := Vector2(46, 62)
const HAND_Y := 256.0
const MID := 368.0


static func draw(g: DsGame) -> void:
	var run := g.run as DsProtocolRun
	DsHud.top(g)
	DsHud.sidebar(g)
	var play := g.playback
	var enc := run.enc
	var head: Dictionary = play.snap if not play.is_empty() else snapshot(enc)
	var shown: Dictionary = play.result if not play.is_empty() else run.preview(g.chosen)
	_header(g, head, shown, play)
	_registers(g, head, shown, play)
	_formula(g, head, shown, play)
	if play.is_empty():
		_hand(g) # first, so the status line can read what the pointer is over
		_status(g, shown)
		_actions(g)
	else:
		g.ui.text(Vector2(MID, 322), "click or press any key to skip", DsPalette.MUTED, 1, 1)
		g.ui.button(Rect2(560, 338, 70, 18), "SPEED x1" if g.fast else "SPEED x4", "fast")
	for i in g.toasts.size():
		var t: Dictionary = g.toasts[i]
		var w := g.ui.width(t.text) + 8
		g.ui.rect(Rect2(636 - w, 152 + i * 14, w, 13), DsPalette.BG)
		g.ui.text(Vector2(632, 153 + i * 14), t.text, DsPalette.GOLD, 0, 2)


## What the screen keeps showing while an execution plays out.
static func snapshot(enc: DsEncounter) -> Dictionary:
	return {"kind": enc.kind, "label": enc.label, "target": enc.target, "before": enc.score, "vuln": enc.vuln,
		"modifier": enc.modifier, "blacklist": enc.blacklist.duplicate(), "bandwidth": enc.bandwidth,
		"max_bandwidth": enc.max_bandwidth, "discards": enc.discards, "registers": enc.registers,
		"draw": enc.draw.size(), "used": enc.discard_pile.size()}


static func _done(play: Dictionary) -> bool:
	return play.is_empty() or play.beat >= play.result.steps.size()


static func _header(g: DsGame, head: Dictionary, shown: Dictionary, play: Dictionary) -> void:
	var ui := g.ui
	var run := g.run as DsProtocolRun
	var area := Rect2(100, 36, 536, 58)
	ui.panel(area, DsPalette.PANEL, DsPalette.DANGER)
	var boss: bool = head.kind == &"hunter"
	ui.icon("judge" if boss else ("ice" if head.kind == &"ice" else "firewall"), area.position + Vector2(8, 7), DsPalette.DANGER, 1 if boss else 2)
	ui.text(area.position + Vector2(38, 4), "AURUM  " + head.label, DsPalette.DANGER, 2)
	var x := area.position.x + 38
	var y := area.position.y + 19
	if head.vuln >= 0:
		var bonus: int = run.rules.vuln_bonus * (2 if head.modifier == &"amplifier" else 1)
		ui.icon(DsProtocol.ICONS[head.vuln], Vector2(x, y + 2), DsUi.protocol_light(head.vuln))
		var line := "%s +%d PER CARD" % [DsProtocol.NAMES[head.vuln], bonus]
		ui.text(Vector2(x + 10, y), line, DsUi.protocol_light(head.vuln))
		x += 22 + ui.width(line)
	if head.modifier != &"":
		var mod: Dictionary = DsProtocol.MODIFIERS[head.modifier]
		ui.text(Vector2(x, y), "%s: %s" % [mod.name, mod.text], DsPalette.ORANGE)
	if boss:
		var values: Array = head.blacklist
		ui.text(Vector2(x, y), "BLACKLIST: %s" % (" / ".join(values.map(func(v): return str(v))) if not values.is_empty() else "empty (your numbers join it)"), DsPalette.DANGER)
		ui.hit(Rect2(x, y, 300, 12), "none", null, "", "Cards with a blacklisted number give half Power on the next execution. They still REPLICATE.")
	var banked: int = head.before + (play.result.total if not play.is_empty() and _done(play) else 0)
	var add: int = shown.total if play.is_empty() and not shown.is_empty() and shown.cards.size() <= head.bandwidth else 0
	ui.text(Vector2(area.end.x - 8, area.position.y + 3), "%d / %d" % [banked, head.target], DsPalette.GOLD, 2, 2)
	var left: int = maxi(0, head.target - banked - add)
	var label := "%d LEFT" % maxi(0, head.target - banked)
	if add > 0:
		label = "BREACH SUCCESS" if left == 0 else "%d LEFT AFTER THIS" % left
	ui.text(Vector2(area.end.x - 8, area.position.y + 32), label, DsPalette.POSITIVE if add > 0 and left == 0 else DsPalette.TEXT, 0, 2)
	var bar := Rect2(area.position + Vector2(8, 45), Vector2(area.size.x - 16, 8))
	ui.rect(bar, DsPalette.BG)
	var w := bar.size.x
	var from := minf(w, w * banked / head.target)
	ui.rect(Rect2(bar.position, Vector2(from, bar.size.y)), DsPalette.GOLD)
	if add > 0:
		# Predicted progress is striped, so it never reads as banked.
		var to := minf(w, from + w * add / head.target)
		var sx := from
		while sx < to:
			ui.rect(Rect2(bar.position + Vector2(sx, 0), Vector2(minf(3.0, to - sx), bar.size.y)), DsPalette.PLAYER)
			sx += 5.0
	ui.frame(bar, DsPalette.GOLD_DARK)


static func _registers(g: DsGame, head: Dictionary, shown: Dictionary, play: Dictionary) -> void:
	var ui := g.ui
	var run := g.run as DsProtocolRun
	var total: int = run.registers()
	var cards: Array = shown.get("cards", [])
	var step: Dictionary = {}
	if not play.is_empty():
		step = play.result.steps[clampi(play.beat - 1, 0, play.result.steps.size() - 1)]
	var x := MID - total * 54 / 2.0 + 3
	var counts := {}
	for v in shown.get("identities", []):
		counts[v] = counts.get(v, 0) + 1
	var pulse := not g.reduced_motion and fmod(g.time, 0.7) < 0.35
	for i in total:
		var r := Rect2(x + i * 54, 99, 48, 54)
		var locked: bool = i >= head.registers
		ui.text(Vector2(r.get_center().x, 96), "REG %02d" % (i + 1), DsPalette.MUTED, 1, 1)
		r.position.y = 107
		r.size.y = 50
		ui.rect(r, DsPalette.BG)
		ui.frame(r, DsPalette.INACTIVE if locked else DsPalette.GOLD_DARK)
		for pin in 5:
			ui.rect(Rect2(r.position.x + 6 + pin * 8, r.end.y, 3, 3), DsPalette.GOLD_DARK)
		if locked:
			ui.text(r.get_center() - Vector2(0, 5), "LOCKED", DsPalette.INACTIVE, 1, 1)
		elif i < cards.size():
			var c: CardInstance = cards[i]
			var face := Rect2(r.position + Vector2(5, 0), Vector2(38, 50))
			ui.pcard(c, face, shown.penalized.has(c.uid))
			if shown.penalized.has(c.uid):
				ui.rect(Rect2(face.position.x, face.position.y + 20, face.size.x, 9), DsPalette.DANGER)
				ui.text(Vector2(face.get_center().x, face.position.y + 20), "HALF", DsPalette.TEXT, 1, 1)
			# Matching numbers light up together.
			if counts.get(shown.identities[i], 0) > 1:
				ui.frame(face.grow(2), DsPalette.ORANGE)
				if pulse:
					ui.frame(face.grow(3), DsPalette.ORANGE)
			if shown.base_sync > 1:
				ui.rect(Rect2(face.position.x, face.end.y + 5, face.size.x, 2), DsPalette.PLAYER)
			if step.get("kind", &"") == &"card" and step.index == i:
				ui.frame(face.grow(2), DsPalette.TEXT)
				ui.text(Vector2(face.get_center().x, 160), "+%s" % DsProtocol.number(step.add), DsPalette.TEXT, 0, 1)
			if play.is_empty():
				ui.hit(face, "card", c.uid, "", "Click to remove.")
				if i > 0:
					ui.button(Rect2(r.position.x - 8, r.position.y + 18, 11, 14), "<", "reg_left", i)
		else:
			ui.text(r.get_center() - Vector2(0, 5), "--", DsPalette.INACTIVE, 0, 1)
	# Bandwidth: one lamp per card you can still run.
	ui.text(Vector2(106, 99), "BANDWIDTH %d" % head.bandwidth, DsPalette.PLAYER)
	var cost := cards.size() if play.is_empty() else 0
	var lamps: int = head.max_bandwidth
	var per := 8
	for i in lamps:
		var at := Vector2(106 + (i % per) * 10, 114 + (i / per) * 14)
		var lit: bool = i < head.bandwidth
		var colour := DsPalette.PLAYER if lit else DsPalette.RAISED
		if lit and i >= head.bandwidth - cost:
			colour = DsPalette.ORANGE if cost <= head.bandwidth else DsPalette.DANGER
		ui.rect(Rect2(at, Vector2(7, 11)), colour)
	var note := ""
	if cost > head.bandwidth:
		note = "NOT ENOUGH"
	elif cost > 0:
		note = "uses %d, leaves %d" % [cost, head.bandwidth - cost]
	elif head.bandwidth < 3:
		note = "only %d card%s left" % [head.bandwidth, "" if head.bandwidth == 1 else "s"]
	ui.text(Vector2(106, 144), note, DsPalette.DANGER if cost > head.bandwidth or head.bandwidth < 3 else DsPalette.MUTED, 1)
	ui.text(Vector2(630, 99), "DISCARDS %d" % head.discards, DsPalette.TEXT, 0, 2)
	ui.text(Vector2(630, 113), "TRACE +1 per run", DsPalette.GOLD, 1, 2)
	ui.text(Vector2(630, 125), "draw %d  used %d" % [head.draw, head.used], DsPalette.MUTED, 1, 2)
	if head.kind != &"hunter":
		ui.text(Vector2(630, 137), "integrity %d/%d" % [run.integrity, DsBalance.INTEGRITY], DsPalette.MUTED, 1, 2)
	if run.enc != null and run.enc.carried > 0:
		ui.text(Vector2(630, 149), "OVERFLOW +%d" % run.enc.carried, DsPalette.GOLD, 1, 2)


## The three components always sit in the same places.
static func formula(ui: DsUi, y: float, power: float, rep: int, sync: int, total: String, lit := true, dx := 0.0) -> void:
	var boxes := [
		[Rect2(112, y, 112, 46), "POWER", DsProtocol.number(power), DsPalette.TEXT, power > 0.0],
		[Rect2(242, y, 80, 46), "REP", "x%d" % rep, DsPalette.ORANGE, rep > 1],
		[Rect2(340, y, 80, 46), "SYNC", "x%d" % sync, DsPalette.PLAYER, sync > 1],
		[Rect2(448, y, 176, 46), "BREACH", total, DsPalette.GOLD, lit],
	]
	for i in boxes.size():
		var b: Array = boxes[i]
		var r: Rect2 = b[0]
		r.position.x += dx
		var on: bool = b[4]
		var colour: Color = b[3] if on else DsPalette.INACTIVE
		ui.rect(r, DsPalette.BG)
		ui.frame(r, colour)
		if on and i > 0:
			ui.frame(r.grow(-1), colour)
		ui.text(Vector2(r.get_center().x, r.position.y + 4), b[1], colour, 1, 1)
		ui.text(Vector2(r.get_center().x, r.position.y + 14), b[2], colour, 3, 1)
	for x in [233.0, 331.0]:
		ui.text(Vector2(x + dx, y + 16), "x", DsPalette.TEXT, 2, 1)
	ui.text(Vector2(434 + dx, y + 16), "=", DsPalette.TEXT, 2, 1)


static func _formula(g: DsGame, head: Dictionary, shown: Dictionary, play: Dictionary) -> void:
	var y := 170.0
	if shown.is_empty():
		formula(g.ui, y, 0.0, 1, 1, "0", false)
		return
	if play.is_empty():
		formula(g.ui, y, shown.power, shown.rep, shown.sync, str(shown.total))
		return
	var step: Dictionary = play.result.steps[clampi(play.beat - 1, 0, play.result.steps.size() - 1)]
	var done := _done(play)
	formula(g.ui, y, step.power, step.rep, step.sync, str(shown.total) if done else "...", done)
	if not done:
		g.ui.text(Vector2(MID, 220), step.label, DsPalette.TEXT, 0, 1)
	else:
		var word: String = {&"win": "BREACH SUCCESS", &"loss": "BREACH FAILED", &"continue": "%d SECURITY LEFT" % maxi(0, head.target - play.result.score_after)}[play.result.outcome]
		g.ui.text(Vector2(MID, 224), word, DsPalette.POSITIVE if play.result.outcome == &"win" else DsPalette.GOLD, 3, 1)


## The words under the formula: what is active, or what the card under the pointer would change.
static func _status(g: DsGame, shown: Dictionary) -> void:
	var ui := g.ui
	var run := g.run as DsProtocolRun
	var hover := g.hovered_card()
	if hover >= 0 and not g.chosen.has(hover) and g.chosen.size() < run.enc.registers:
		var with := run.preview(g.chosen + [hover])
		var now: int = shown.get("total", 0)
		var delta: int = with.total - now
		var text := "WITH THIS CARD: %d x %d x %d = %d  (%s%d)" % [int(with.power), with.rep, with.sync, with.total, "+" if delta >= 0 else "", delta]
		ui.text(Vector2(MID, 219), text, DsPalette.TEXT if delta >= 0 else DsPalette.DANGER, 0, 1)
		var notes: Array[String] = []
		if not shown.is_empty() and shown.base_sync > 1 and with.base_sync == 1:
			notes.append("SYNC LOST")
		if with.base_rep > (shown.get("base_rep", 1)):
			notes.append("REPLICATION UP")
		if with.cards.size() > run.enc.bandwidth:
			notes.append("INSUFFICIENT BANDWIDTH")
		ui.text(Vector2(MID, 233), "  ".join(notes), DsPalette.ORANGE, 0, 1)
		return
	if shown.is_empty():
		ui.text(Vector2(MID, 219), "Add every number. Repeats raise REP. One protocol raises SYNC.", DsPalette.MUTED, 0, 1)
		return
	var words: Array[String] = []
	if shown.rep > 1:
		words.append("REPLICATION x%d" % shown.rep)
	if shown.sync > 1:
		words.append("SYNC x%d" % shown.sync)
	if not shown.penalized.is_empty():
		words.append("BLACKLISTED" if run.enc.kind == &"hunter" else "FILTERED")
	ui.text(Vector2(MID, 219), "   ".join(words), DsPalette.TEXT, 0, 1)
	var extra: Array[String] = []
	for s in shown.steps:
		if s.source not in [&"card", &"rep", &"sync", &"total"] and s.label != "":
			extra.append(s.label)
	if shown.daemons.has(&"underflow"):
		extra.push_front("UNDERFLOW +%d POWER" % DsBalance.UNDERFLOW_BONUS)
	for m in shown.modifiers:
		if not String(m).begins_with("BLACKLIST") and not String(m).begins_with("FILTER"):
			extra.append(m)
	var line := "  |  ".join(extra)
	if run.play_block(g.chosen) == "Not enough bandwidth.":
		line = "INSUFFICIENT BANDWIDTH"
	ui.text(Vector2(MID, 233), line, DsPalette.RARE, 1 if ui.width(line) > 520 else 0, 1)


static func _hand(g: DsGame) -> void:
	var run := g.run as DsProtocolRun
	var ui := g.ui
	var hand := g.hand_sorted()
	var selected := {}
	for c in run.picked(g.chosen):
		selected[c.rank] = true
	var x := MID - hand.size() * (CARD.x + 4) / 2.0 + 2
	for i in hand.size():
		var c: CardInstance = hand[i]
		var picked := g.chosen.has(c.uid)
		var r := Rect2(x + i * (CARD.x + 4), HAND_Y, CARD.x, CARD.y)
		var zone := Rect2(r.position.x, HAND_Y - 8, CARD.x, CARD.y + 10)
		if picked:
			r.position.y -= 8
		elif ui.over(zone):
			r.position.y -= 4
		var halved: bool = run.enc.blacklist.has(c.rank) or (run.enc.modifier == &"filter" and c.rank % 2 == 1)
		ui.pcard(c, r, halved)
		if halved:
			ui.rect(Rect2(r.position.x + 1, r.position.y + 29, r.size.x - 2, 9), DsPalette.DANGER)
			ui.text(Vector2(r.get_center().x, r.position.y + 29), "HALF", DsPalette.TEXT, 1, 1)
		if picked:
			ui.frame(r.grow(2), DsPalette.TEXT)
			ui.frame(r.grow(1), DsPalette.TEXT)
		elif selected.has(c.rank):
			# This number would replicate.
			ui.frame(r.grow(1), DsPalette.ORANGE)
		ui.text(Vector2(r.get_center().x, HAND_Y + CARD.y + 1), str(i + 1), DsPalette.INACTIVE, 1, 1)
		if i == g.cursor and g.keys_used:
			ui.rect(Rect2(r.position.x + 8, HAND_Y + CARD.y + 10, CARD.x - 16, 2), DsPalette.TEXT)
		ui.hit(zone, "card", c.uid)


static func _actions(g: DsGame) -> void:
	var run := g.run as DsProtocolRun
	var ui := g.ui
	var enc := run.enc
	ui.button(Rect2(102, 330, 146, 26), "EXECUTE  [ENTER]", "execute", null, run.play_block(g.chosen), DsPalette.PLAYER)
	var why := ""
	if enc.discards <= 0:
		why = "No discards left."
	elif g.chosen.is_empty():
		why = "Select cards to discard."
	ui.button(Rect2(262, 330, 112, 26), "DISCARD %d  [X]" % enc.discards, "discard", null, why, DsPalette.DANGER)
	ui.button(Rect2(378, 330, 62, 26), "CLEAR", "clear", null, "" if not g.chosen.is_empty() else "Nothing selected.")
	ui.button(Rect2(450, 330, 60, 26), "VALUE [R]", "sort", false, "", DsPalette.GOLD, "", not g.sort_by_suit)
	ui.button(Rect2(512, 330, 62, 26), "PROTO [T]", "sort", true, "", DsPalette.GOLD, "", g.sort_by_suit)
	ui.button(Rect2(578, 330, 56, 26), "DECK", "deck", null, "", DsPalette.GOLD, "Inspect the deck [TAB].")
