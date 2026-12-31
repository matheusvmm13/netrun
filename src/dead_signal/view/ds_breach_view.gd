class_name DsBreachView
extends RefCounted
## The encounter: program header, live score, scoring cards and the hand.

const SUITS: Array[String] = ["SPADES", "HEARTS", "DIAMONDS", "CLUBS"]
const CARD := Vector2(46, 64)


static func draw(g: DsGame) -> void:
	var run := g.run
	var ui := g.ui
	DsHud.top(g)
	DsHud.sidebar(g)
	var play := g.playback
	var enc := run.enc
	var head: Dictionary = play.snap if not play.is_empty() else {
		"label": enc.label, "target": enc.target, "before": enc.score, "vuln": enc.vuln,
		"hands": enc.hands, "discards": enc.discards,
	}
	var preview: Dictionary = play.result if not play.is_empty() else run.preview(g.chosen)
	var area := Rect2(100, 38, 536, 62)
	ui.panel(area, DsPalette.PANEL, DsPalette.DANGER)
	var boss: bool = head.label == "THE JUDGE"
	ui.icon("judge" if boss else ("ice" if head.label == "BLACK ICE" else "firewall"), area.position + Vector2(8, 8), DsPalette.DANGER, 1 if boss else 2)
	ui.text(area.position + Vector2(38, 5), head.label, DsPalette.DANGER, 2)
	if head.vuln >= 0:
		ui.icon(["spade", "heart", "diamond", "club"][head.vuln], area.position + Vector2(39, 23), DsUi.suit_light(head.vuln))
		ui.text(area.position + Vector2(49, 21), "WEAK: %s score double rank" % SUITS[head.vuln], DsUi.suit_light(head.vuln))
	else:
		ui.text(area.position + Vector2(38, 21), "A repeated hand type scores HALF", DsPalette.GOLD)
	ui.text(Vector2(area.end.x - 8, area.position.y + 4), "TARGET %d" % head.target, DsPalette.GOLD, 2, 2)
	ui.text(Vector2(area.end.x - 8, area.position.y + 20), "hands %d   discards %d" % [head.hands + (0 if play.is_empty() else 0), head.discards], DsPalette.TEXT, 0, 2)
	# Score bar: banked, then what this hand adds.
	var bar := Rect2(area.position + Vector2(8, 38), Vector2(area.size.x - 16, 9))
	ui.rect(bar, DsPalette.BG)
	var done_playing: bool = not play.is_empty() and play.beat >= play.result.steps.size()
	var banked: int = head.before + (play.result.total if done_playing else 0)
	var add: int = 0 if preview.is_empty() or not play.is_empty() else preview.total
	var w := bar.size.x
	ui.rect(Rect2(bar.position, Vector2(minf(w, w * banked / head.target), bar.size.y)), DsPalette.GOLD)
	if add > 0:
		var from := minf(w, w * banked / head.target)
		ui.rect(Rect2(bar.position + Vector2(from, 0), Vector2(minf(w - from, w * add / head.target), bar.size.y)), DsPalette.alpha(DsPalette.PLAYER, 0.65))
	ui.frame(bar, DsPalette.GOLD_DARK)
	var status := "SCORE %d" % banked
	if add > 0:
		var left: int = head.target - banked - add
		status += "  +%d  ->  %s" % [add, "BREACHES" if left <= 0 else "%d still needed" % left]
	else:
		status += "  /  %d still needed" % maxi(0, head.target - banked)
	ui.text(area.position + Vector2(8, 49), status, DsPalette.TEXT)

	_readout(g, preview, play)
	if play.is_empty():
		_hand(g)
	else:
		ui.text(Vector2(368, 322), "click or press any key to skip", DsPalette.MUTED, 0, 1)
		ui.button(Rect2(560, 318, 70, 18), "SPEED x4" if not g.fast else "SPEED x1", "fast")
	for i in g.toasts.size():
		var t: Dictionary = g.toasts[i]
		ui.rect(Rect2(636 - ui.width(t.text) - 8, 104 + i * 14, ui.width(t.text) + 8, 13), DsPalette.BG)
		ui.text(Vector2(632, 105 + i * 14), t.text, DsPalette.GOLD, 0, 2)


