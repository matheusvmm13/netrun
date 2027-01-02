extends SceneTree
## Protocol Combat balance estimates, all reproducible from fixed seeds.
## godot --headless --path . -s res://src/tools/dead_signal/ds_protocol_sim.gd -- section=openings
## sections: openings, encounters, experiments, runs, calibrate
## args: hands=50000 fights=1000 runs=300 preset=tactical sync=direct

var args := {"section": "openings", "hands": "50000", "fights": "1000", "runs": "300", "preset": "", "sync": "", "scale": ""}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var pair := a.split("=")
		if pair.size() == 2 and args.has(pair[0]):
			args[pair[0]] = pair[1]
	match args.section:
		"openings": _openings()
		"encounters": _encounters()
		"experiments": _experiments()
		"runs": _runs()
		"calibrate": _calibrate()
	quit()


func _presets() -> Array:
	return DsRules.PRESETS if args.preset == "" else [StringName(args.preset)]


func _syncs() -> Array:
	return [&"direct", &"progressive"] if args.sync == "" else [StringName(args.sync)]


# ---------------------------------------------------------------- opening hands

## Every selection of up to five cards of the 27-card deck, scored once by the real engine.
func _table(deck: Array, variant: StringName, vuln: int) -> Dictionary:
	var out := {}
	var picks: Array = []
	_fill(deck, 0, 0, picks, {"sync": variant, "vuln": vuln}, out)
	return out


func _fill(deck: Array, from: int, mask: int, picks: Array, ctx: Dictionary, out: Dictionary) -> void:
	for i in range(from, deck.size()):
		picks.append(deck[i])
		var m := mask | (1 << i)
		out[m] = DsProtocol.score(picks, ctx).total
		if picks.size() < DsBalance.MAX_REGISTERS:
			_fill(deck, i + 1, m, picks, ctx, out)
		picks.pop_back()


static func _choose(n: int, k: int) -> int:
	var r := 1
	for i in k:
		r = r * (n - i) / (i + 1)
	return r


## Index sets of `limit` or fewer out of `hand` positions, as position masks.
static func _subsets(hand: int, limit: int) -> Array:
	var out: Array = []
	for mask in range(1, 1 << hand):
		var bits := 0
		for i in hand:
			bits += (mask >> i) & 1
		if bits <= limit:
			out.append([mask, bits])
	return out


