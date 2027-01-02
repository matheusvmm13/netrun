class_name DsRun
extends RefCounted
## One Dead Signal run. Every change to the game goes through a public method here.
## Actions return "" on success or the reason they are refused. `events` is drained by the view.

var seed_value: int
var map: DsMap
var player := 0
var trace := 0
var integrity := DsBalance.INTEGRITY
var credits := DsBalance.CREDITS
var deck: Array[CardInstance] = []
var daemons: Array[StringName] = []
var backdoors: Array[int] = [0]
var enc: DsEncounter
## Pending choice: {kind, node, title, options: Array}
var offer: Dictionary = {}
var over := false
var won := false
var end_reason := ""
var events: Array = []

var steps_moved := 0
var tunnel_charges := 0
var zero_day_armed := false
var sandbox_used := false
var trojan_used := false
var overflow := 0
var backlashed: Array[String] = []
var thresholds_hit: Array[int] = []
var pending_thresholds: Array[int] = []
var encounters_started := 0

var hunter_at := -1
var hunter_ticks := 0 # ticks since deployment
var hunter_charge := 0 # ticks banked toward the next step
var hunter_debt := 0 # ticks not yet resolved
var hunter_blocked := 0

var stats := {"hands": {}, "suits": [0, 0, 0, 0], "wins": 0, "losses": 0, "steps": 0, "hand_scores": []}

var _next_uid := 100
var _shuffle := Pcg32.new()


func _init(p_seed: int = 1) -> void:
	seed_value = p_seed
	map = DsMapGen.generate(p_seed)
	deck = _make_deck()
	_shuffle.seed_with(p_seed, 7)
	_arrive(0)


# ---------------------------------------------------------------- what DsProtocolRun replaces

func _make_deck() -> Array[CardInstance]:
	return DsCard.make_deck()


func def_of(kind: StringName) -> Dictionary:
	return DsBalance.ENCOUNTERS[kind]


func daemon_def(id: StringName) -> Dictionary:
	return DsDaemons.get_def(id)


func daemon_list() -> Array:
	return DsDaemons.LIST


func min_deck() -> int:
	return DsBalance.MIN_DECK


func card_label(c: CardInstance) -> String:
	return DsCard.name_of(c)


func _extra_block(_opt: Dictionary) -> String:
	return ""


func _extra_choose(_opt: Dictionary, _arg: int) -> String:
	return "Nothing to choose."


func _backlash_text() -> String:
	return "BACKLASH: +%s amp." % str(backlash_bonus())


func _rng(stream: int) -> Pcg32:
	var p := Pcg32.new()
	p.seed_with(seed_value, stream)
	return p


func _say(text: String, tone: StringName = &"info", extra: Dictionary = {}) -> void:
	var e := {"text": text, "tone": tone}
	e.merge(extra)
	events.append(e)


func drain() -> Array:
	var out := events
	events = []
	return out


func has(id: StringName) -> bool:
	return daemons.has(id)


func busy() -> bool:
	return over or enc != null or not offer.is_empty()


func deployed() -> bool:
	return hunter_at >= 0


# ---------------------------------------------------------------- discovery

func radius() -> int:
	return DsBalance.DISCOVERY_RADIUS + (DsBalance.RADAR_BONUS if has(&"radar") else 0)


func _see_around(id: int, r: int) -> int:
	var found := 0
	var at: Vector2i = map.nodes[id].pos
	for i in map.nodes.size():
		var n: Dictionary = map.nodes[i]
		var d: Vector2i = n.pos - at
		if not n.seen and not n.hidden and maxi(absi(d.x), absi(d.y)) <= r:
			n.seen = true
			found += 1
	for i in map.neighbors(id):
		if not map.nodes[i].seen:
			map.nodes[i].seen = true
			map.nodes[i].hidden = false
			found += 1
	map.nodes[id].seen = true
	return found


# ---------------------------------------------------------------- movement

## Trace cost of walking `count` steps from now (GHOST makes every 4th free).
func move_cost(count: int) -> int:
	var cost := 0
	for i in count:
		if not (has(&"ghost") and (steps_moved + i + 1) % DsBalance.GHOST_EVERY == 0):
			cost += DsBalance.COST_MOVE
	return cost


