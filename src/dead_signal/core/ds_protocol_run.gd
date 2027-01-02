class_name DsProtocolRun
extends DsRun
## A run that fights with Protocol Combat. The network, Trace, the Hunter and hacking are DsRun's.

const HARDWARE := {
	&"bus": {"name": "EXPANSION BUS", "text": "+1 execution register (up to 5).", "icon": "bus"},
	&"memory": {"name": "MEMORY CHIP", "text": "+1 card in hand.", "icon": "memory"},
	&"battery": {"name": "BATTERY PACK", "text": "+2 bandwidth in every breach.", "icon": "battery"},
}

var rules: DsRules
var hardware: Array[StringName] = []
var lab := false ## A Combat Lab practice breach: no network around it matters


func _init(p_seed: int = 1, p_rules: DsRules = null) -> void:
	rules = p_rules if p_rules != null else DsRules.preset()
	super(p_seed)
	stats.merge({"executions": 0, "bandwidth": 0, "discards": 0, "rep": 0, "sync": 0, "stacked": 0, "sizes": [0, 0, 0, 0, 0, 0]})


func _make_deck() -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	var uid := 1
	for protocol in rules.protocols:
		for value in range(1, rules.values + 1):
			out.append(CardInstance.make(uid, value, protocol))
			uid += 1
	return out


func def_of(kind: StringName) -> Dictionary:
	return DsBalance.PROTOCOL_ENCOUNTERS[kind]


func daemon_def(id: StringName) -> Dictionary:
	return DsDaemons.get_def(id, true)


func daemon_list() -> Array:
	return DsDaemons.PROTOCOL.filter(func(d): return not rules.daemons_off.has(d[0]))


func min_deck() -> int:
	return mini(DsBalance.PROTOCOL_MIN_DECK, rules.values * rules.protocols)


func card_label(c: CardInstance) -> String:
	return DsProtocol.card_name(c)


func backlash_bonus() -> float:
	return minf(DsBalance.PROTOCOL_BACKLASH_CAP, backlashed.size())


func _backlash_text() -> String:
	return "BACKLASH: +%d POWER." % int(backlash_bonus())


# ---------------------------------------------------------------- equipment

func hand_size() -> int:
	return rules.hand_size + int(hardware.has(&"memory"))


func registers() -> int:
	return mini(DsBalance.MAX_REGISTERS, rules.registers + int(hardware.has(&"bus")))


func bandwidth_for(kind: StringName) -> int:
	return rules.bandwidth + int(def_of(kind).bandwidth) + (2 if hardware.has(&"battery") else 0)


# ---------------------------------------------------------------- enemies

func target_for(kind: StringName) -> int:
	var target := float(def_of(kind).target) * rules.target_scale() * float(rules.kind_scale.get(kind, 1.0))
	if thresholds_hit.has(25) and (kind == &"firewall" or kind == &"advanced"):
		target *= 1.0 + DsBalance.MONITOR_SCALE
	return int(roundf(target / 5.0)) * 5


func kind_at(node: int) -> StringName:
	if node == hunter_at:
		return &"hunter"
	var n: Dictionary = map.nodes[node]
	return &"ice" if n.type == &"ice" else (&"advanced" if n.data.get("advanced", false) else &"firewall")


## The one restriction of this security, fixed by the seed so Netspace can show it early.
func modifier_for(node: int, kind: StringName) -> StringName:
	if not rules.modifiers_on:
		return &""
	var pool: Array[StringName] = []
	if kind == &"advanced":
		pool = DsBalance.ADVANCED_MODIFIERS
	elif kind == &"ice":
		pool = DsBalance.ICE_MODIFIERS
	if pool.is_empty():
		return &""
	return pool[_rng(7000 + node).bounded(pool.size())]


func vuln_for(node: int, kind: StringName) -> int:
	if kind == &"hunter" or rules.vuln_bonus <= 0:
		return -1
	var v: int = map.nodes[node].vuln
	return -1 if v < 0 else v % rules.protocols


func encounter_info(node: int) -> Dictionary:
	var kind := kind_at(node)
	var def := def_of(kind)
	var modifier := modifier_for(node, kind)
	return {"kind": kind, "name": def.name, "target": target_for(kind), "bandwidth": bandwidth_for(kind),
		"discards": rules.discards + int(def.discards), "credits": def.credits, "damage": def.damage,
		"vuln": vuln_for(node, kind), "modifier": modifier, "registers": _registers_against(modifier)}


func _registers_against(modifier: StringName) -> int:
	return mini(3, registers()) if modifier == &"compressor" else registers()


# ---------------------------------------------------------------- breach

func _begin_encounter(kind: StringName, node: int) -> void:
	offer = {}
	var def := def_of(kind)
	encounters_started += 1
	enc = DsEncounter.new()
	enc.kind = kind
	enc.node = node
	enc.origin = player
	enc.label = def.name
	enc.target = target_for(kind)
	enc.max_bandwidth = bandwidth_for(kind)
	enc.bandwidth = enc.max_bandwidth
	enc.discards = rules.discards + int(def.discards)
	enc.modifier = modifier_for(node, kind)
	enc.registers = _registers_against(enc.modifier)
	enc.hand_size = hand_size()
	enc.vuln = vuln_for(node, kind)
	enc.carried = mini(overflow, enc.target - 1)
	enc.score = enc.carried
	overflow = 0
	enc.draw.assign(deck)
	_shuffle_cards(enc.draw)
	_refill()
	_say("BREACH: %s" % enc.label, &"warn", {"fx": &"breach"})


