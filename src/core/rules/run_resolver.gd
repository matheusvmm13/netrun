class_name RunResolver
extends RefCounted
## Turn steps 3 to 6: detect the combination, fire the target's ICE, run the scoring pipeline
## in the order of operations of GDD 5.3. Pure: it never mutates job or level state.

static func normalize_play(cards: Array) -> Array:
	var hand_cards: Array = []
	var salvage_cards: Array = []
	for c: CardInstance in cards:
		if c.salvage:
			salvage_cards.append(c)
		else:
			hand_cards.append(c)
	return hand_cards + salvage_cards

static func effect_def(c: CardInstance) -> Dictionary:
	return CardCatalogue.EFFECTS[c.effect_id]

## Steps 3, 4, 5, 7, 8 for a given state of the cards; returns [points, mult, hand_score].
static func _fold(job: JobState, level: LevelState, combo: int, cards: Array, scoring: Array[int],
		pts: Array[int], active: Array[bool], locked: Array[bool], degrade: int, throttle: int, report: RunComputation = null) -> Array:
	var base_pts: int = ScriptUpgrades.base_points(job, combo)
	for i in degrade:
		base_pts = base_pts / 2
	var base_mult: int = ScriptUpgrades.base_mult(job, combo)
	if level.rule == &"aegis_adaptive" and level.used_combos.has(combo):
		base_mult = maxi(1, base_mult - 1)
	var points: int = base_pts
	var mult: float = float(base_mult)
	var s: int = scoring.size()
	var capture := report != null and report.capture_steps
	if capture:
		report.checkpoint("Script base" if ScriptUpgrades.upgrades(job, combo) == 0 else ScriptUpgrades.title(job, combo), points, mult)
	for k in s:
		points += pts[k]
		if capture:
			var card: CardInstance = cards[scoring[k]]
			var rank := CardInstance.RANK_LETTERS[card.rank].replace("T", "10")
			report.checkpoint("%s %s" % [Protocols.NAMES[card.suit], rank], points, mult, card.uid)
	for k in s:
		if active[k]:
			var fx: Dictionary = effect_def(cards[scoring[k]])
			match fx["hook"]:
				&"add_points":
					points += int(fx["n"])
				&"add_mult":
					mult += float(fx["n"])
			if capture and fx.hook in [&"add_mult", &"add_points"]:
				var special: CardInstance = cards[scoring[k]]
				var name := str(CardCatalogue.entry(special.entry_id).name) if CardCatalogue.has_entry(special.entry_id) else "Card effect"
				report.checkpoint(name, points, mult, special.uid)
	if ProtocolPower.active(job):
		var counts := ProtocolPower.counts(job, cards, scoring, locked)
		for suit in 4:
			var add := ProtocolPower.points(job, suit, counts[suit])
			var gain := ProtocolPower.mult(suit, counts[suit])
			if job.pilot and suit == CardInstance.DIAMONDS and counts[suit] == 1:
				gain = 1
			points += add
			mult += gain
			if report != null and suit == CardInstance.SPADES:
				report.force_points = add
			elif report != null and suit == CardInstance.DIAMONDS:
				report.logic_bonus = gain
			if capture and (add > 0 or gain > 0):
				var lit: Array[int] = []
				for k in s:
					var counted: CardInstance = cards[scoring[k]]
					if counted.suit == suit and (locked.is_empty() or not locked[k]):
						lit.append(counted.uid)
				report.checkpoint("%s x%d" % [Protocols.NAMES[suit], counts[suit]], points, mult, -1, &"", suit, lit)
	elif job.protocols:
		var logic := 0
		for k in s:
			if locked[k]:
				continue
			var suit: int = cards[scoring[k]].suit
			if suit == CardInstance.SPADES:
				points += 3
				if report != null:
					report.force_points += 3
			elif suit == CardInstance.DIAMONDS:
				logic += 1
		if capture and report.force_points > 0:
			report.checkpoint("Force", points, mult)
		if logic >= 2:
			if report != null:
				report.logic_bonus = 1
			mult += 1.0
			if capture:
				report.checkpoint("Logic", points, mult)
	var pair: bool = Combos.contains_pair(combo)
	for daemon_id in job.daemons:
		var d: Dictionary = DaemonCatalogue.for_job(job, daemon_id)
		var before_points := points
		var before_mult := mult
		match d["hook"]:
			&"add_points":
				points += int(d["n"])
			&"add_mult":
				mult += float(d["n"])
			&"add_mult_if_pair":
				if pair:
					mult += float(d["n"])
			&"add_mult_if_family":
				if BuildFit.family_of(combo) == d["family"]:
					mult += float(d["n"])
			&"add_mult_per_play":
				mult += float(mini(int(d["max"]), int(d["n"]) * int(job.script_plays.get(combo, 0))))
			&"add_mult_per_suit", &"add_points_per_suit":
				var cnt: int = 0
				for k in s:
					if locked[k]:
						continue
					var c: CardInstance = cards[scoring[k]]
					if c.suit == int(d["suit"]) or (active[k] and HandEvaluator.is_wild(c)):
						cnt += 1
				if d["hook"] == &"add_points_per_suit":
					points += int(d["n"]) * cnt
				else:
					mult += float(d["n"]) * cnt
		if capture and (points != before_points or mult != before_mult):
			report.checkpoint(d.name, points, mult, -1, daemon_id)
	if throttle > 0:
		var before_ice := mult
		mult = maxf(1.0, mult - float(throttle))
		if capture:
			var label := "ICE · Mult at minimum" if before_ice == mult else "ICE · -%s Mult" % String.num(before_ice - mult).trim_suffix(".0")
			report.checkpoint(label, points, mult)
	for daemon_id in job.daemons:
		var d2: Dictionary = DaemonCatalogue.for_job(job, daemon_id)
		if d2["hook"] == &"x_mult" or (d2["hook"] == &"x_mult_if_upgraded" and ScriptUpgrades.upgrades(job, combo) > 0):
			mult *= float(d2["n"]) / 100.0
			if capture:
				report.checkpoint(d2.name, points, mult, -1, daemon_id)
	for k in s:
		if active[k]:
			var fx2: Dictionary = effect_def(cards[scoring[k]])
			if fx2["hook"] == &"x_mult":
				mult *= float(fx2["n"])
				if capture:
					report.checkpoint("Glass Cannon", points, mult, cards[scoring[k]].uid)
	return [points, mult, int(floor(float(points) * mult))]