func route_to(to: int) -> Dictionary:
	if to == player:
		return {"ok": false, "reason": "You are here."}
	if to < 0 or not map.nodes[to].seen:
		return {"ok": false, "reason": "Not discovered yet."}
	var path := map.path(player, to, true, true)
	if path.is_empty():
		var why := "No open route. Security or a cut link is in the way."
		return {"ok": false, "reason": why}
	return {"ok": true, "path": path, "cost": move_cost(path.size())}


## One graph step onto a neighbour. Entering security or the Hunter starts a breach.
func step(to: int) -> String:
	if busy():
		return "Finish what you are doing first."
	if not map.has_link(player, to):
		return "No link to that location."
	var cost := move_cost(1)
	steps_moved += 1
	stats.steps += 1
	if has(&"tunnel") and steps_moved % DsBalance.TUNNEL_EVERY == 0:
		tunnel_charges += 1
		_say("TUNNEL: free LINK charge ready.", &"good")
	map.nodes[to].seen = true
	# The breach starts before its Trace is spent, so the target matches the one shown.
	if to == hunter_at:
		_begin_encounter(&"hunter", to)
		_spend(cost)
		return ""
	if map.blocks(to):
		var kind: StringName = &"ice" if map.nodes[to].type == &"ice" else (&"advanced" if map.nodes[to].data.get("advanced", false) else &"firewall")
		_begin_encounter(kind, to)
		_spend(cost)
		return ""
	player = to
	_arrive(to)
	_spend(cost)
	_settle()
	return ""


func _arrive(id: int) -> void:
	var n: Dictionary = map.nodes[id]
	var first: bool = not n.visited
	n.visited = true
	n.seen = true
	var found := _see_around(id, radius())
	if first and found > 0 and id != 0:
		_say("%d new signals in range." % found)
	match n.type:
		&"router", &"safehouse":
			if not backdoors.has(id):
				backdoors.append(id)
				_say("Backdoor planted here.", &"good")
		&"scanner":
			if not n.done:
				n.done = true
				var got := _reveal(id, DsBalance.SCAN_RADIUS + 2)
				_say("SCANNER swept the sector: %d hidden items." % got, &"good", {"fx": &"scan", "node": id})
	if not n.done and (n.type == &"cache" or n.type == &"vault" or n.type == &"workshop" or n.type == &"market" or n.type == &"safehouse"):
		open_site()


# ---------------------------------------------------------------- trace

func _spend(ticks: int) -> void:
	for i in ticks:
		if deployed():
			hunter_ticks += 1
			hunter_debt += 1
		elif trace < DsBalance.TRACE_BUDGET:
			trace += 1
			for pct in [25, 50, 75, 100]:
				if trace * 100 >= DsBalance.TRACE_BUDGET * pct and not thresholds_hit.has(pct):
					thresholds_hit.append(pct)
					pending_thresholds.append(pct)


## Resolve what Trace caused. Never runs in the middle of a breach.
func _settle() -> void:
	if over or enc != null:
		return
	while not pending_thresholds.is_empty():
		_threshold(pending_thresholds.pop_front())
	_move_hunter()


func _threshold(pct: int) -> void:
	match pct:
		25:
			_say("TRACE 25%%: monitoring up. Firewalls need +%d." % DsBalance.MONITOR_TARGET_BONUS, &"warn", {"fx": &"alert"})
		50:
			var spots: Array = []
			for i in map.nodes.size():
				var n: Dictionary = map.nodes[i]
				if n.type == &"relay" and not n.hidden and i != player and i != hunter_at and not map.has_link(player, i):
					spots.append(i)
			var rng := _rng(50)
			var made := 0
			while made < DsBalance.REINFORCEMENTS and not spots.is_empty():
				var id: int = spots.pop_at(rng.bounded(spots.size()))
				map.nodes[id].type = &"firewall"
				map.nodes[id].done = false
				made += 1
			_say("TRACE 50%%: %d new firewalls came online." % made, &"warn", {"fx": &"alert"})
		75:
			var rng := _rng(75)
			var keys: Array = map.edges.keys()
			keys.sort()
			var closed := 0
			while closed < DsBalance.LOCKDOWN_EDGES and not keys.is_empty():
				var k: String = keys.pop_at(rng.bounded(keys.size()))
				var e: Dictionary = map.edges[k]
				if e.cut or e.hidden or e.a == player or e.b == player or not _cut_keeps_whole(k):
					continue
				e.cut = true
				closed += 1
			_say("TRACE 75%%: LOCKDOWN. %d routes closed, LINK and CUT cost +1." % closed, &"bad", {"fx": &"alert"})
		100:
			_deploy_hunter()