func _openings() -> void:
	var deck := DsProtocolRun.new(1).deck
	var wanted := int(args.hands)
	print("## Best opening execution, unmodified 27-card deck\n")
	print("| Preset | Sync | Hands | Mean | Median | P90 | Breach/BW | REP>1 | SYNC>1 | Both | 2+ groups | Uses 1-3 | Full size | Ties | Weak changes play |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var chances: Array[String] = []
	for variant: StringName in _syncs():
		var plain := _table(deck, variant, -1)
		var weak := _table(deck, variant, DsProtocol.FORCE)
		for preset: StringName in _presets():
			var rules := DsRules.preset(preset, variant)
			var n := rules.hand_size
			var subs := _subsets(n, rules.registers)
			var total_hands := _choose(27, n)
			var exhaustive := total_hands <= 300000
			var rng := Pcg32.new()
			rng.seed_with(2027, n)
			var scores: Array = []
			var per_bw := 0.0
			var tally := {"rep": 0, "sync": 0, "both": 0, "groups": 0, "low": 0, "full": 0, "tie": 0, "vuln": 0}
			var seen := {"pair": 0, "triple": 0, "sync3": 0, "sync4": 0, "neither": 0, "both": 0}
			var values := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			var sizes := [0, 0, 0, 0, 0, 0]
			var combo: Array = range(n)
			var count := total_hands if exhaustive else wanted
			for h in count:
				var hand: Array
				if exhaustive:
					hand = combo.duplicate()
					_next(combo, 27)
				else:
					var pool: Array = range(27)
					hand = []
					for i in n:
						hand.append(pool.pop_at(rng.bounded(pool.size())))
				var best := 0
				var best_mask := 0
				var best_size := 9
				var ties := 0
				var weak_best := 0
				var weak_mask := 0
				var weak_size := 9
				for s in subs:
					var key := 0
					for i in n:
						if s[0] & (1 << i):
							key |= 1 << hand[i]
					var v: int = plain[key]
					if v > best:
						best = v
						best_mask = key
						best_size = s[1]
						ties = 1
					elif v == best:
						ties += 1
						# Equal scores: the cheaper selection is the best one.
						if s[1] < best_size:
							best_mask = key
							best_size = s[1]
					var w: int = weak[key]
					if w > weak_best or (w == weak_best and s[1] < weak_size):
						weak_best = w
						weak_mask = key
						weak_size = s[1]
				scores.append(best)
				per_bw += float(best) / best_size
				var by_value := {}
				var protocols := {}
				var low := false
				for i in 27:
					if best_mask & (1 << i):
						var card: CardInstance = deck[i]
						by_value[card.rank] = by_value.get(card.rank, 0) + 1
						protocols[card.suit] = true
						values[card.rank] += 1
						low = low or card.rank <= 3
				var groups := by_value.values().filter(func(c): return c > 1).size()
				var synced := protocols.size() == 1 and best_size > 1
				tally.rep += int(groups > 0)
				tally.sync += int(synced)
				tally.both += int(groups > 0 and synced)
				tally.groups += int(groups > 1)
				tally.low += int(low)
				tally.full += int(best_size == rules.registers)
				tally.tie += int(ties > 1)
				tally.vuln += int(weak_mask != best_mask)
				sizes[best_size] += 1
				var held := {}
				var suits := [0, 0, 0]
				for c in hand:
					held[deck[c].rank] = held.get(deck[c].rank, 0) + 1
					suits[deck[c].suit] += 1
				var pair := held.values().any(func(c): return c >= 2)
				var three: bool = suits.max() >= 3
				seen.pair += int(pair)
				seen.triple += int(held.values().any(func(c): return c >= 3))
				seen.sync3 += int(three)
				seen.sync4 += int(suits.max() >= 4)
				seen.neither += int(not pair and not three)
				seen.both += int(pair and three)
			scores.sort()
			var mean := 0.0
			for s in scores:
				mean += s
			var pct := func(x: int) -> String: return "%.1f%%" % (100.0 * x / count)
			print("| %s | %s | %d%s | %.0f | %d | %d | %.1f | %s | %s | %s | %s | %s | %s | %s | %s |" % [
				rules.preset_name(), DsRules.SYNC_NAMES[variant], count, "" if exhaustive else " sampled",
				mean / count, scores[count / 2], scores[count * 9 / 10], per_bw / count,
				pct.call(tally.rep), pct.call(tally.sync), pct.call(tally.both), pct.call(tally.groups),
				pct.call(tally.low), pct.call(tally.full), pct.call(tally.tie), pct.call(tally.vuln)])
			if variant == _syncs()[0]:
				var mix: Array[String] = []
				for i in range(1, 10):
					mix.append("%d:%.0f%%" % [i, 100.0 * values[i] / count])
				var szs: Array[String] = []
				for i in range(1, rules.registers + 1):
					szs.append("%d:%.1f%%" % [i, 100.0 * sizes[i] / count])
				chances.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [rules.preset_name(),
					pct.call(seen.pair), pct.call(seen.triple), pct.call(seen.sync3), pct.call(seen.sync4),
					pct.call(seen.both), pct.call(seen.neither), " ".join(szs), " ".join(mix)])
	print("\n## What the opening hand offers\n")
	print("| Preset | Pair+ | Triple+ | 3 of a protocol | 4 of a protocol | Pair and 3-protocol | Neither | Best-play size | Value used in best play |")
	print("|---|---|---|---|---|---|---|---|---|")
	print("\n".join(chances))


static func _next(combo: Array, n: int) -> void:
	var k := combo.size()
	var i := k - 1
	while i >= 0 and combo[i] == n - k + i:
		i -= 1
	if i < 0:
		return
	combo[i] += 1
	for j in range(i + 1, k):
		combo[j] = combo[j - 1] + 1


# ---------------------------------------------------------------- encounters