## Interrupts left once the ICE that gets through has suppressed its cards. ICE effects are stopped in order,
## so fewer Interrupts can only let more ICE through. The count falls until it agrees with what gets through.
static func _live_breaks(target: TargetNode, cards: Array, cr: ComboResult, shield: Array[bool],
		extra: int, comp: RunComputation, job: JobState) -> int:
	var subs: Array = []
	for ice in target.ice:
		subs.append_array(ice.subs)
	var breaks := -1
	var granted := 0
	while true:
		var active: Array[bool] = []
		var locked: Array[bool] = []
		for k in cr.scoring.size():
			active.append(true)
			locked.append(false)
		if breaks >= 0:
			for sub: Dictionary in subs.slice(breaks):
				for k in cr.scoring.size():
					if shield[k]:
						continue
					if sub["id"] == &"PURGE":
						active[k] = false
					elif sub["id"] == &"SUIT_LOCK" and (cards[cr.scoring[k]] as CardInstance).suit == int(sub["suit"]):
						active[k] = false
						locked[k] = true
		var next := extra + Protocols.scoring_breaks(cards, cr.scoring, cr.combo, active, locked, comp, job)
		if breaks < 0:
			granted = next
		if next == breaks:
			break
		breaks = next
	comp.breaks_suppressed = granted - breaks
	return breaks