# ---------------------------------------------------------------- hunter

func _deploy_hunter() -> void:
	var dist := map.distances(player)
	var best := -1
	var ids := dist.keys()
	ids.sort()
	for i in ids:
		if i != player and (best < 0 or dist[i] > dist[best]):
			best = i
	if best < 0:
		return
	hunter_at = best
	map.nodes[best].seen = true
	hunter_ticks = 0
	hunter_charge = 0
	hunter_debt = 0
	_say("TRACE COMPLETE. THE JUDGE is deployed.", &"bad", {"fx": &"hunter", "node": best})


func hunter_period() -> int:
	return DsBalance.PROXY_PERIOD if has(&"proxy") else DsBalance.HUNTER_PERIOD


## Where the Hunter steps next, or -1 when no route exists.
func hunter_next() -> int:
	if not deployed():
		return -1
	var path := map.path(hunter_at, player)
	return path[0] if not path.is_empty() else -1


## Player ticks until that step (after pursuit speeds up it can be every tick).
func hunter_eta() -> int:
	if hunter_ticks >= DsBalance.HUNTER_FAST_AFTER:
		return 1
	return maxi(1, hunter_period() - hunter_charge)


func hunter_speed_text() -> String:
	if hunter_ticks >= DsBalance.HUNTER_FRENZY_AFTER:
		return "2 steps / tick"
	if hunter_ticks >= DsBalance.HUNTER_FAST_AFTER:
		return "1 step / tick"
	return "1 step / %d ticks" % hunter_period()


func _move_hunter() -> void:
	if not deployed() or over:
		return
	while hunter_debt > 0 and enc == null and not over:
		hunter_debt -= 1
		var age := hunter_ticks - hunter_debt
		if hunter_next() < 0 and hunter_at != player:
			hunter_blocked += 1
			if hunter_blocked >= DsBalance.HUNTER_RECONNECT:
				_reconnect()
			else:
				_say("THE JUDGE is isolated. Reconnects in %d." % (DsBalance.HUNTER_RECONNECT - hunter_blocked), &"warn")
			continue
		var steps := 0
		if age > DsBalance.HUNTER_FRENZY_AFTER:
			steps = 2
		elif age > DsBalance.HUNTER_FAST_AFTER:
			steps = 1
		else:
			hunter_charge += 1
			if hunter_charge >= hunter_period():
				hunter_charge = 0
				steps = 1
		for i in steps:
			var next := hunter_next()
			if next < 0:
				break
			hunter_at = next
			map.nodes[next].seen = true
			if hunter_at == player:
				break
		if hunter_at == player:
			hunter_debt = 0
			_say("THE JUDGE found you.", &"bad", {"fx": &"alert"})
			_begin_encounter(&"hunter", player)


## Restore as few cut links as possible: the ones on the cheapest way back to the player.
func _reconnect() -> void:
	hunter_blocked = 0
	var keys := map.edges.keys()
	keys.sort()
	var cost := {hunter_at: 0} # cut links that must be rebuilt to get there
	var via := {}
	var todo: Array[int] = [hunter_at]
	while not todo.is_empty():
		var at: int = todo.pop_front()
		for k in keys:
			var e: Dictionary = map.edges[k]
			if e.hidden or (e.a != at and e.b != at):
				continue
			var next: int = e.b if e.a == at else e.a
			var total: int = cost[at] + int(e.cut)
			if cost.has(next) and cost[next] <= total:
				continue
			cost[next] = total
			via[next] = k
			if e.cut:
				todo.push_back(next)
			else:
				todo.push_front(next)
	var step := player
	while step != hunter_at and via.has(step):
		var e: Dictionary = map.edges[via[step]]
		e.cut = false
		step = e.b if e.a == step else e.a
	_say("THE JUDGE rebuilt a link.", &"bad", {"fx": &"alert"})


# ---------------------------------------------------------------- hacking

func at_router() -> bool:
	return map.nodes[player].type == &"router"


func _local(id: int) -> bool:
	var d: Vector2i = map.nodes[id].cell - map.nodes[player].cell
	return maxi(absi(d.x), absi(d.y)) <= DsBalance.LOCAL_REACH


func _surcharge() -> int:
	return DsBalance.LOCKDOWN_SURCHARGE if thresholds_hit.has(75) else 0


