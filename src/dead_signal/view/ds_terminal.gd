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
	var jolt := _shake(g, play)
	if jolt != Vector2.ZERO:
		g.draw_set_transform(jolt)
	_header(g, head, shown, play)
	_registers(g, head, shown, play)
	_formula(g, head, shown, play)
	if play.is_empty():
		_hand(g) # first, so the status line can read what the pointer is over
		_status(g, shown)
		_actions(g)
	else:
		_activations(g, play)
		_popup(g, play)
		g.ui.text(Vector2(MID, 322), "click or press any key to skip", DsPalette.MUTED, 1, 1)
		g.ui.button(Rect2(560, 338, 70, 18), "SPEED x1" if g.fast else "SPEED x4", "fast")
	for i in g.toasts.size():
		var t: Dictionary = g.toasts[i]
		var w := g.ui.width(t.text) + 8
		g.ui.rect(Rect2(636 - w, 152 + i * 14, w, 13), DsPalette.BG)
		g.ui.text(Vector2(632, 153 + i * 14), t.text, DsPalette.GOLD, 0, 2)
	if jolt != Vector2.ZERO:
		g.draw_set_transform(Vector2.ZERO)


## What the screen keeps showing while an execution plays out.
static func snapshot(enc: DsEncounter) -> Dictionary:
	return {"kind": enc.kind, "label": enc.label, "target": enc.target, "before": enc.score, "vuln": enc.vuln,
		"modifier": enc.modifier, "blacklist": enc.blacklist.duplicate(), "bandwidth": enc.bandwidth,
		"max_bandwidth": enc.max_bandwidth, "discards": enc.discards, "registers": enc.registers,
		"draw": enc.draw.size(), "used": enc.discard_pile.size()}


## The combinations among the selected cards, named, with the register indices that form them.
static func combos(shown: Dictionary) -> Array:
	var out: Array = []
	if shown.is_empty():
		return out
	var groups := {}
	for i in shown.identities.size():
		var v: int = shown.identities[i]
		if not groups.has(v):
			groups[v] = []
		groups[v].append(i)
	for v in groups:
		var at: Array = groups[v]
		if at.size() > 1:
			var word: String = {2: "PAIR", 3: "TRIPLE", 4: "QUAD", 5: "QUINT"}.get(at.size(), "SET")
			out.append({"kind": &"rep", "indices": at, "label": "%s OF %dS" % [word, v]})
	if shown.base_sync > 1:
		out.append({"kind": &"sync", "indices": range(shown.protocols.size()),
			"label": "%d %s IN SYNC" % [shown.protocols.size(), DsProtocol.NAMES[shown.protocols[0]]]})
	return out


## What adding `card` to the selection would build: &"rep", &"sync", &"both" or &"".
static func hint(card: CardInstance, picked: Array) -> StringName:
	if picked.is_empty():
		return &""
	var same_number := false
	var same_protocol := true
	for c: CardInstance in picked:
		if c.rank == card.rank:
			same_number = true
		if c.suit != card.suit:
			same_protocol = false
	if same_number and same_protocol:
		return &"both"
	if same_number:
		return &"rep"
	return &"sync" if same_protocol else &""


## How long a scoring step stays on screen before the next one.
static func step_time(step: Dictionary) -> float:
	if step.kind == &"card":
		return 0.26
	return 0.45 if step.source != &"total" else 0.3


static func kind_colour(step: Dictionary) -> Color:
	if step.source not in [&"card", &"rep", &"sync", &"total"] and step.kind != &"card":
		return DsPalette.RARE
	return {&"rep": DsPalette.ORANGE, &"sync": DsPalette.PLAYER, &"total": DsPalette.GOLD}.get(step.kind, DsPalette.TEXT)


## The step now on screen and its age in seconds, or empty before the first and after the last.
static func _current(play: Dictionary) -> Dictionary:
	if play.is_empty() or play.beat < 1 or play.beat > play.result.steps.size():
		return {}
	return play.result.steps[play.beat - 1]


static func _shake(g: DsGame, play: Dictionary) -> Vector2:
	if play.is_empty() or g.reduced_motion or not _done(play) or play.hold > 0.25:
		return Vector2.ZERO
	var strength := 3.0 if play.result.outcome == &"win" else 1.5
	return Vector2(sin(g.time * 90.0), cos(g.time * 70.0)) * strength * (1.0 - play.hold / 0.25)


