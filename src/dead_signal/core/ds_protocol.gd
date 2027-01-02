class_name DsProtocol
extends RefCounted
## The one Protocol Combat scoring rule: POWER x REP x SYNC = BREACH.
## Preview, play, the simulation, the Combat Lab and the tutorial all call score(). It never mutates its inputs.
##
## Resolution order:
##  1 cards in selection order   2 effective values (Wild One)   3 effective protocols
##  4 printed value              5 permanent upgrade             6 card Daemons (UNDERFLOW)
##  7 vulnerability              8 card penalties (BLACKLIST, FILTER)
##  9 POWER: sum, CASCADE, OVERCLOCK, BACKLASH, then ZERO DAY doubles it
## 10 REP = 1 + cards - distinct values      11 SYNC (one protocol, two or more cards)
## 12 restrictions cap the base REP or SYNC, then Daemons change them
## 13 POWER x REP x SYNC         15 round down once
##
## ctx keys, all optional: sync, daemons, vuln, vuln_bonus, blacklist (values), modifier,
## zero_day, backlash (links destroyed), wild_one, bandwidth, remaining (target still needed).

const FORCE := 0
const CACHE := 1
const GHOST := 2
const NAMES: Array[String] = ["FORCE", "CACHE", "GHOST", "RELAY"] ## RELAY only exists in the Combat Lab
const ICONS: Array[String] = ["tri", "square", "circle", "diamond"]
const PROGRESSIVE: Array[int] = [1, 1, 2, 2, 3, 4]

## Enemy restrictions. One at most per encounter.
const MODIFIERS := {
	&"antivirus": {"name": "ANTIVIRUS", "text": "Base REP cannot exceed x2."},
	&"scrambler": {"name": "SCRAMBLER", "text": "Base SYNC cannot exceed x2."},
	&"compressor": {"name": "COMPRESSOR", "text": "Only three registers work."},
	&"filter": {"name": "FILTER", "text": "Odd values give half Power."},
	&"amplifier": {"name": "AMPLIFIER", "text": "The weak protocol gives double its bonus."},
}


static func base_sync(variant: StringName, count: int) -> int:
	if count < 2:
		return 1
	if variant == &"progressive":
		return PROGRESSIVE[mini(count, PROGRESSIVE.size() - 1)]
	return count


static func upgraded(c: CardInstance) -> bool:
	return c.effect_id == &"boost"


static func card_name(c: CardInstance) -> String:
	return "%s %d%s" % [NAMES[c.suit], c.rank, " +" if upgraded(c) else ""]