func link_cost() -> int:
	return 0 if tunnel_charges > 0 else DsBalance.COST_LINK + _surcharge()


func cut_cost() -> int:
	return DsBalance.COST_CUT + _surcharge()


func command_block(cmd: StringName) -> String:
	if busy():
		return "Not now."
	match cmd:
		&"link":
			if not at_router() and tunnel_charges == 0:
				return "LINK needs a Router (or a TUNNEL charge)."
		&"cut":
			if not at_router():
				return "CUT needs a Router."
		&"scan":
			if _hidden_in_range(player, DsBalance.SCAN_RADIUS) == 0:
				return "Nothing hidden within scan range."
		&"backdoor":
			if not backdoors.has(player):
				return "Stand on a Backdoor (entry, Router, Safehouse)."
			if backdoors.size() < 2:
				return "No second Backdoor planted yet."
	return ""


func link_check(a: int, b: int) -> String:
	var why := command_block(&"link")
	if why != "":
		return why
	if not map.nodes[a].seen or not map.nodes[b].seen:
		return "Both ends must be discovered."
	if map.has_link(a, b):
		return "Already linked."
	if not map.linkable(a, b):
		return "Too far, not aligned, or another node is in the way."
	if tunnel_charges == 0 and not (_local(a) and _local(b)):
		return "Outside this Router's reach."
	return ""


func link(a: int, b: int) -> String:
	var why := link_check(a, b)
	if why != "":
		return why
	var cost := link_cost()
	var k := DsMap.key(a, b)
	if map.edges.has(k):
		map.edges[k].cut = false
		map.edges[k].hidden = false
	else:
		map.add_edge(a, b, false, false)
	if tunnel_charges > 0:
		tunnel_charges -= 1
	for i in [a, b]:
		map.nodes[i].hidden = false
	hunter_blocked = 0
	_say("Link created.", &"good", {"fx": &"link", "a": a, "b": b})
	_spend(cost)
	_settle()
	return ""


## Would cutting leave every location still reachable? An isolated Hunter is allowed.
func _cut_keeps_whole(k: String) -> bool:
	var e: Dictionary = map.edges[k]
	var before := map.distances(player)
	e.cut = true
	var after := map.distances(player)
	e.cut = false
	var lost: Array = []
	for i in before:
		if not after.has(i):
			lost.append(i)
	return lost.is_empty() or (deployed() and lost.has(hunter_at))


func cut_check(a: int, b: int) -> String:
	var why := command_block(&"cut")
	if why != "":
		return why
	if not map.has_link(a, b):
		return "There is no link there."
	if not (_local(a) and _local(b)):
		return "Outside this Router's reach."
	if not _cut_keeps_whole(DsMap.key(a, b)):
		return "Refused: it would strand part of the network."
	return ""


func cut(a: int, b: int) -> String:
	var why := cut_check(a, b)
	if why != "":
		return why
	var cost := cut_cost()
	var k := DsMap.key(a, b)
	map.edges[k].cut = true
	_say("Link destroyed.", &"warn", {"fx": &"cut", "a": a, "b": b})
	if map.edges[k].original and not backlashed.has(k):
		backlashed.append(k)
		if has(&"backlash"):
			_say(_backlash_text(), &"good")
	_spend(cost)
	_settle()
	return ""


func backlash_bonus() -> float:
	return minf(DsBalance.BACKLASH_CAP, backlashed.size() * DsBalance.BACKLASH_STEP)


func _hidden_in_range(id: int, r: int) -> int:
	var at: Vector2i = map.nodes[id].pos
	var near := func(i: int) -> bool:
		var d: Vector2i = map.nodes[i].pos - at
		return maxi(absi(d.x), absi(d.y)) <= r
	var found := 0
	for i in map.nodes.size():
		if not map.nodes[i].seen and near.call(i):
			found += 1
	for k in map.edges:
		var e: Dictionary = map.edges[k]
		if e.hidden and not e.cut and (near.call(e.a) or near.call(e.b)):
			found += 1
	return found


func _reveal(id: int, r: int) -> int:
	var found := _hidden_in_range(id, r)
	var at: Vector2i = map.nodes[id].pos
	for k in map.edges:
		var e: Dictionary = map.edges[k]
		if not e.hidden:
			continue
		for end in [e.a, e.b]:
			var d: Vector2i = map.nodes[end].pos - at
			if maxi(absi(d.x), absi(d.y)) <= r:
				e.hidden = false
				for j in [e.a, e.b]:
					map.nodes[j].seen = true
					map.nodes[j].hidden = false
				break
	for i in map.nodes.size():
		var d: Vector2i = map.nodes[i].pos - at
		if maxi(absi(d.x), absi(d.y)) <= r:
			map.nodes[i].seen = true
			map.nodes[i].hidden = false
	return found