## A running list of everything that has fired, under the formula where the hand was.
static func _activations(g: DsGame, play: Dictionary) -> void:
	var ui := g.ui
	var chips: Array = []
	var steps: Array = play.result.steps
	var added := 0.0
	for i in mini(play.beat, steps.size()):
		var step: Dictionary = steps[i]
		if step.kind == &"card":
			added += step.add
		elif step.source != &"total":
			chips.append([step.label, kind_colour(step)])
		# UNDERFLOW fires inside a card's own step.
		if step.kind == &"card" and step.source == &"underflow" and not chips.any(func(c): return c[0] == "UNDERFLOW"):
			chips.append(["UNDERFLOW", DsPalette.RARE])
	if play.beat > 0:
		chips.push_front(["CARDS +%s POWER" % DsProtocol.number(added), DsPalette.TEXT])
	ui.text(Vector2(MID, 252), "ACTIVATED", DsPalette.MUTED, 1, 1)
	var rows: Array = [[]]
	var widths: Array = [0.0]
	for c in chips:
		var w := ui.width(c[0]) + 12
		if widths[-1] + w > 520.0:
			rows.append([])
			widths.append(0.0)
		rows[-1].append([c[0], c[1], w])
		widths[-1] += w + 4
	for line in rows.size():
		var x: float = MID - widths[line] / 2.0
		for c in rows[line]:
			var r := Rect2(x, 264 + line * 18, c[2], 15)
			ui.rect(r, DsPalette.BG)
			ui.frame(r, c[1])
			ui.text(Vector2(r.get_center().x, r.position.y + 2), c[0], c[1], 0, 1)
			x += c[2] + 4