## Play `fights` breaches of one kind. setup(run) edits the deck or equipment first.
func _series(rules: DsRules, kind: StringName, policy: StringName, fights: int, setup := Callable(), modifier: StringName = &"-", target := 0) -> Dictionary:
	var bot := DsProtocolBot.new()
	bot.policy = policy
	var t := {"wins": 0, "exec": 0, "bw": 0, "left": 0, "discards": 0, "rep": 0, "sync": 0, "stacked": 0,
		"win_rep": 0, "win_sync": 0, "win_both": 0, "low": 0, "high": 0, "cards": 0, "sizes": [0, 0, 0, 0, 0, 0], "scores": []}
	for s in range(1, fights + 1):
		var run := DsProtocolRun.new(s, rules)
		if setup.is_valid():
			setup.call(run)
		var mod: StringName = modifier
		if mod == &"-":
			var pool: Array = DsBalance.ADVANCED_MODIFIERS if kind == &"advanced" else (DsBalance.ICE_MODIFIERS if kind == &"ice" else [&""])
			mod = pool[s % pool.size()] if rules.modifiers_on else &""
		run.lab_encounter(kind, target, mod, s % rules.protocols if rules.vuln_bonus > 0 else -1, [])
		var enc := run.enc
		var discards := enc.discards
		var total_bw := enc.bandwidth
		var seen := {}
		while run.enc != null:
			var all := bot.options(run)
			var pick := bot.choose_play(run, all)
			var need: int = enc.target - enc.score
			if policy != &"greedy" and enc.discards > 0 and pick.total < need and float(pick.total) / pick.cost * enc.bandwidth < need * 1.15:
				var toss := bot.discards_for(run)
				if not toss.is_empty() and run.discard(toss) == "":
					continue
			var r := run.play(pick.cards.map(func(c): return c.uid))
			t.exec += 1
			t.sizes[pick.cost] += 1
			t.rep += int(r.rep > 1)
			t.sync += int(r.sync > 1)
			t.stacked += int(r.rep > 1 and r.sync > 1)
			t.scores.append(r.total)
			for c in pick.cards:
				t.cards += 1
				t.low += int(c.rank <= 3)
				t.high += int(c.rank >= 7)
			if r.outcome == &"win":
				t.wins += 1
				t.win_rep += int(r.rep > 1)
				t.win_sync += int(r.sync > 1)
				t.win_both += int(r.rep > 1 and r.sync > 1)
		t.bw += total_bw - enc.bandwidth
		t.left += enc.bandwidth
		t.discards += discards - enc.discards
	t["n"] = fights
	return t


func _row(t: Dictionary) -> String:
	var n: float = t.n
	var e: float = maxf(1.0, t.exec)
	var w: float = maxf(1.0, t.wins)
	var s: Array = t.sizes
	return "%.1f%% | %.2f | %.2f | %.2f | %.2f | %.0f%% | %.0f%% | %.0f%% | %.0f%% / %.0f%% / %.0f%% | %.0f%% | %.0f%% | %s" % [
		100.0 * t.wins / n, t.exec / n, t.bw / n, t.left / n, t.discards / n,
		100.0 * t.rep / e, 100.0 * t.sync / e, 100.0 * t.stacked / e,
		100.0 * t.win_rep / w, 100.0 * t.win_sync / w, 100.0 * t.win_both / w,
		100.0 * t.low / maxf(1.0, t.cards), 100.0 * t.high / maxf(1.0, t.cards),
		"/".join(range(1, 6).map(func(i): return "%.0f" % (100.0 * s[i] / e)))]


const HEADER := "| Won | Executions (Trace) | BW used | BW left | Discards | REP>1 | SYNC>1 | Both | Winning blow REP/SYNC/both | Cards 1-3 | Cards 7-9 | Size 1/2/3/4/5 % |"
const RULE := "|---|---|---|---|---|---|---|---|---|---|---|---|"


func _encounters() -> void:
	var fights := int(args.fights)
	for variant: StringName in _syncs():
		for preset: StringName in _presets():
			var rules := DsRules.preset(preset, variant)
			print("\n### %s, %s Sync, %d breaches each\n" % [rules.preset_name(), DsRules.SYNC_NAMES[variant], fights])
			print("| Enemy | Target | Policy " + HEADER)
			print("|---|---|---" + RULE)
			for kind: StringName in [&"firewall", &"advanced", &"ice", &"hunter"]:
				var target := DsProtocolRun.new(1, rules).target_for(kind)
				for policy: StringName in [&"greedy", &"efficient", &"planner"]:
					print("| %s | %d | %s | %s |" % [kind, target, policy, _row(_series(rules, kind, policy, fights))])


