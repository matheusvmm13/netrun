class_name DsScoring
extends RefCounted
## One scoring rule shared by the preview and the committed hand. Pure: never mutates its inputs.
## Order: combination, cards left to right (suit double, boost, BLOODSPORT, then CASCADE),
## additive amp (BACKLASH), then multipliers (TWIN, ZERO DAY, THE JUDGE).
##
## ctx keys: daemons (Array), vuln (suit or -1), missing (integrity), backlash (float),
## zero_day (bool), used_combos (Array, only filled for THE JUDGE).


static func classify(cards: Array, daemons: Array) -> ComboResult:
	var result := HandEvaluator.evaluate(cards, false)
	if daemons.has(&"snake") and result.combo < Combos.STRAIGHT:
		var run := _four_run(cards)
		if not run.is_empty():
			result.combo = Combos.STRAIGHT
			result.scoring = run
	return result


## Indices of four cards with consecutive ranks (ace low or high), or empty.
static func _four_run(cards: Array) -> Array[int]:
	for low in range(11, 0, -1):
		var picked: Array[int] = []
		for step in 4:
			var want: int = low + step
			if want == 1:
				want = 14
			for i in cards.size():
				if (cards[i] as CardInstance).rank == want and not picked.has(i):
					picked.append(i)
					break
		if picked.size() == 4:
			picked.sort()
			return picked
	var none: Array[int] = []
	return none


static func score(cards: Array, ctx: Dictionary) -> Dictionary:
	var daemons: Array = ctx.get("daemons", [])
	var result := classify(cards, daemons)
	var combo := result.combo
	var power := Combos.base_points(combo)
	var amp := float(Combos.base_mult(combo))
	var steps: Array = [{"label": Combos.combo_name(combo), "power": power, "amp": amp, "source": &"base"}]
	var vuln: int = ctx.get("vuln", -1)
	for n in result.scoring.size():
		var index: int = result.scoring[n]
		var card: CardInstance = cards[index]
		var value := card.points()
		var notes: Array[String] = []
		if card.suit == vuln:
			value *= DsBalance.WEAK_FACTOR
			notes.append("WEAK x%d" % DsBalance.WEAK_FACTOR)
		if DsCard.boosted(card):
			value += DsBalance.UPGRADE_POWER
			notes.append("BOOST")
		if daemons.has(&"bloodsport") and card.suit == CardInstance.HEARTS and int(ctx.get("missing", 0)) > 0:
			value += DsBalance.BLOODSPORT_PER_MISSING * int(ctx.missing)
			notes.append("BLOODSPORT")
		var times := 1
		if n == 0 and daemons.has(&"cascade"):
			times = 2
			notes.append("CASCADE")
		for t in times:
			power += value
			steps.append({"label": " ".join(notes), "add": value, "card": index, "power": power, "amp": amp, "source": &"card"})
	var backlash: float = ctx.get("backlash", 0.0)
	if daemons.has(&"backlash") and backlash > 0.0:
		amp += backlash
		steps.append({"label": "BACKLASH +%s" % str(backlash), "power": power, "amp": amp, "source": &"backlash"})
	var factors: Array = []
	if daemons.has(&"twin") and combo == Combos.PAIR:
		factors.append([&"twin", "TWIN.EXE", DsBalance.TWIN_FACTOR])
	if daemons.has(&"zeroday") and ctx.get("zero_day", false):
		factors.append([&"zeroday", "ZERO DAY", DsBalance.ZERO_DAY_FACTOR])
	if ctx.get("used_combos", []).has(combo):
		factors.append([&"judge", "REPEATED HAND", DsBalance.JUDGE_REPEAT_FACTOR])
	var total := float(power) * amp
	for f in factors:
		total *= f[2]
		steps.append({"label": "%s x%s" % [f[1], str(f[2])], "power": power, "amp": amp, "source": f[0], "factor": f[2]})
	return {
		"combo": combo, "name": Combos.combo_name(combo), "scoring": result.scoring,
		"power": power, "amp": amp, "factors": factors, "total": int(floor(total)), "steps": steps,
	}