## The change the current step made, rising from the box it changed.
static func _popup(g: DsGame, play: Dictionary) -> void:
	var step := _current(play)
	if step.is_empty() or step.source == &"total" or g.reduced_motion:
		return
	var before := {"power": 0.0, "rep": 1, "sync": 1}
	if play.beat > 1:
		before = play.result.steps[play.beat - 2]
	var rise := minf(1.0, play.clock / 0.2) * 7.0
	for part in [["power", 168.0, DsPalette.TEXT], ["rep", 282.0, DsPalette.ORANGE], ["sync", 380.0, DsPalette.PLAYER]]:
		# Card steps report REP and SYNC as 1: only Power changes there.
		if step.kind == &"card" and part[0] != "power":
			continue
		var delta: float = float(step[part[0]]) - float(before[part[0]])
		if delta > 0.0:
			var text := "+%s" % DsProtocol.number(delta)
			var w := g.ui.width(text, 2) + 8
			var r := Rect2(part[1] - w / 2.0, 170 - rise - 6, w, 15)
			g.ui.rect(r, part[2])
			g.ui.text(Vector2(part[1], r.position.y + 1), text, DsPalette.INK, 2, 1)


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
	var step := _current(play)
	var x := MID - total * 54 / 2.0 + 3
	var grouped := {}
	var synced: bool = shown.get("base_sync", 1) > 1
	for combo in combos(shown):
		if combo.kind == &"rep":
			for at in combo.indices:
				grouped[at] = combo.label.replace(" OF ", " ").trim_suffix("S")
	var pulse := not g.reduced_motion and fmod(g.time, 0.7) < 0.35
	for i in total:
		var r := Rect2(x + i * 54, 99, 48, 54)
		var locked: bool = i >= head.registers
		var firing: bool = not step.is_empty() and (step.kind == &"card" and step.index == i
			or step.source == &"cascade" and i == 0
			or step.kind == &"rep" and step.source in [&"rep", &"fork"] and grouped.has(i)
			or step.kind == &"sync")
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
			# A card that is scoring jumps out of its register.
			if firing and not g.reduced_motion:
				face.position.y -= 5
			ui.pcard(c, face, shown.penalized.has(c.uid))
			if shown.penalized.has(c.uid):
				ui.rect(Rect2(face.position.x, face.position.y + 20, face.size.x, 9), DsPalette.DANGER)
				ui.text(Vector2(face.get_center().x, face.position.y + 20), "HALF", DsPalette.TEXT, 1, 1)
			# Matching numbers light up together.
			if grouped.has(i):
				ui.frame(face.grow(1), DsPalette.ORANGE)
				ui.frame(face.grow(2), DsPalette.ORANGE)
				if pulse:
					ui.frame(face.grow(3), DsPalette.ORANGE)
			if firing:
				ui.frame(face.grow(2), kind_colour(step))
				ui.frame(face.grow(3), kind_colour(step))
			# What this card adds to POWER, once it has been counted.
			if play.is_empty() or play.beat > i:
				var part: float = shown.contributions[i].total
				var tag := Rect2(r.position.x + 8, 159, 32, 10)
				ui.rect(tag, DsPalette.RAISED)
				ui.text(Vector2(tag.get_center().x, 159), "+%s" % DsProtocol.number(part), DsPalette.TEXT, 1, 1)
			if play.is_empty():
				ui.hit(face, "card", c.uid, "", "Click to remove.")
				if i > 0:
					ui.button(Rect2(r.position.x - 8, r.position.y + 18, 11, 14), "<", "reg_left", i)
					ui.hit(Rect2(r.position.x - 12, r.position.y + 12, 18, 26), "reg_left", i) # finger-sized
		else:
			ui.text(r.get_center() - Vector2(0, 5), "--", DsPalette.INACTIVE, 0, 1)
	# One rail around every synced card.
	if synced and cards.size() > 1:
		var rail := Rect2(x - 2, 104, cards.size() * 54 - 2, 55)
		ui.frame(rail, DsPalette.PLAYER)
		if pulse or step.get("kind", &"") == &"sync":
			ui.frame(rail.grow(1), DsPalette.PLAYER)
	# Labels go on last, so a card that jumps never covers its group's name.
	for i in total:
		var label: String = grouped.get(i, "REG %02d" % (i + 1))
		var w := ui.width(label, 1) + 4
		var at := x + i * 54 + 24
		ui.rect(Rect2(at - w / 2.0, 96, w, 8), DsPalette.BG)
		ui.text(Vector2(at, 95), label, DsPalette.ORANGE if grouped.has(i) else DsPalette.MUTED, 1, 1)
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
static func formula(ui: DsUi, y: float, power: float, rep: int, sync: int, total: String, lit := true, dx := 0.0, pop := -1) -> void:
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
		if i == pop:
			r = r.grow(3)
		var on: bool = b[4]
		var colour: Color = b[3] if on else DsPalette.INACTIVE
		ui.rect(r, DsPalette.BG)
		ui.frame(r, colour)
		if on and i > 0:
			ui.frame(r.grow(-1), colour)
		var top := y + 4.0
		ui.text(Vector2(r.get_center().x, top), b[1], colour, 1, 1)
		ui.text(Vector2(r.get_center().x, top + 10), b[2], colour, 3, 1)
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
	var done := _done(play)
	var step := _current(play)
	var at: Dictionary = step if not step.is_empty() else {"power": 0.0, "rep": 1, "sync": 1}
	var pop := -1
	if done:
		pop = 3 if play.hold < 0.3 else -1
		at = play.result.steps[-1]
	elif not step.is_empty() and play.clock < 0.18:
		pop = {&"card": 0, &"power": 0, &"rep": 1, &"sync": 2}.get(step.kind, -1)
	if g.reduced_motion:
		pop = -1
	formula(g.ui, y, at.power, at.rep, at.sync, str(shown.total) if done else "...", done, 0.0, pop)
	if done:
		var word: String = {&"win": "BREACH SUCCESS", &"loss": "BREACH FAILED", &"continue": "%d SECURITY LEFT" % maxi(0, head.target - play.result.score_after)}[play.result.outcome]
		g.ui.text(Vector2(MID, 222), word, DsPalette.POSITIVE if play.result.outcome == &"win" else DsPalette.GOLD, 3, 1)
	elif not step.is_empty():
		# The activation, called out in large type.
		var text: String = step.label
		if step.kind == &"card":
			var c: CardInstance = shown.cards[step.index]
			text = "%s %d   +%s" % [DsProtocol.NAMES[c.suit], c.rank, DsProtocol.number(step.add)]
			if step.label != "":
				g.ui.text(Vector2(MID, 240), step.label, DsPalette.MUTED, 0, 1)
		elif step.kind == &"rep" and step.source == &"rep":
			var names: Array = combos(shown).filter(func(c): return c.kind == &"rep").map(func(c): return c.label)
			g.ui.text(Vector2(MID, 240), "  +  ".join(names), DsPalette.MUTED, 0, 1)
		elif step.kind == &"sync" and step.source == &"sync":
			g.ui.text(Vector2(MID, 240), "%d %s IN SYNC" % [shown.cards.size(), DsProtocol.NAMES[shown.protocols[0]]], DsPalette.MUTED, 0, 1)
		g.ui.text(Vector2(MID, 218), text, kind_colour(step), 2, 1)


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
	var chips: Array = []
	for combo in combos(shown):
		var is_rep: bool = combo.kind == &"rep"
		chips.append(["%s" % combo.label, DsPalette.ORANGE if is_rep else DsPalette.PLAYER])
	if shown.rep > 1:
		chips.append(["REP x%d" % shown.rep, DsPalette.ORANGE])
	if shown.sync > 1:
		chips.append(["SYNC x%d" % shown.sync, DsPalette.PLAYER])
	if chips.is_empty():
		chips.append(["NO COMBO: ADD ONLY", DsPalette.MUTED])
	if not shown.penalized.is_empty():
		chips.append(["BLACKLISTED" if run.enc.kind == &"hunter" else "FILTERED", DsPalette.DANGER])
	var wide := -4.0
	for c in chips:
		wide += ui.width(c[0]) + 14
	var cx := MID - wide / 2.0
	for c in chips:
		var r := Rect2(cx, 218, ui.width(c[0]) + 10, 14)
		ui.rect(r, DsPalette.BG)
		ui.frame(r, c[1])
		ui.text(Vector2(r.get_center().x, 219), c[0], c[1], 0, 1)
		cx += r.size.x + 4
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
	var selected := run.picked(g.chosen)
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
		elif g.chosen.size() < run.enc.registers:
			# What this card would build with the ones already picked.
			var would := hint(c, selected)
			if would != &"":
				var colour: Color = DsPalette.PLAYER if would == &"sync" else DsPalette.ORANGE
				ui.frame(r.grow(1), colour)
				var badge := Rect2(r.position.x + 5, r.position.y - 9, r.size.x - 10, 9)
				ui.rect(badge, colour)
				ui.text(Vector2(badge.get_center().x, badge.position.y), {&"rep": "+REP", &"sync": "+SYNC", &"both": "+BOTH"}[would], DsPalette.INK, 1, 1)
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