static func _readout(g: DsGame, preview: Dictionary, play: Dictionary) -> void:
	var ui := g.ui
	var mid := 368.0
	if preview.is_empty():
		ui.text(Vector2(mid, 140), "SELECT UP TO FIVE CARDS", DsPalette.MUTED, 2, 1)
		ui.text(Vector2(mid, 160), "Only the cards that form the hand score.", DsPalette.INACTIVE, 0, 1)
		ui.text(Vector2(mid, 173), "Every hand you execute adds 1 Trace.", DsPalette.INACTIVE, 0, 1)
		return
	var shown: Dictionary = preview.steps[preview.steps.size() - 1]
	var label := ""
	if not play.is_empty():
		var beat: int = clampi(play.beat - 1, 0, preview.steps.size() - 1)
		shown = preview.steps[beat]
		label = shown.label
	ui.text(Vector2(mid, 104), preview.name.to_upper(), DsPalette.TEXT, 3, 1)
	var cards: Array = preview.cards
	var start := mid - cards.size() * 34 / 2.0
	for i in cards.size():
		var scoring: bool = preview.scoring.has(i)
		var lift := 4.0 if scoring else 0.0
		if not play.is_empty() and shown.get("card", -1) == i:
			lift = 9.0
		var r := Rect2(start + i * 34, 142 - lift, 30, 40)
		ui.card(cards[i], r, not scoring)
		if scoring:
			ui.rect(Rect2(r.position.x, r.end.y + 2, r.size.x, 2), DsPalette.PLAYER)
	var y := 192.0
	ui.text(Vector2(mid - 66, y), str(shown.power), DsPalette.PLAYER, 3, 2)
	ui.text(Vector2(mid - 66, y + 24), "POWER", DsPalette.MUTED, 1, 2)
	ui.text(Vector2(mid - 52, y + 6), "x", DsPalette.TEXT, 2, 1)
	ui.text(Vector2(mid - 40, y), _num(shown.amp), DsPalette.DANGER, 3)
	ui.text(Vector2(mid - 40, y + 24), "AMPLIFICATION", DsPalette.MUTED, 1)
	var total: int = preview.total
	var finished: bool = play.is_empty() or play.beat >= preview.steps.size()
	ui.text(Vector2(mid + 52, y + 6), "=", DsPalette.TEXT, 2, 1)
	ui.text(Vector2(mid + 66, y), str(total) if finished else "...", DsPalette.GOLD, 3)
	ui.text(Vector2(mid + 66, y + 24), "BREACH SCORE", DsPalette.MUTED, 1)
	# Modifiers, in the order they resolve.
	var notes: Array[String] = []
	for s in preview.steps:
		if s.source != &"base" and s.label != "" and not notes.has(s.label):
			notes.append(s.label)
	var text := "  >  ".join(notes) if play.is_empty() else label
	if text != "":
		ui.text(Vector2(mid, 232), text, DsPalette.RARE, 0, 1)
	if not play.is_empty() and finished:
		var word: String = {&"win": "ACCESS GRANTED", &"loss": "BREACH FAILED", &"continue": "%d TO GO" % maxi(0, play.result.target - play.result.score_after)}[play.result.outcome]
		ui.text(Vector2(mid, 256), word, DsPalette.POSITIVE if play.result.outcome == &"win" else DsPalette.GOLD, 3, 1)


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.2f" % v


static func _hand(g: DsGame) -> void:
	var run := g.run
	var ui := g.ui
	var hand := g.hand_sorted()
	var preview := run.preview(g.chosen)
	var scoring := {}
	if not preview.is_empty():
		for i in preview.scoring:
			scoring[preview.cards[i].uid] = true
	var x := 368.0 - hand.size() * (CARD.x + 4) / 2.0
	for i in hand.size():
		var c: CardInstance = hand[i]
		var picked := g.chosen.has(c.uid)
		var r := Rect2(x + i * (CARD.x + 4), 254, CARD.x, CARD.y)
		var zone := Rect2(r.position.x, 240, CARD.x, CARD.y + 14)
		if picked:
			r.position.y -= 12
		elif ui.over(zone):
			r.position.y -= 5
		ui.card(c, r)
		if picked:
			ui.frame(r.grow(2), DsPalette.PLAYER if scoring.has(c.uid) else DsPalette.INACTIVE)
			ui.frame(r.grow(1), DsPalette.PLAYER if scoring.has(c.uid) else DsPalette.INACTIVE)
		if run.enc.vuln == c.suit:
			ui.text(Vector2(r.get_center().x, r.end.y - 12), "x2", DsUi.suit_ink(c.suit), 1, 1)
		if i == g.cursor:
			ui.rect(Rect2(r.position.x + 8, 321, CARD.x - 16, 2), DsPalette.TEXT)
		ui.hit(zone, "card", c.uid)
	var enc := run.enc
	ui.button(Rect2(218, 328, 148, 26), "EXECUTE  +1 TRACE", "execute", null, run.play_block(g.chosen), DsPalette.PLAYER)
	var why := ""
	if enc.discards <= 0:
		why = "No discards left."
	elif g.chosen.is_empty():
		why = "Select cards to discard."
	ui.button(Rect2(372, 328, 110, 26), "DISCARD (%d) [X]" % enc.discards, "discard", null, why, DsPalette.DANGER)
	ui.text(Vector2(504, 328), "sort", DsPalette.MUTED, 1)
	ui.button(Rect2(504, 338, 50, 16), "RANK [R]", "sort", false, "", DsPalette.GOLD, "", not g.sort_by_suit)
	ui.button(Rect2(558, 338, 50, 16), "SUIT [T]", "sort", true, "", DsPalette.GOLD, "", g.sort_by_suit)
	ui.text(Vector2(104, 340), "%d in draw pile" % enc.draw.size(), DsPalette.MUTED, 1)
	if enc.carried > 0:
		ui.text(Vector2(104, 328), "OVERFLOW +%d" % enc.carried, DsPalette.GOLD, 1)
	if enc.kind == &"hunter" and not enc.used_combos.is_empty():
		var names: Array[String] = []
		for combo in enc.used_combos:
			if not names.has(Combos.combo_name(combo)):
				names.append(Combos.combo_name(combo))
		ui.text(Vector2(368, 232), "Already played (half): " + ", ".join(names), DsPalette.DANGER, 0, 1)