static func compute(job: JobState, level: LevelState, target: TargetNode, play_cards: Array, capture_steps := false, guarded_before_scrape := false) -> RunComputation:
	var cards: Array = normalize_play(play_cards)
	var cr: ComboResult = Protocols.evaluate(cards) if job.protocols else HandEvaluator.evaluate(cards)
	var comp := _compute(job, level, target, cards, cr, cr, capture_steps, guarded_before_scrape)
	if not comp.wild_suppressed or not Protocols.wild_needs_effect(job):
		return comp
	var printed := Protocols.evaluate(cards, false)
	if printed.combo == cr.combo:
		return comp
	# ICE took the wild protocol away, so the Script is only what the printed protocols make.
	var granted := comp.breaks_available + comp.breaks_suppressed
	comp = _compute(job, level, target, cards, printed, cr, capture_steps, guarded_before_scrape)
	comp.breaks_suppressed = granted - comp.breaks_available
	comp.lost_combo = cr.combo
	return comp


## open_cr is the Script without ICE. It only differs from cr when ICE suppressed a wild card.
static func _compute(job: JobState, level: LevelState, target: TargetNode, cards: Array, cr: ComboResult,
		open_cr: ComboResult, capture_steps: bool, guarded_before_scrape: bool) -> RunComputation:
	var comp := RunComputation.new()
	comp.capture_steps = capture_steps
	comp.target_id = target.uid
	comp.cards = cards
	comp.combo = cr.combo
	comp.scoring = cr.scoring
	var scoring: Array[int] = cr.scoring
	var s: int = scoring.size()
	var pts: Array[int] = []
	var active: Array[bool] = []
	var locked: Array[bool] = []
	var shield: Array[bool] = []
	for k in s:
		var c: CardInstance = cards[scoring[k]]
		pts.append(c.points())
		active.append(c.has_effect())
		locked.append(false)
		shield.append(c.effect_id == &"shielded")
	var pair: bool = Combos.contains_pair(cr.combo)

	var breaks: int = 0
	if job.has_daemon(&"ghost_protocol"):
		breaks += int(DaemonCatalogue.for_job(job, &"ghost_protocol")["n"])
	if Protocols.scoring_only(job):
		breaks = _live_breaks(target, cards, cr, shield, breaks, comp, job)
	elif job.protocols:
		breaks += Protocols.break_count(cards, cr.combo, comp)
	elif pair:
		for k in s:
			if active[k]:
				var fx: Dictionary = effect_def(cards[scoring[k]])
				if fx["hook"] == &"break_first":
					breaks += int(fx["n"])

	comp.breaks_available = breaks
	var degrade: int = 0
	var throttle: int = 0
	var feedback: int = 0
	var sever_thresholds: Array[int] = []
	for ice in target.ice:
		for sub: Dictionary in ice.subs:
			var sid: StringName = sub["id"]
			var entry: Dictionary = {"ice_uid": ice.uid, "ice_id": ice.ice_id, "sub": sid, "broken": false,
				"effect": sub.duplicate(), "target_score": level.target_score}
			if breaks > 0:
				breaks -= 1
				entry["broken"] = true
				comp.fired.append(entry)
				continue
			comp.fired.append(entry)
			match sid:
				&"SHRED":
					if s > 0 and not shield[s - 1]:
						pts[s - 1] = maxi(0, pts[s - 1] - int(sub["x"]))
				&"SCRAMBLE":
					var best: int = -1
					var best_pts: int = -1
					for k in s:
						if pts[k] > best_pts:
							best_pts = pts[k]
							best = k
					if best >= 0 and not shield[best]:
						pts[best] = 0
				&"SUIT_LOCK":
					for k in s:
						if not shield[k] and (cards[scoring[k]] as CardInstance).suit == int(sub["suit"]):
							pts[k] = 0
							active[k] = false
							locked[k] = true
				&"PURGE":
					for k in s:
						if not shield[k]:
							active[k] = false
				&"DEGRADE":
					degrade += 1
				&"THROTTLE":
					throttle += 1
				&"FEEDBACK":
					feedback += 1
				&"SIPHON":
					entry["creds_lost"] = comp.add_siphon(int(sub["n"]), job.creds)
				&"DRAIN":
					entry["draw_penalty"] = 1
					comp.drain += 1
				&"LOCKOUT":
					entry["discards_lost"] = comp.add_lockout(level.discards_left)
				&"SEVER":
					sever_thresholds.append(IceCatalogue.round5(level.target_score * int(sub["pct"])))
				&"HUNT":
					comp.hunt += int(sub["n"])
				&"QUARANTINE":
					if s > 0 and not shield[s - 1]:
						comp.quarantine_uid = (cards[scoring[s - 1]] as CardInstance).uid

	for k in s:
		if HandEvaluator.is_wild(cards[scoring[k]]) and not active[k]:
			comp.wild_suppressed = true

	if job.protocols:
		var cache := 0
		for k in s:
			if not locked[k] and cards[scoring[k]].suit == CardInstance.CLUBS:
				cache += 1
		comp.cache_gain = 1 if cache >= 2 else 0
		if ProtocolPower.active(job):
			var counts := ProtocolPower.counts(job, cards, scoring, locked)
			comp.cache_gain = ProtocolPower.CACHE_CREDS[counts[CardInstance.CLUBS]]
			comp.ghost_trace = ProtocolPower.GHOST_TRACE[counts[CardInstance.HEARTS]]
			if job.pilot and counts[CardInstance.HEARTS] == 1 and (guarded_before_scrape or not target.ice.is_empty()):
				comp.ghost_trace = 1
		# Network-wide security runs independently of target ICE.
		if Protocols.pulse(level):
			comp.pulse = Protocols.ALERTS[level.index - 1]
			match level.index:
				2: comp.pulse_loss = comp.add_lockout(level.discards_left)
				3:
					comp.pulse_loss = 1
					comp.drain += comp.pulse_loss
				4: comp.pulse_loss = comp.add_siphon(3, job.creds)
	var folded: Array = _fold(job, level, cr.combo, cards, scoring, pts, active, locked, degrade, throttle, comp)
	comp.points = folded[0]
	comp.mult = folded[1]
	var hs: int = folded[2]
	for i in feedback:
		hs = hs * 9 / 10
	comp.feedback_loss = int(folded[2]) - hs
	var no_ice_pts: Array[int] = []
	var no_ice_active: Array[bool] = []
	var no_ice_locked: Array[bool] = []
	for i in open_cr.scoring:
		var c2: CardInstance = cards[i]
		no_ice_pts.append(c2.points())
		no_ice_active.append(c2.has_effect())
		no_ice_locked.append(false)
	var unguarded: Array = _fold(job, level, open_cr.combo, cards, open_cr.scoring, no_ice_pts, no_ice_active, no_ice_locked, 0, 0)
	comp.unguarded_score = unguarded[2]
	var floor_value: int = comp.unguarded_score * LevelTable.SCRAPE_FLOOR_PCT / 100
	if hs < floor_value:
		hs = floor_value
		comp.floor_applied = true
	comp.hand_score = maxi(0, hs)
	comp.base_points = ScriptUpgrades.base_points(job, cr.combo)
	comp.base_mult = ScriptUpgrades.base_mult(job, cr.combo)
	for t in sever_thresholds:
		comp.sever_threshold = maxi(comp.sever_threshold, t)
		if comp.hand_score < t:
			comp.severed = true

	var lockpick: int = 0
	for k in s:
		if not active[k]:
			continue
		var c3: CardInstance = cards[scoring[k]]
		var fx3: Dictionary = effect_def(c3)
		match fx3["hook"]:
			&"scrape_discount":
				lockpick = maxi(lockpick, int(fx3["n"]))
			&"breach_creds":
				comp.payload_creds += int(fx3["n"])
			&"extra_data":
				comp.extra_data += int(fx3["n"])
			&"x_mult":
				if not c3.salvage and fx3.has("destroy_pct"):
					comp.glass_uids.append(c3.uid)
					comp.glass_pct = int(fx3["destroy_pct"])
	comp.lockpick_discount = lockpick
	comp.trace_gain = RigRules.run_trace(job, level, comp)
	return comp