func scan() -> String:
	var why := command_block(&"scan")
	if why != "":
		return why
	var got := _reveal(player, DsBalance.SCAN_RADIUS)
	_say("SCAN revealed %d hidden items." % got, &"good", {"fx": &"scan", "node": player})
	_spend(DsBalance.COST_SCAN)
	_settle()
	return ""


func backdoor_check(to: int) -> String:
	var why := command_block(&"backdoor")
	if why != "":
		return why
	if to == player or not backdoors.has(to):
		return "Not a planted Backdoor."
	return ""


func backdoor(to: int) -> String:
	var why := backdoor_check(to)
	if why != "":
		return why
	_spend(DsBalance.COST_BACKDOOR)
	zero_day_armed = true
	if to == hunter_at:
		_begin_encounter(&"hunter", to)
		return ""
	player = to
	_say("Jumped through the Backdoor.", &"good", {"fx": &"jump", "node": to})
	_arrive(to)
	_settle()
	return ""


# ---------------------------------------------------------------- sites and rewards

func unowned(rarity: StringName = &"") -> Array[StringName]:
	var out: Array[StringName] = []
	for d in daemon_list():
		if not daemons.has(d[0]) and (rarity == &"" or d[2] == rarity):
			out.append(d[0])
	return out


func _draw_daemons(rng: Pcg32, count: int, rarity: StringName = &"") -> Array[StringName]:
	var pool := unowned(rarity)
	var out: Array[StringName] = []
	while out.size() < count and not pool.is_empty():
		out.append(pool.pop_at(rng.bounded(pool.size())))
	return out


func _cache_options(node: int) -> Array:
	var rng := _rng(5000 + node)
	var options: Array = []
	for id in _draw_daemons(rng, 1 if rng.bounded(3) > 0 else 2):
		options.append({"kind": &"daemon", "id": id})
	var others: Array = [{"kind": &"credits", "amount": 4 + rng.bounded(3)}, {"kind": &"upgrade"}, {"kind": &"remove"}, {"kind": &"suit"}]
	while options.size() < 3:
		options.append(others.pop_at(rng.bounded(others.size())))
	return options


## (Re)open the panel of the site you stand on.
func open_site() -> String:
	if busy():
		return "Not now."
	var n: Dictionary = map.nodes[player]
	if n.done:
		return "Already used."
	var rng := _rng(5000 + player)
	match n.type:
		&"cache":
			if not n.data.has("options"):
				n.data.options = _cache_options(player)
			offer = {"kind": &"cache", "node": player, "title": "DATA CACHE", "options": n.data.options}
		&"vault":
			if not n.data.has("options"):
				var opts: Array = []
				for id in _draw_daemons(rng, 2, &"rare"):
					opts.append({"kind": &"daemon", "id": id, "bonus": DsBalance.VAULT_CREDITS})
				opts.append({"kind": &"credits", "amount": DsBalance.VAULT_CREDITS * 2})
				n.data.options = opts
			offer = {"kind": &"vault", "node": player, "title": "VAULT", "options": n.data.options}
		&"workshop":
			offer = {"kind": &"workshop", "node": player, "title": "WORKSHOP",
				"options": [{"kind": &"upgrade"}, {"kind": &"remove"}, {"kind": &"duplicate"}]}
		&"safehouse":
			offer = {"kind": &"safehouse", "node": player, "title": "SAFEHOUSE",
				"options": [{"kind": &"heal", "amount": DsBalance.SAFEHOUSE_HEAL}, {"kind": &"cool", "amount": DsBalance.SAFEHOUSE_TRACE}]}
		&"market":
			if not n.data.has("options"):
				var opts: Array = []
				for id in _draw_daemons(rng, 2, &"common") + _draw_daemons(rng, 1, &"rare"):
					opts.append({"kind": &"daemon", "id": id, "price": DsDaemons.price(id), "sold": false})
				opts.append({"kind": &"remove", "price": DsBalance.PRICE_REMOVE, "sold": false})
				opts.append({"kind": &"duplicate", "price": DsBalance.PRICE_DUPLICATE, "sold": false})
				opts.append({"kind": &"suit", "price": DsBalance.PRICE_SUIT, "sold": false})
				n.data.options = opts
			offer = {"kind": &"market", "node": player, "title": "BLACK MARKET", "options": n.data.options}
		_:
			return "Nothing to use here."
	return ""