static func score(cards: Array, ctx: Dictionary = {}) -> Dictionary:
	var daemons: Array = ctx.get("daemons", [])
	var modifier: StringName = ctx.get("modifier", &"")
	var vuln: int = ctx.get("vuln", -1)
	var vuln_bonus: int = ctx.get("vuln_bonus", DsBalance.VULN_BONUS)
	var blacklist: Array = ctx.get("blacklist", [])
	var count := cards.size()
	var used: Array[StringName] = []
	var applied: Array[String] = []
	var events: Array = []

	# Effective identities.
	var ids: Array = []
	var originals: Array = []
	var values: Array = []
	var protocols: Array = []
	var wild_to := -1
	if ctx.get("wild_one", false):
		for c: CardInstance in cards:
			if c.rank != 1:
				wild_to = c.rank
				break
	for c: CardInstance in cards:
		ids.append(c.uid)
		originals.append(c.rank)
		values.append(wild_to if c.rank == 1 and wild_to > 0 else c.rank)
		protocols.append(c.suit)

	# Card contributions.
	var contributions: Array = []
	var power := 0.0
	var base_power := 0
	var penalized: Array = []
	for i in count:
		var c: CardInstance = cards[i]
		var part := {"uid": c.uid, "printed": c.rank, "upgrade": 0, "daemon": 0, "vuln": 0, "penalty": 0.0, "total": 0.0}
		var notes: Array[String] = []
		base_power += c.rank
		var value := float(c.rank)
		if upgraded(c):
			part.upgrade = DsBalance.PROTOCOL_UPGRADE
			value += part.upgrade
			notes.append("+%d UPGRADE" % part.upgrade)
		if daemons.has(&"underflow") and c.rank <= 3:
			part.daemon = DsBalance.UNDERFLOW_BONUS
			value += part.daemon
			notes.append("UNDERFLOW +%d" % part.daemon)
			_note(used, &"underflow")
		if vuln >= 0 and c.suit == vuln and vuln_bonus > 0:
			part.vuln = vuln_bonus * (2 if modifier == &"amplifier" else 1)
			value += part.vuln
			notes.append("WEAK +%d" % part.vuln)
		var halved := blacklist.has(c.rank)
		if halved:
			applied.append("BLACKLIST %d" % c.rank)
			notes.append("BLACKLISTED")
		elif modifier == &"filter" and c.rank % 2 == 1:
			halved = true
			applied.append("FILTER %d" % c.rank)
			notes.append("FILTERED")
		if halved:
			part.penalty = value / 2.0
			value -= part.penalty
			penalized.append(c.uid)
		part.total = value
		contributions.append(part)
		power += value
		events.append({"kind": &"card", "index": i, "add": value, "label": " ".join(notes),
			"source": &"underflow" if part.daemon > 0 else &"card", "power": power, "rep": 1, "sync": 1})

	# Execution-wide Power.
	var bonuses: Array = []
	if count > 0 and daemons.has(&"cascade"):
		bonuses.append([&"cascade", "CASCADE", contributions[0].total])
	if count > 0 and daemons.has(&"overclock"):
		bonuses.append([&"overclock", "OVERCLOCK", float(DsBalance.OVERCLOCK_BONUS)])
	var backlash: int = mini(ctx.get("backlash", 0), DsBalance.PROTOCOL_BACKLASH_CAP)
	if count > 0 and daemons.has(&"backlash") and backlash > 0:
		bonuses.append([&"backlash", "BACKLASH", float(backlash)])
	for b in bonuses:
		power += b[2]
		_note(used, b[0])
		events.append({"kind": &"power", "label": "%s +%s POWER" % [b[1], number(b[2])], "source": b[0],
			"power": power, "rep": 1, "sync": 1})
	if count > 0 and daemons.has(&"zeroday") and ctx.get("zero_day", false):
		power *= DsBalance.PROTOCOL_ZERO_DAY
		_note(used, &"zeroday")
		events.append({"kind": &"power", "label": "ZERO DAY x2 POWER", "source": &"zeroday",
			"power": power, "rep": 1, "sync": 1})

	# REP.
	var seen := {}
	for v in values:
		seen[v] = seen.get(v, 0) + 1
	var base_rep: int = 1 + count - seen.size() if count > 0 else 1
	var rep := base_rep
	if modifier == &"antivirus" and rep > 2:
		rep = 2
		applied.append("ANTIVIRUS caps REP")
	if base_rep > 1:
		events.append({"kind": &"rep", "label": "ANTIVIRUS: REP x2" if rep != base_rep else "REPLICATE x%d" % rep,
			"source": &"rep", "power": power, "rep": rep, "sync": 1})
	var rep_bonus: Array = []
	if daemons.has(&"fork") and base_rep > 1:
		rep_bonus.append([&"fork", "FORK", 1])
	if daemons.has(&"compression") and count == 2:
		rep_bonus.append([&"compression", "COMPRESSION", 1])
	var printed := 0
	for v in originals:
		printed += v
	if daemons.has(&"microcode") and count > 0 and printed <= DsBalance.MICROCODE_LIMIT:
		rep_bonus.append([&"microcode", "MICROCODE", 2])
	for b in rep_bonus:
		rep += b[2]
		_note(used, b[0])
		events.append({"kind": &"rep", "label": "%s +%d REP" % [b[1], b[2]], "source": b[0], "power": power, "rep": rep, "sync": 1})

	# SYNC.
	var one_protocol := count > 1
	var present := {}
	for p in protocols:
		present[p] = true
		if p != protocols[0]:
			one_protocol = false
	var raw_sync: int = base_sync(ctx.get("sync", &"direct"), count) if one_protocol else 1
	var sync := raw_sync
	if modifier == &"scrambler" and sync > 2:
		sync = 2
		applied.append("SCRAMBLER caps SYNC")
	if raw_sync > 1:
		events.append({"kind": &"sync", "label": "SCRAMBLER: SYNC x2" if sync != raw_sync else "SYNC x%d" % sync,
			"source": &"sync", "power": power, "rep": rep, "sync": sync})
	if daemons.has(&"resonance") and raw_sync > 1:
		sync += 1
		_note(used, &"resonance")
		events.append({"kind": &"sync", "label": "RESONANCE +1 SYNC", "source": &"resonance", "power": power, "rep": rep, "sync": sync})
	if daemons.has(&"trinity") and present.size() >= 3 and sync < 2:
		sync = 2
		_note(used, &"trinity")
		events.append({"kind": &"sync", "label": "TRINITY: SYNC x2", "source": &"trinity", "power": power, "rep": rep, "sync": sync})

	var total := int(floor(power * rep * sync)) if count > 0 else 0
	events.append({"kind": &"total", "label": "", "source": &"total", "power": power, "rep": rep, "sync": sync})
	var bandwidth: int = ctx.get("bandwidth", count)
	var remaining: int = ctx.get("remaining", 0)
	return {
		"ids": ids, "values": originals, "identities": values, "protocols": protocols,
		"contributions": contributions, "penalized": penalized,
		"base_power": base_power, "power": power, "base_rep": base_rep, "rep": rep,
		"base_sync": raw_sync, "sync": sync, "total": total,
		"cost": count, "bandwidth_after": bandwidth - count,
		"remaining_after": maxi(0, remaining - total), "victory": remaining > 0 and total >= remaining,
		"daemons": used, "modifiers": applied, "steps": events,
	}


static func _note(list: Array[StringName], id: StringName) -> void:
	if not list.has(id):
		list.append(id)


## 17.5 stays 17.5, 20.0 prints as 20.
static func number(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
