class_name DsProtocolBot
extends DsBot
## Automated player for Protocol Combat. It reads only its hand and what the screen shows,
## never the draw pile. Policies:
##   greedy     highest BREACH now, never discards
##   efficient  finishes with the fewest cards when it can, else best BREACH per bandwidth; discards
##   planner    like efficient, but also counts the best follow-up left in hand
## Order policy: the strongest card goes in register 01 (only CASCADE cares).

var policy: StringName = &"efficient"
var log_wins: Array = [] ## [rep, sync] of each winning execution


## Every legal selection as {mask, cards, total, cost, result}.
func options(run: DsProtocolRun) -> Array:
	var enc := run.enc
	var ctx := run.score_context()
	var hand: Array = enc.hand.duplicate()
	hand.sort_custom(func(a, b): return a.rank > b.rank if a.rank != b.rank else a.uid < b.uid)
	var limit := mini(enc.registers, enc.bandwidth)
	var out: Array = []
	var picks: Array = []
	_walk(hand, 0, limit, 0, picks, ctx, out)
	return out


func _walk(hand: Array, from: int, limit: int, mask: int, picks: Array, ctx: Dictionary, out: Array) -> void:
	for i in range(from, hand.size()):
		picks.append(hand[i])
		var r := DsProtocol.score(picks, ctx)
		var m := mask | (1 << i)
		out.append({"mask": m, "cards": picks.duplicate(), "total": r.total, "cost": picks.size(), "result": r})
		if picks.size() < limit:
			_walk(hand, i + 1, limit, m, picks, ctx, out)
		picks.pop_back()


func choose_play(run: DsProtocolRun, all: Array) -> Dictionary:
	var need: int = run.enc.target - run.enc.score
	var bandwidth := run.enc.bandwidth
	var best: Dictionary = {}
	var key: Array = []
	for o in all:
		var k: Array
		if policy == &"greedy":
			k = [o.total, -o.cost]
		elif o.total >= need:
			k = [1e12, -o.cost, -o.total]
		elif policy == &"planner":
			var follow := 0
			var follow_cost := 0
			var left: int = bandwidth - o.cost
			for p in all:
				if p.mask & o.mask == 0 and p.cost <= left and p.total > follow and p.total <= o.total:
					follow = p.total
					follow_cost = p.cost
			# Two executions that finish beat any rate.
			var finishes := 1.0 if o.total + follow >= need else 0.0
			k = [finishes * 1e9, float(o.total + follow) / float(o.cost + follow_cost), o.total]
		else:
			k = [float(o.total) / o.cost, o.total]
		if best.is_empty() or k > key:
			best = o
			key = k
	return best


## Keep the biggest protocol group and any pairs; throw out the weakest of the rest.
func discards_for(run: DsProtocolRun) -> Array:
	var hand := run.enc.hand
	var by_protocol := {}
	var by_value := {}
	for c in hand:
		by_protocol[c.suit] = by_protocol.get(c.suit, 0) + 1
		by_value[c.rank] = by_value.get(c.rank, 0) + 1
	var lead := -1
	for p in by_protocol:
		if lead < 0 or by_protocol[p] > by_protocol[lead]:
			lead = p
	var spare: Array = hand.filter(func(c): return c.suit != lead and by_value[c.rank] < 2)
	spare.sort_custom(func(a, b): return a.rank < b.rank)
	return spare.slice(0, run.enc.registers).map(func(c): return c.uid)


func fight(run: DsRun) -> void:
	var p := run as DsProtocolRun
	while p.enc != null and not p.over:
		var all := options(p)
		var pick := choose_play(p, all)
		var enc := p.enc
		var need: int = enc.target - enc.score
		if policy != &"greedy" and enc.discards > 0 and pick.total < need \
				and float(pick.total) / pick.cost * enc.bandwidth < need * 1.15:
			var toss := discards_for(p)
			if not toss.is_empty() and p.discard(toss) == "":
				continue
		var result := p.play(pick.cards.map(func(c): return c.uid))
		if result.get("outcome", &"") == &"win":
			log_wins.append([result.rep, result.sync])


func _card_for(run: DsRun, kind: StringName) -> int:
	var cards := run.deck.duplicate()
	cards.sort_custom(func(a, b): return a.rank < b.rank if a.rank != b.rank else a.uid < b.uid)
	if kind == &"remove":
		return cards[0].uid
	for i in range(cards.size() - 1, -1, -1):
		if kind == &"duplicate" or not DsProtocol.upgraded(cards[i]):
			return cards[i].uid
	return cards[0].uid


## Hardware first, then Daemons; a conversion makes a matching synced pair when it can.
func take(run: DsRun) -> void:
	var p := run as DsProtocolRun
	var o := run.offer
	if o.kind == &"market":
		for kind: StringName in [&"hardware", &"daemon", &"duplicate", &"upgrade"]:
			for i in o.options.size():
				var opt: Dictionary = o.options[i]
				if opt.kind != kind or run.choice_block(i) != "":
					continue
				if (kind == &"daemon" and run.daemons.size() >= DsBalance.SLOTS) or (kind == &"hardware" and p.hardware.size() >= DsBalance.HARDWARE_SLOTS):
					continue
				run.choose(i, _card_for(run, kind) if kind in [&"duplicate", &"upgrade"] else -1)
		run.close_offer()
		return
	for kind: StringName in [&"hardware", &"daemon", &"heal", &"duplicate", &"card", &"upgrade", &"suit", &"credits", &"remove", &"cool"]:
		for i in o.options.size():
			var opt: Dictionary = o.options[i]
			if opt.kind != kind or run.choice_block(i) != "":
				continue
			if kind == &"daemon" and run.daemons.size() >= DsBalance.SLOTS:
				continue
			if kind == &"hardware" and p.hardware.size() >= DsBalance.HARDWARE_SLOTS:
				continue
			if kind == &"card" and opt.value < 6:
				continue
			if kind == &"suit":
				var pick := _conversion(run)
				if not pick.is_empty() and run.choose(i, pick[0], pick[1]) == "":
					return
				continue
			var arg := -1
			if kind in [&"duplicate", &"upgrade", &"remove"]:
				arg = _card_for(run, kind)
			if run.choose(i, arg) == "":
				return
	run.close_offer()


## [uid, protocol] that turns the highest value held in two protocols into a synced pair.
func _conversion(run: DsRun) -> Array:
	var cards := run.deck.duplicate()
	cards.sort_custom(func(a, b): return a.rank > b.rank)
	for a in cards:
		for b in cards:
			if a.rank == b.rank and a.suit != b.suit:
				return [b.uid, a.suit]
	return []