func _shuffle_cards(cards: Array[CardInstance]) -> void:
	for i in range(cards.size() - 1, 0, -1):
		var j := _shuffle.bounded(i + 1)
		var tmp := cards[i]
		cards[i] = cards[j]
		cards[j] = tmp


## Draw up to the hand size, reshuffling the discard pile when the draw pile runs out.
func _refill() -> void:
	while enc.hand.size() < enc.hand_size:
		if enc.draw.is_empty():
			if enc.discard_pile.is_empty():
				return
			enc.draw.assign(enc.discard_pile)
			enc.discard_pile.clear()
			_shuffle_cards(enc.draw)
		enc.hand.append(enc.draw.pop_back())


## Cards in the order they were selected: register 01 first.
func picked(uids: Array) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for uid in uids:
		for c in enc.hand:
			if c.uid == uid and not out.has(c):
				out.append(c)
	return out


func score_context() -> Dictionary:
	return {
		"sync": rules.sync, "daemons": daemons, "vuln": enc.vuln if enc else -1, "vuln_bonus": rules.vuln_bonus,
		"blacklist": enc.blacklist if enc else [], "modifier": enc.modifier if enc else &"",
		"zero_day": zero_day_armed, "backlash": backlashed.size(), "wild_one": rules.wild_one,
		"bandwidth": enc.bandwidth if enc else 0, "remaining": enc.target - enc.score if enc else 0,
	}


func play_block(uids: Array) -> String:
	if enc == null or over:
		return "No breach running."
	if uids.is_empty():
		return "Select 1 to %d cards." % enc.registers
	if uids.size() > enc.registers:
		return "Only %d registers." % enc.registers
	if picked(uids).size() != uids.size():
		return "Those cards are not in your hand."
	if uids.size() > enc.bandwidth:
		return "Not enough bandwidth."
	return ""


## What the selection would do right now. Pure.
func preview(uids: Array) -> Dictionary:
	if enc == null or uids.is_empty():
		return {}
	var cards := picked(uids)
	if cards.is_empty():
		return {}
	var out := DsProtocol.score(cards, score_context())
	out["cards"] = cards
	return out


func play(uids: Array) -> Dictionary:
	if play_block(uids) != "":
		return {}
	var result := preview(uids)
	var cards: Array = result.cards
	enc.score += result.total
	enc.bandwidth -= cards.size()
	enc.hands_played += 1
	zero_day_armed = false
	stats.executions += 1
	stats.bandwidth += cards.size()
	stats.sizes[cards.size()] += 1
	stats.rep += int(result.rep > 1)
	stats.sync += int(result.sync > 1)
	stats.stacked += int(result.rep > 1 and result.sync > 1)
	stats.hand_scores.append(result.total)
	for c: CardInstance in cards:
		stats.suits[c.suit] += 1
		enc.hand.erase(c)
		enc.discard_pile.append(c)
	if enc.kind == &"hunter":
		enc.blacklist = []
		for v in result.values:
			if not enc.blacklist.has(v):
				enc.blacklist.append(v)
		enc.blacklist.sort()
	_spend(DsBalance.COST_HAND)
	result["score_after"] = enc.score
	result["target"] = enc.target
	if enc.score >= enc.target:
		result["outcome"] = &"win"
		_win(result)
		return result
	if enc.bandwidth > 0:
		_refill()
	if enc.bandwidth <= 0 or enc.hand.is_empty():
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
	if uids.is_empty() or uids.size() > enc.registers:
		return "Select 1 to %d cards." % enc.registers
	var cards := picked(uids)
	if cards.size() != uids.size():
		return "Those cards are not in your hand."
	if enc.draw.is_empty() and enc.discard_pile.is_empty():
		return "Nothing left to draw."
	for c in cards:
		enc.hand.erase(c)
	enc.discards -= 1
	stats.discards += 1
	# Draw before the thrown cards reach the pile, so they only return once the draw pile is empty.
	var short := enc.hand_size - enc.hand.size() - enc.draw.size() - enc.discard_pile.size()
	if short > 0:
		enc.discard_pile.append_array(cards)
		_refill()
	else:
		_refill()
		enc.discard_pile.append_array(cards)
	return ""


# ---------------------------------------------------------------- after a win