## Win rates across a range of targets, to choose them.
func _calibrate() -> void:
	var fights := int(args.fights)
	var rules := DsRules.preset(&"tactical", &"direct") if args.preset == "" else DsRules.preset(StringName(args.preset), StringName(args.sync))
	for kind: StringName in [&"firewall", &"advanced", &"ice", &"hunter"]:
		var base: int = DsBalance.PROTOCOL_ENCOUNTERS[kind].target
		var line: Array[String] = []
		for k in [0.8, 0.9, 1.0, 1.1, 1.25]:
			var target := int(base * k)
			var a := _series(rules, kind, &"greedy", fights, Callable(), &"-", target)
			var b := _series(rules, kind, &"efficient", fights, Callable(), &"-", target)
			line.append("%d: %.0f/%.0f" % [target, 100.0 * a.wins / fights, 100.0 * b.wins / fights])
		print("%s %s %s (greedy/efficient win%%) %s" % [rules.preset_name(), rules.sync, kind, "  ".join(line)])


# ---------------------------------------------------------------- builds

static func _copies(run: DsProtocolRun, value: int, protocol: int, n: int) -> void:
	for i in n:
		run.deck.append(CardInstance.make(200 + i, value, protocol))


static func _mono(run: DsProtocolRun) -> void:
	for c in run.deck:
		c.suit = DsProtocol.FORCE


static func _convert(run: DsProtocolRun, n: int) -> void:
	var done := 0
	for c in run.deck:
		if c.suit != DsProtocol.FORCE and c.rank > 9 - n and c.suit == DsProtocol.CACHE:
			c.suit = DsProtocol.FORCE
			done += 1
		if done >= n:
			return


static func _thin_high(run: DsProtocolRun) -> void:
	for c in run.deck.duplicate():
		if c.rank <= 3:
			run.deck.erase(c)


static func _thin_low(run: DsProtocolRun) -> void:
	for c in run.deck.duplicate():
		if c.rank >= 7:
			run.deck.erase(c)


func _experiments() -> void:
	var fights := int(args.fights)
	for variant: StringName in _syncs():
		var cases: Array = [
			["Baseline", Callable(), DsRules.preset(&"tactical", variant)],
			["Expansion Bus (5 registers)", func(r): r.hardware.append(&"bus"), null],
			["Memory Chip (hand 8)", func(r): r.hardware.append(&"memory"), null],
			["Battery Pack (+2 BW)", func(r): r.hardware.append(&"battery"), null],
			["Bus + Memory", func(r): r.hardware.assign([&"bus", &"memory"]), null],
			["+3 copies of FORCE 9", _copies.bind(9, 0, 3), null],
			["+3 copies of FORCE 2", _copies.bind(2, 0, 3), null],
			["4 high CACHE converted to FORCE", _convert.bind(4), null],
			["Mono-protocol deck (all FORCE)", _mono, null],
			["Removed values 1-3 (18 cards)", _thin_high, null],
			["Removed values 7-9 (18 cards)", _thin_low, null],
		]
		for d in DsDaemons.PROTOCOL:
			if d[3] == &"combat" or d[0] in [&"zeroday", &"backlash"]:
				if d[0] not in [&"overflow", &"zeroday"]:
					cases.append(["Daemon " + d[1], _daemon.bind(d[0]), null])
		cases.append(["Low-card build: UNDERFLOW + MICROCODE + COMPRESSION", func(r):
			r.daemons.assign([&"underflow", &"microcode", &"compression"]), null])
		cases.append(["REP build: FORK + 3 copies of CACHE 5", func(r):
			r.daemons.append(&"fork")
			_copies(r, 5, 1, 3), null])
		var base := DsRules.preset(&"tactical", variant)
		for b in [7, 9]:
			var rules := base.copy()
			rules.bandwidth = b
			cases.append(["Bandwidth %d" % b, Callable(), rules])
		for v in [0, 6]:
			var rules := base.copy()
			rules.vuln_bonus = v
			cases.append(["Vulnerability +%d" % v, Callable(), rules])
		var wild := base.copy()
		wild.wild_one = true
		cases.append(["Wild One on", Callable(), wild])
		var plain := base.copy()
		plain.modifiers_on = false
		cases.append(["Enemy restrictions off", Callable(), plain])
		print("\n### Builds, %s Sync, efficient player, %d breaches each\n" % [DsRules.SYNC_NAMES[variant], fights])
		print("| Build | Firewall won | Advanced won | ICE won | Judge won | Mean BREACH | Breach/BW | Cards 1-3 |")
		print("|---|---|---|---|---|---|---|---|")
		for c in cases:
			var rules: DsRules = c[2] if c[2] != null else base
			var cells: Array[String] = []
			var sum := 0.0
			var n := 0
			var bw := 0
			var low := 0
			var cards := 0
			for kind: StringName in [&"firewall", &"advanced", &"ice", &"hunter"]:
				var t := _series(rules, kind, &"efficient", fights, c[1])
				cells.append("%.0f%%" % (100.0 * t.wins / fights))
				for s in t.scores:
					sum += s
				n += t.scores.size()
				bw += t.bw
				low += t.low
				cards += t.cards
			print("| %s | %s | %.0f | %.1f | %.0f%% |" % [c[0], " | ".join(cells), sum / n, sum / bw, 100.0 * low / cards])