func close_offer() -> void:
	offer = {}
	_settle()


func card_by_uid(uid: int) -> CardInstance:
	for c in deck:
		if c.uid == uid:
			return c
	return null


func choice_block(index: int) -> String:
	if offer.is_empty() or index < 0 or index >= offer.options.size():
		return "Nothing to choose."
	var opt: Dictionary = offer.options[index]
	if opt.get("sold", false):
		return "Sold out."
	if opt.has("price") and credits < opt.price:
		return "Needs %d credits." % opt.price
	if opt.kind == &"daemon" and daemons.has(opt.id):
		return "Already installed."
	if opt.kind == &"remove" and deck.size() <= min_deck():
		return "The deck cannot get smaller."
	if opt.kind == &"heal" and integrity >= DsBalance.INTEGRITY:
		return "Integrity is full."
	if opt.kind == &"cool" and deployed():
		return "Too late: the Hunter is out."
	return _extra_block(opt)


## `arg` is a card uid (card operations) or the slot to replace (daemons with full slots).
func choose(index: int, arg := -1, suit := -1) -> String:
	var why := choice_block(index)
	if why != "":
		return why
	var opt: Dictionary = offer.options[index]
	match opt.kind:
		&"daemon":
			if daemons.size() >= DsBalance.SLOTS:
				if arg < 0 or arg >= daemons.size():
					return "All slots full: pick one to replace."
				daemons[arg] = opt.id
			else:
				daemons.append(opt.id)
			credits += int(opt.get("bonus", 0))
			_say("%s installed." % daemon_def(opt.id).name, &"good", {"fx": &"install", "id": opt.id})
		&"credits":
			credits += opt.amount
			_say("+%d credits." % opt.amount, &"good")
		&"upgrade", &"remove", &"duplicate", &"suit":
			var card := card_by_uid(arg)
			if card == null:
				return "Pick a card."
			if opt.kind == &"upgrade":
				if DsCard.boosted(card):
					return "That card is already upgraded."
				card.effect_id = &"boost"
			elif opt.kind == &"remove":
				deck.erase(card)
			elif opt.kind == &"duplicate":
				_next_uid += 1
				deck.append(DsCard.copy_of(card, _next_uid))
			else:
				if suit < 0 or suit > 3 or suit == card.suit:
					return "Pick a different suit."
				card.suit = suit
			_say("Deck modified.", &"good")
		&"heal":
			integrity = mini(DsBalance.INTEGRITY, integrity + opt.amount)
			_say("Integrity restored.", &"good")
		&"cool":
			trace = maxi(0, trace - int(opt.amount))
			_say("Trace reduced by %d." % opt.amount, &"good")
		_:
			var refused := _extra_choose(opt, arg)
			if refused != "":
				return refused
	if offer.kind == &"market":
		credits -= opt.price
		opt.sold = true
		return ""
	if offer.kind != &"spoils":
		map.nodes[offer.node].done = true
	offer = {}
	_settle()
	return ""


# ---------------------------------------------------------------- breach

func target_for(kind: StringName) -> int:
	var target: int = DsBalance.ENCOUNTERS[kind].target
	if thresholds_hit.has(25) and (kind == &"firewall" or kind == &"advanced"):
		target += DsBalance.MONITOR_TARGET_BONUS
	return target


func encounter_info(node: int) -> Dictionary:
	var n: Dictionary = map.nodes[node]
	var kind: StringName = &"ice" if n.type == &"ice" else (&"advanced" if n.data.get("advanced", false) else &"firewall")
	if node == hunter_at:
		kind = &"hunter"
	var def: Dictionary = DsBalance.ENCOUNTERS[kind]
	return {"kind": kind, "name": def.name, "target": target_for(kind), "hands": def.hands,
		"discards": def.discards, "credits": def.credits, "damage": def.damage,
		"vuln": -1 if kind == &"hunter" else n.vuln}