func _win_effects(done: DsEncounter, result: Dictionary) -> void:
	if has(&"overflow"):
		overflow = mini(DsBalance.PROTOCOL_OVERFLOW_CAP, int((done.score - done.target) * DsBalance.OVERFLOW_RATE))
		if overflow > 0:
			_say("OVERFLOW stored %d." % overflow, &"good")
	var synced: bool = result.base_sync > 1
	var lead: int = result.protocols[0]
	if has(&"worm") and result.base_rep > 1:
		_worm()
	if has(&"trojan") and not trojan_used and synced:
		_trojan()
	if has(&"protocol") and not deployed() and synced and lead == DsProtocol.GHOST:
		trace = maxi(0, trace - DsBalance.PROTOCOL_REFUND)
		_say("GHOST PROTOCOL refunded %d Trace." % DsBalance.PROTOCOL_REFUND, &"good")
	if has(&"dividend") and synced and lead == DsProtocol.CACHE:
		credits += DsBalance.DIVIDEND_CREDITS
		_say("DIVIDEND: +%d credits." % DsBalance.DIVIDEND_CREDITS, &"good")


# ---------------------------------------------------------------- sites and rewards

func _card_offer(rng: Pcg32) -> Dictionary:
	return {"kind": &"card", "value": 1 + rng.bounded(rules.values), "protocol": rng.bounded(rules.protocols),
		"boost": rng.bounded(3) == 0}


func _hardware_offer(rng: Pcg32) -> Dictionary:
	var pool: Array = HARDWARE.keys().filter(func(id): return not hardware.has(id))
	if pool.is_empty():
		return {}
	return {"kind": &"hardware", "id": pool[rng.bounded(pool.size())]}


func _cache_options(node: int) -> Array:
	var rng := _rng(5000 + node)
	var options: Array = []
	for id in _draw_daemons(rng, 1 if rng.bounded(3) > 0 else 2):
		options.append({"kind": &"daemon", "id": id})
	var others: Array = [{"kind": &"credits", "amount": 4 + rng.bounded(3)}, _card_offer(rng),
		{"kind": &"upgrade"}, {"kind": &"remove"}, {"kind": &"suit"}]
	while options.size() < 3:
		options.append(others.pop_at(rng.bounded(others.size())))
	return options


func open_site() -> String:
	# Vaults and markets also stock hardware; everything else is the shared panel.
	var n: Dictionary = map.nodes[player]
	var fresh: bool = not n.data.has("options")
	var why := super()
	if why != "":
		return why
	if n.type == &"workshop":
		offer.options.append({"kind": &"suit"})
		return ""
	if not fresh:
		return ""
	var rng := _rng(5600 + player)
	var extra := _hardware_offer(rng)
	match n.type:
		&"vault":
			if not extra.is_empty():
				offer.options[offer.options.size() - 1] = extra
		&"market":
			offer.options.append({"kind": &"upgrade", "price": DsBalance.PRICE_UPGRADE, "sold": false})
			if not extra.is_empty():
				extra.merge({"price": DsBalance.PRICE_HARDWARE, "sold": false})
				offer.options.append(extra)
	return ""


func _spoils(rng: Pcg32) -> Array:
	var opts: Array = []
	for id in _draw_daemons(rng, 2, &"rare"):
		opts.append({"kind": &"daemon", "id": id})
	var extra := _hardware_offer(rng)
	opts.append(extra if not extra.is_empty() else {"kind": &"upgrade" if rng.bounded(2) == 0 else &"duplicate"})
	return opts


func _extra_block(opt: Dictionary) -> String:
	if opt.kind == &"hardware" and hardware.has(opt.id):
		return "Already fitted."
	return ""


## `arg` is the hardware slot to replace when both are full.
func _extra_choose(opt: Dictionary, arg: int) -> String:
	match opt.kind:
		&"hardware":
			if hardware.size() >= DsBalance.HARDWARE_SLOTS:
				if arg < 0 or arg >= hardware.size():
					return "Both slots full: pick one to replace."
				hardware[arg] = opt.id
			else:
				hardware.append(opt.id)
			_say("%s fitted." % HARDWARE[opt.id].name, &"good", {"fx": &"install", "id": opt.id})
		&"card":
			_next_uid += 1
			deck.append(CardInstance.make(_next_uid, opt.value, opt.protocol, &"boost" if opt.boost else &""))
			_say("%s added to the deck." % card_label(deck.back()), &"good")
	return ""


# ---------------------------------------------------------------- Combat Lab

## A practice breach with no network consequences. `custom` is a list of [value, protocol]
## that starts in hand.
func lab_encounter(kind: StringName, target: int, modifier: StringName, vuln: int, custom: Array) -> void:
	lab = true
	offer = {}
	map.nodes[0].vuln = maxi(0, vuln)
	_begin_encounter(kind, 0)
	if target > 0:
		enc.target = target
	enc.modifier = modifier
	enc.registers = _registers_against(modifier)
	enc.vuln = -1 if kind == &"hunter" or vuln < 0 else vuln
	if custom.is_empty():
		return
	var everything: Array[CardInstance] = []
	everything.append_array(enc.hand)
	everything.append_array(enc.draw)
	enc.hand.clear()
	for want in custom.slice(0, enc.hand_size):
		var found: CardInstance = null
		for c in everything:
			if c.rank == want[0] and c.suit == want[1]:
				found = c
				break
		if found == null:
			_next_uid += 1
			found = CardInstance.make(_next_uid, want[0], want[1])
		everything.erase(found)
		enc.hand.append(found)
	enc.draw.assign(everything)
	_refill()