static func _daemon(run: DsProtocolRun, id: StringName) -> void:
	run.daemons.append(id)
	if id == &"backlash":
		run.backlashed.assign(["a", "b", "c", "d"])


# ---------------------------------------------------------------- full runs

func _runs() -> void:
	var runs := int(args.runs)
	print("| Preset | Sync | Player | Runs won | Stalled | Firewall | Advanced | ICE | Judge | Executions/breach | Trace from breaches | Discards/breach | Deck at end | Hardware |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var extra: Array[String] = []
	for variant: StringName in _syncs():
		for preset: StringName in _presets():
			for policy: StringName in ([&"greedy", &"efficient"] if preset == &"tactical" else [&"efficient"]):
				var bot := DsProtocolBot.new()
				bot.policy = policy
				var won := 0
				var stalled := 0
				var fights := {}
				var exec := 0
				var discards := 0
				var deck := 0
				var hw := 0
				var daemons := {}
				var held := {}
				for s in range(1, runs + 1):
					var rules := DsRules.preset(preset, variant)
					# scale=firewall,advanced,ice,hunter multipliers to trial new targets
					var k4: PackedStringArray = str(args.scale).split(",", false)
					for i in k4.size():
						rules.kind_scale[[&"firewall", &"advanced", &"ice", &"hunter"][i]] = float(k4[i])
					var run := DsProtocolRun.new(s, rules)
					var r: Dictionary = bot.play_run(run)
					won += int(r.won)
					stalled += int(r.stalled)
					exec += run.stats.executions
					discards += run.stats.discards
					deck += run.deck.size()
					hw += run.hardware.size()
					for d in run.daemons:
						daemons[d] = daemons.get(d, 0) + 1
						held[d] = held.get(d, 0) + int(r.won)
					for k in r.fights:
						var t: Array = fights.get(k, [0, 0])
						t[0] += r.fights[k][0]
						t[1] += r.fights[k][1]
						fights[k] = t
				var rate := func(k: StringName) -> String:
					return "%.0f%%" % (100.0 * fights[k][1] / fights[k][0]) if fights.has(k) else "-"
				var breaches := 0
				for k in fights:
					breaches += fights[k][0]
				print("| %s | %s | %s | %.0f%% | %d | %s | %s | %s | %s | %.2f | %.1f per run | %.2f | %.1f | %.2f |" % [
					preset, variant, policy, 100.0 * won / runs, stalled, rate.call(&"firewall"), rate.call(&"advanced"),
					rate.call(&"ice"), rate.call(&"hunter"), float(exec) / maxi(1, breaches), float(exec) / runs,
					float(discards) / maxi(1, breaches), float(deck) / runs, float(hw) / runs])
				if preset == &"tactical" and policy == &"efficient":
					var rows: Array = daemons.keys()
					rows.sort_custom(func(a, b): return float(held[a]) / daemons[a] > float(held[b]) / daemons[b])
					extra.append("\n%s Sync, run win rate when the Daemon was installed: " % variant + ", ".join(rows.map(
						func(d): return "%s %.0f%% (%d)" % [d, 100.0 * held[d] / daemons[d], daemons[d]])))
	print("\n".join(extra))
