extends SceneTree
## Balance estimates: godot --headless --path . -s res://src/tools/dead_signal/ds_sim.gd -- runs=200 seeds=1000

func _init() -> void:
	var args := {"runs": 200, "seeds": 1000}
	for a in OS.get_cmdline_user_args():
		var pair := a.split("=")
		if pair.size() == 2 and args.has(pair[0]):
			args[pair[0]] = int(pair[1])
	_generation(args.seeds)
	for aware in [true, false]:
		_play(args.runs, aware)
	_hands(3000)
	quit()


func _generation(count: int) -> void:
	var bad := 0
	var security := {}
	var reach := 0
	var shortcuts := 0
	for s in range(1, count + 1):
		var map := DsMapGen.generate(s)
		if map == null or not DsMapGen.validate(map).is_empty():
			bad += 1
			continue
		var n := 0
		for v in map.nodes:
			if v.type == &"firewall" or v.type == &"ice":
				n += 1
		security[n] = security.get(n, 0) + 1
		var dist := map.distances(0)
		for i in dist:
			if dist[i] <= DsBalance.TRACE_BUDGET / 5:
				reach += 1
		for k in map.edges:
			shortcuts += 1 if map.edges[k].hidden else 0
	print("## Generation, %d seeds" % count)
	print("invalid maps: %d" % bad)
	print("security per map: %s" % str(security))
	print("mean vertices within %d steps of entry: %.1f of %d" % [DsBalance.TRACE_BUDGET / 5, float(reach) / count, DsBalance.VERTICES])
	print("mean hidden links: %.1f" % (float(shortcuts) / count))


func _play(runs: int, aware: bool) -> void:
	var won := 0
	var stalled := 0
	var visited := 0
	var deployed := 0
	var fights := {}
	var hands := {}
	var suits := [0, 0, 0, 0]
	var scores: Array = []
	var bot := DsBot.new()
	bot.suit_aware = aware
	for s in range(1, runs + 1):
		var r: Dictionary = bot.play_run(DsRun.new(s))
		won += 1 if r.won else 0
		stalled += 1 if r.stalled else 0
		if r.visited_at_deploy >= 0:
			deployed += 1
			visited += r.visited_at_deploy
		for k in r.fights:
			var t: Array = fights.get(k, [0, 0, 0])
			for i in 3:
				t[i] += r.fights[k][i]
			fights[k] = t
		for combo in r.stats.hands:
			hands[combo] = hands.get(combo, 0) + r.stats.hands[combo]
		for i in 4:
			suits[i] += r.stats.suits[i]
		scores.append_array(r.stats.hand_scores)
	scores.sort()
	var total := 0
	for k in hands:
		total += hands[k]
	print("\n## Bot, %d runs, %s" % [runs, "reads weak suits" if aware else "ignores weak suits"])
	print("wins %.0f%%, stalled %d" % [100.0 * won / runs, stalled])
	print("vertices visited before the Hunter: %.1f (in %d runs)" % [float(visited) / maxi(1, deployed), deployed])
	for k in fights:
		var t: Array = fights[k]
		print("%s: %d fights, %.0f%% won, %.2f hands each" % [k, t[0], 100.0 * t[1] / t[0], float(t[2]) / t[0]])
	if not scores.is_empty():
		print("median hand score %d, 90th percentile %d" % [scores[scores.size() / 2], scores[scores.size() * 9 / 10]])
	var mix: Array[String] = []
	for combo in range(9):
		if hands.has(combo):
			mix.append("%s %.0f%%" % [Combos.combo_name(combo), 100.0 * hands[combo] / total])
	print("hands: " + ", ".join(mix))
	print("scoring suits S/H/D/C: %s" % str(suits))


## Score of the best hand in a fresh 8-card draw, with and without a weak suit.
func _hands(draws: int) -> void:
	var deck := DsCard.make_deck()
	var rng := Pcg32.new()
	rng.seed_with(99, 99)
	var plain := 0
	var weak := 0
	var changed := 0
	for n in draws / 10:
		var pool := deck.duplicate()
		var hand: Array = []
		for i in 8:
			hand.append(pool.pop_at(rng.bounded(pool.size())))
		var picks: Array = []
		for vuln in [-1, rng.bounded(4)]:
			var best := 0
			var key := ""
			for mask in range(1, 256):
				var cards: Array = []
				for i in 8:
					if mask & (1 << i):
						cards.append(hand[i])
				if cards.size() > 5:
					continue
				var r := DsScoring.score(cards, {"vuln": vuln})
				if r.total > best:
					best = r.total
					key = str(r.scoring.map(func(i): return cards[i].uid))
			picks.append([best, key])
		plain += picks[0][0]
		weak += picks[1][0]
		changed += 1 if picks[0][1] != picks[1][1] else 0
	var count := draws / 10
	print("\n## Best hand from a fresh draw, %d draws" % count)
	print("mean score %.0f without a weak suit, %.0f with one" % [float(plain) / count, float(weak) / count])
	print("the weak suit changes which cards are best in %.0f%% of draws" % (100.0 * changed / count))