func _begin_encounter(kind: StringName, node: int) -> void:
	offer = {}
	var def: Dictionary = DsBalance.ENCOUNTERS[kind]
	encounters_started += 1
	enc = DsEncounter.new()
	enc.kind = kind
	enc.node = node
	enc.origin = player
	enc.label = def.name
	enc.target = target_for(kind)
	enc.hands = def.hands
	enc.discards = def.discards
	enc.vuln = -1 if kind == &"hunter" else map.nodes[node].vuln
	enc.carried = mini(overflow, enc.target - 1)
	enc.score = enc.carried
	overflow = 0
	enc.draw.assign(deck)
	for i in range(enc.draw.size() - 1, 0, -1):
		var j := _shuffle.bounded(i + 1)
		var tmp := enc.draw[i]
		enc.draw[i] = enc.draw[j]
		enc.draw[j] = tmp
	enc.refill()
	_say("BREACH: %s" % enc.label, &"warn", {"fx": &"breach"})


func score_context() -> Dictionary:
	return {
		"daemons": daemons, "vuln": enc.vuln if enc else -1,
		"missing": DsBalance.INTEGRITY - integrity, "backlash": backlash_bonus(),
		"zero_day": zero_day_armed,
		"used_combos": enc.used_combos if enc and enc.kind == &"hunter" else [],
	}


func play_block(uids: Array) -> String:
	if enc == null or over:
		return "No breach running."
	if enc.hands <= 0:
		return "No hands left."
	if uids.is_empty():
		return "Select 1 to 5 cards."
	if uids.size() > DsBalance.MAX_SELECT:
		return "At most 5 cards."
	if enc.pick(uids).size() != uids.size():
		return "Those cards are not in your hand."
	return ""


## The score the hand would get right now. Pure.
func preview(uids: Array) -> Dictionary:
	if enc == null or uids.is_empty():
		return {}
	var cards := enc.pick(uids)
	if cards.is_empty():
		return {}
	var out := DsScoring.score(cards, score_context())
	out["cards"] = cards
	return out


func play(uids: Array) -> Dictionary:
	if play_block(uids) != "":
		return {}
	var result := preview(uids)
	var cards: Array = result.cards
	enc.score += result.total
	enc.hands -= 1
	enc.hands_played += 1
	enc.used_combos.append(result.combo)
	zero_day_armed = false
	stats.hands[result.combo] = stats.hands.get(result.combo, 0) + 1
	stats.hand_scores.append(result.total)
	for i in result.scoring:
		stats.suits[cards[i].suit] += 1
	for c: CardInstance in cards:
		enc.hand.erase(c)
	_spend(DsBalance.COST_HAND)
	result["score_after"] = enc.score
	result["target"] = enc.target
	if enc.score >= enc.target:
		result["outcome"] = &"win"
		_win(result)
	elif enc.hands <= 0:
		result["outcome"] = &"loss"
		_lose()
	else:
		enc.refill()
		if enc.hand.is_empty():
			result["outcome"] = &"loss"
			_lose()
		else:
			result["outcome"] = &"continue"
	return result


func discard(uids: Array) -> String:
	if enc == null or over:
		return "No breach running."
	if enc.discards <= 0:
		return "No discards left."
	if uids.is_empty() or uids.size() > DsBalance.MAX_SELECT:
		return "Select 1 to 5 cards."
	var cards := enc.pick(uids)
	if cards.size() != uids.size():
		return "Those cards are not in your hand."
	if enc.draw.is_empty():
		return "The deck is empty."
	for c in cards:
		enc.hand.erase(c)
	enc.discards -= 1
	enc.refill()
	return ""


func _lose() -> void:
	var done := enc
	enc = null
	stats.losses += 1
	if done.kind == &"hunter":
		_finish(false, "THE JUDGE closed your session.")
		return
	var damage: int = def_of(done.kind).damage
	if has(&"sandbox") and not sandbox_used and done.kind != &"ice":
		sandbox_used = true
		damage = 0
		_say("SANDBOX absorbed the failure.", &"good")
	integrity = maxi(0, integrity - damage)
	_say("Breach failed. -%d integrity. The security stays active." % damage, &"bad", {"fx": &"fail"})
	if integrity <= 0:
		_finish(false, "Integrity reached zero.")
		return
	_settle()


