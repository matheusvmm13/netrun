class_name DsBot
extends RefCounted
## A simple automated player for balance estimates. It picks the best hand it can see,
## walks to the nearest useful site and fights THE JUDGE once deployed.

var suit_aware := true
var max_actions := 600


## The best scoring selection in hand, as card uids.
func best_hand(run: DsRun) -> Array:
	var hand := run.enc.hand
	var ctx := run.score_context()
	if not suit_aware:
		ctx.vuln = -1
	var best: Array = []
	var best_total := -1
	for mask in range(1, 1 << hand.size()):
		var cards: Array = []
		for i in hand.size():
			if mask & (1 << i):
				cards.append(hand[i])
		if cards.size() > 5:
			continue
		var total: int = DsScoring.score(cards, ctx).total
		if total > best_total:
			best_total = total
			best = cards
	return best.map(func(c): return c.uid)


func fight(run: DsRun) -> void:
	while run.enc != null and not run.over:
		var pick := best_hand(run)
		var total: int = run.preview(pick).total
		var need := run.enc.target - run.enc.score
		if total < need and total * run.enc.hands < need and run.enc.discards > 0 and not run.enc.draw.is_empty():
			# Throw away what the best hand does not score, lowest ranks first.
			var keep := {}
			var p := run.preview(pick)
			for i in p.scoring:
				keep[p.cards[i].uid] = true
			var toss: Array = run.enc.hand.filter(func(c): return not keep.has(c.uid))
			toss.sort_custom(func(a, b): return a.rank < b.rank)
			run.discard(toss.slice(0, 5).map(func(c): return c.uid))
			continue
		# Filler that does not score is free to cycle out.
		run.play(pick)


func _card_for(run: DsRun, kind: StringName) -> int:
	var cards := run.deck.duplicate()
	cards.sort_custom(func(a, b): return a.rank < b.rank)
	if kind == &"remove":
		return cards[0].uid
	for i in range(cards.size() - 1, -1, -1):
		if not DsCard.boosted(cards[i]):
			return cards[i].uid
	return cards[0].uid


func take(run: DsRun) -> void:
	var o := run.offer
	if o.kind == &"market":
		for i in o.options.size():
			var opt: Dictionary = o.options[i]
			if opt.kind == &"daemon" and run.daemons.size() < DsBalance.SLOTS and run.choice_block(i) == "":
				run.choose(i)
		run.close_offer()
		return
	var order := [&"daemon", &"heal", &"duplicate", &"upgrade", &"credits", &"remove", &"cool"]
	for kind: StringName in order:
		for i in o.options.size():
			var opt: Dictionary = o.options[i]
			if opt.kind != kind or run.choice_block(i) != "":
				continue
			if kind == &"daemon" and run.daemons.size() >= DsBalance.SLOTS:
				continue
			var arg := -1
			if kind in [&"duplicate", &"upgrade", &"remove"]:
				arg = _card_for(run, kind)
			if run.choose(i, arg) == "":
				return
	run.close_offer()


## Next vertex to walk toward.
func goal(run: DsRun) -> int:
	if run.deployed():
		return run.hunter_at
	var dist := run.map.distances(run.player)
	var best := -1
	var best_value := 0.0
	var ids := dist.keys()
	ids.sort()
	for i in ids:
		var n: Dictionary = run.map.nodes[i]
		if i == run.player:
			continue
		var value := 0.0
		if not n.seen:
			value = 2.0
		elif not n.done:
			match n.type:
				&"cache", &"vault": value = 8.0
				&"workshop", &"safehouse": value = 4.0
				&"market": value = 6.0 if run.credits >= 5 and not n.visited else 0.0
				&"router", &"scanner": value = 2.0 if not n.visited else 0.0
				&"firewall": value = 3.0
				&"ice": value = 4.0 if run.daemons.size() >= 3 else 0.0
				&"relay": value = 0.5 if not n.visited else 0.0
		value /= float(dist[i] + 1)
		if value > best_value:
			best = i
			best_value = value
	return best


func play_run(run: DsRun) -> Dictionary:
	var report := {"visited_at_deploy": -1, "fights": {}, "trace_end": 0}
	var actions := 0
	while not run.over and actions < max_actions:
		actions += 1
		if run.deployed() and report.visited_at_deploy < 0:
			report.visited_at_deploy = run.map.nodes.filter(func(n): return n.visited).size()
		if run.enc != null:
			var kind := run.enc.kind
			var tally: Array = report.fights.get(kind, [0, 0, 0])
			var before := run.enc.hands
			var enc := run.enc
			var wins: int = run.stats.wins
			fight(run)
			tally[0] += 1
			tally[1] += 1 if run.stats.wins > wins else 0
			tally[2] += before - enc.hands
			report.fights[kind] = tally
			continue
		if not run.offer.is_empty():
			take(run)
			continue
		var to := goal(run)
		if to < 0:
			# Nothing left to see: burn time until the Hunter shows.
			run.debug_trace(1)
			continue
		var path := run.map.path(run.player, to)
		if path.is_empty():
			if run.deployed():
				run.debug_trace(1)
				continue
			run.map.nodes[to].seen = true
			run.debug_trace(1)
			continue
		run.step(path[0])
	report["won"] = run.won
	report["stalled"] = not run.over
	report["trace_end"] = run.trace
	report["stats"] = run.stats
	report["daemons"] = run.daemons.duplicate()
	report["integrity"] = run.integrity
	return report
