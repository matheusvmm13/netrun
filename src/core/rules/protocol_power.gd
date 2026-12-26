class_name ProtocolPower
extends RefCounted
## Protocol effects since route version 11. Each starts at 2 scoring cards of one protocol and grows up to 5.
## Tables are indexed by the number of scoring cards.

const FROM := 2
const MAX := 5
static var FORCE_POINTS: Array[int] = [0, 0, 15, 30, 50, 80]
static var LOGIC_MULT: Array[int] = [0, 0, 2, 4, 6, 9]
static var CACHE_CREDS: Array[int] = [0, 0, 1, 2, 3, 4]
## Points for each Cred held, counting up to CACHE_CAP Creds.
static var CACHE_RATE: Array[int] = [0, 0, 1, 2, 3, 4]
static var CACHE_CAP := 15
static var GHOST_INTERRUPTS: Array[int] = [0, 0, 1, 1, 2, 3]
static var GHOST_TRACE: Array[int] = [0, 0, 1, 3, 4, 6]


static func active(job: JobState) -> bool:
	return job != null and job.protocols and BuildFit.active(job)


## A Signal Splitter counts one more card once a protocol is running.
static func strength(job: JobState, scored: int) -> int:
	if scored < FROM:
		return scored
	var extra := 0
	for id in job.daemons:
		var def := DaemonCatalogue.for_job(job, id)
		if def.hook == &"protocol_extra":
			extra += int(def.n)
	return mini(MAX, scored + extra)


## Strength of every protocol by suit. ICE can lock cards out of their protocol.
static func counts(job: JobState, cards: Array, scoring: Array[int], locked: Array[bool] = []) -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0]
	for k in scoring.size():
		if locked.is_empty() or not locked[k]:
			out[cards[scoring[k]].suit] += 1
	for suit in 4:
		out[suit] = strength(job, out[suit])
	return out


static func points(job: JobState, suit: int, count: int) -> int:
	match suit:
		CardInstance.SPADES:
			return 5 if job.pilot and count == 1 else FORCE_POINTS[count]
		CardInstance.CLUBS:
			if job.pilot and count == 1:
				return clampi(job.creds, 0, CACHE_CAP) / 3
			return CACHE_RATE[count] * clampi(job.creds, 0, CACHE_CAP)
	return 0


static func mult(suit: int, count: int) -> int:
	return LOGIC_MULT[count] if suit == CardInstance.DIAMONDS else 0


## What a protocol does at one strength, in the words of the terminal.
static func effect(job: JobState, suit: int, count: int) -> String:
	if count < FROM:
		return ""
	match suit:
		CardInstance.SPADES:
			return "+%d Points" % FORCE_POINTS[count]
		CardInstance.HEARTS:
			return "%d %s, -%d Trace" % [GHOST_INTERRUPTS[count], "Interrupt" if GHOST_INTERRUPTS[count] == 1 else "Interrupts", GHOST_TRACE[count]]
		CardInstance.DIAMONDS:
			return "+%d Mult" % LOGIC_MULT[count]
	return "+%d Points, +%d %s" % [points(job, suit, count), CACHE_CREDS[count], "Cred" if CACHE_CREDS[count] == 1 else "Creds"]


## What each protocol does with the selected cards, strongest first: {"suit", "count", "effect", "next", "next_effect"}.
## "next" is what one more card from `rest` can reach, or 0. A row can have count 1, when one more card starts it.
static func outlook(job: JobState, selected: Array, rest: Array) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if selected.is_empty():
		return rows
	var now := _reading(job, selected)
	var best := now.duplicate()
	for boost in boosts(job, selected, rest):
		best[boost.suit] = maxi(best[boost.suit], int(boost.count))
	for suit in 4:
		if now[suit] >= FROM or best[suit] > now[suit]:
			rows.append({"suit": suit, "count": now[suit], "effect": effect(job, suit, now[suit]),
				"next": best[suit] if best[suit] > now[suit] else 0, "next_effect": effect(job, suit, best[suit])})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a.count, a.next, -a.suit] > [b.count, b.next, -b.suit])
	return rows


## A protocol with enough selected cards that do not score together, or -1. The Script decides what scores.
static func idle(job: JobState, selected: Array) -> int:
	var now := _reading(job, selected)
	for suit in 4:
		if now[suit] < FROM and selected.filter(func(c: CardInstance) -> bool: return c.suit == suit).size() >= FROM:
			return suit
	return -1


## Cards of `rest` that make a protocol stronger when added, without a weaker Script: {"uid", "suit", "count"}.
static func boosts(job: JobState, selected: Array, rest: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if selected.is_empty() or selected.size() >= LevelTable.MAX_PLAY_CARDS:
		return out
	var now := _reading(job, selected)
	var script := Protocols.evaluate(selected).combo
	for card: CardInstance in rest:
		var added := selected + [card]
		var combo := Protocols.evaluate(added).combo
		var after := _reading(job, added)
		if after[card.suit] >= FROM and after[card.suit] > now[card.suit] and _worth(combo) >= _worth(script):
			out.append({"uid": card.uid, "suit": card.suit, "count": after[card.suit]})
	return out


static func _reading(job: JobState, cards: Array) -> Array[int]:
	return counts(job, cards, Protocols.evaluate(cards).scoring)


static func _worth(combo: int) -> int:
	return Combos.base_points(combo) * Combos.base_mult(combo)


## The rule of one protocol in a sentence.
static func rule(suit: int) -> String:
	match suit:
		CardInstance.SPADES:
			return "2 or more scoring Force cards add Points: from +%d up to +%d with 5." % [FORCE_POINTS[FROM], FORCE_POINTS[MAX]]
		CardInstance.HEARTS:
			return "2 or more scoring Ghost cards interrupt ICE and lower Trace. More cards do more."
		CardInstance.DIAMONDS:
			return "2 or more scoring Logic cards add Mult: from +%d up to +%d with 5." % [LOGIC_MULT[FROM], LOGIC_MULT[MAX]]
	return "2 or more scoring Cache cards earn Creds, and add Points for the Creds you hold."