func _win(result: Dictionary) -> void:
	var done := enc
	enc = null
	stats.wins += 1
	if done.kind == &"hunter":
		_finish(true, "THE JUDGE is offline. AURUM is breached.")
		return
	var n: Dictionary = map.nodes[done.node]
	n.done = true
	player = done.node
	var reward: int = def_of(done.kind).credits
	credits += reward
	_say("Breach complete. +%d credits." % reward, &"good", {"fx": &"win", "node": done.node})
	_win_effects(done, result)
	_arrive(player)
	if done.kind == &"ice":
		offer = {"kind": &"spoils", "node": done.node, "title": "ICE SPOILS", "options": _spoils(_rng(9000 + done.node))}
	_settle()


func _spoils(rng: Pcg32) -> Array:
	var opts: Array = []
	for id in _draw_daemons(rng, 2, &"rare"):
		opts.append({"kind": &"daemon", "id": id})
	opts.append({"kind": &"upgrade" if rng.bounded(2) == 0 else &"duplicate"})
	return opts


func _win_effects(done: DsEncounter, result: Dictionary) -> void:
	if has(&"overflow"):
		overflow = mini(DsBalance.OVERFLOW_CAP, int((done.score - done.target) * DsBalance.OVERFLOW_RATE))
		if overflow > 0:
			_say("OVERFLOW stored %d." % overflow, &"good")
	var combo: int = result.combo
	if has(&"worm") and (combo == Combos.STRAIGHT or combo == Combos.STRAIGHT_FLUSH):
		_worm()
	if has(&"trojan") and not trojan_used and (combo == Combos.FLUSH or combo == Combos.STRAIGHT_FLUSH):
		_trojan()
	if has(&"protocol") and not deployed():
		var clubs := 0
		for i in result.scoring:
			if result.cards[i].suit == CardInstance.CLUBS:
				clubs += 1
		if clubs >= DsBalance.PROTOCOL_CLUBS:
			trace = maxi(0, trace - DsBalance.PROTOCOL_REFUND)
			_say("GHOST PROTOCOL refunded %d Trace." % DsBalance.PROTOCOL_REFUND, &"good")


func _worm() -> void:
	var dist := map.distances(player)
	var keys := map.edges.keys()
	keys.sort()
	var best := ""
	var best_d := 999
	for k in keys:
		var e: Dictionary = map.edges[k]
		var d: int = mini(dist.get(e.a, 999), dist.get(e.b, 999))
		if e.hidden and not e.cut and d < best_d:
			best = k
			best_d = d
	if best == "":
		return
	var e: Dictionary = map.edges[best]
	e.hidden = false
	for i in [e.a, e.b]:
		map.nodes[i].seen = true
		map.nodes[i].hidden = false
	_say("WORM exposed a hidden link.", &"good", {"fx": &"link", "a": e.a, "b": e.b})


func _trojan() -> void:
	var dist := map.distances(player)
	var best := -1
	var ids := dist.keys()
	ids.sort()
	for i in ids:
		if map.nodes[i].type == &"relay" and i != player and (best < 0 or dist[i] < dist[best]):
			best = i
	if best < 0:
		return
	trojan_used = true
	map.nodes[best].type = &"cache"
	map.nodes[best].done = false
	map.nodes[best].seen = true
	_say("TROJAN planted a cache nearby.", &"good", {"fx": &"scan", "node": best})


func _finish(victory: bool, reason: String) -> void:
	over = true
	won = victory
	end_reason = reason
	enc = null
	offer = {}
	_say(reason, &"good" if victory else &"bad", {"fx": &"end"})


# ---------------------------------------------------------------- developer menu

func debug_reveal() -> void:
	for n in map.nodes:
		n.seen = true
		n.hidden = false
	for k in map.edges:
		map.edges[k].hidden = false


func debug_trace(ticks: int) -> void:
	_spend(ticks)
	_settle()


## Start a breach against the nearest active security.
func debug_encounter() -> String:
	if busy():
		return "Not now."
	var dist := map.distances(player)
	var best := -1
	for i in dist:
		if map.blocks(i) and (best < 0 or dist[i] < dist[best]):
			best = i
	if best < 0:
		return "No security left."
	var kind: StringName = encounter_info(best).kind
	_begin_encounter(kind, best)
	return ""


func debug_components() -> String:
	var open := map.distances(player, true).size()
	var full := map.distances(player).size()
	var cut := 0
	var hidden := 0
	for k in map.edges:
		cut += 1 if map.edges[k].cut else 0
		hidden += 1 if map.edges[k].hidden else 0
	return "%d/%d reachable (%d without a fight), %d cut, %d hidden" % [full, map.nodes.size(), open, cut, hidden]
