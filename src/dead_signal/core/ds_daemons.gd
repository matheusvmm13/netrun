class_name DsDaemons
extends RefCounted
## Daemon data. LIST is the legacy poker set, PROTOCOL the Protocol Combat set.
## Effects live in DsScoring or DsProtocol (score) and DsRun or DsProtocolRun (map).

const LIST: Array = [
	[&"twin", "TWIN.EXE", &"common", &"combat", "Pairs score x2."],
	[&"snake", "SNAKE", &"rare", &"combat", "Four cards in a row make a Straight."],
	[&"cascade", "CASCADE", &"common", &"combat", "First scoring card triggers twice."],
	[&"bloodsport", "BLOODSPORT", &"common", &"combat", "Scoring Hearts +3 power per missing integrity."],
	[&"overflow", "OVERFLOW", &"common", &"combat", "25% of excess score carries to the next breach (max 150)."],
	[&"ghost", "GHOST", &"common", &"explore", "Every 4th step costs no Trace."],
	[&"radar", "RADAR", &"common", &"explore", "See 2 tiles further."],
	[&"tunnel", "TUNNEL", &"rare", &"explore", "A free LINK charge every 10 steps, usable anywhere."],
	[&"sandbox", "SANDBOX", &"common", &"explore", "First failed standard breach deals no damage."],
	[&"proxy", "PROXY", &"rare", &"explore", "The Hunter steps once per 3 ticks, not 2."],
	[&"worm", "WORM", &"common", &"hybrid", "Win with a Straight: reveal a hidden link."],
	[&"trojan", "TROJAN", &"rare", &"hybrid", "Win with a Flush: a cache appears nearby. Once."],
	[&"protocol", "GHOST PROTOCOL", &"rare", &"hybrid", "Win with 3+ scoring Clubs: refund 2 Trace."],
	[&"backlash", "BACKLASH", &"rare", &"hybrid", "+0.25 amp per original link you CUT (max +1.5)."],
	[&"zeroday", "ZERO DAY", &"rare", &"hybrid", "First hand after a BACKDOOR jump scores x3."],
]


const PROTOCOL: Array = [
	[&"overclock", "OVERCLOCK", &"common", &"combat", "+10 POWER on every execution."],
	[&"fork", "FORK", &"rare", &"combat", "+1 REP when any number repeats."],
	[&"resonance", "RESONANCE", &"rare", &"combat", "+1 SYNC when you are already synced."],
	[&"underflow", "UNDERFLOW", &"common", &"combat", "Cards numbered 1-3 give +6 POWER."],
	[&"trinity", "TRINITY", &"common", &"combat", "All three protocols together: SYNC at least x2."],
	[&"compression", "COMPRESSION", &"common", &"combat", "Exactly two cards: +1 REP."],
	[&"microcode", "MICROCODE", &"common", &"combat", "Numbers adding to 10 or less: +2 REP."],
	[&"cascade", "CASCADE", &"common", &"combat", "Register 01 adds its POWER twice."],
	[&"overflow", "OVERFLOW", &"common", &"combat", "25% of excess BREACH carries to the next one (max 60)."],
	[&"ghost", "GHOST", &"common", &"explore", "Every 4th step costs no Trace."],
	[&"radar", "RADAR", &"common", &"explore", "See 2 tiles further."],
	[&"tunnel", "TUNNEL", &"rare", &"explore", "A free LINK charge every 10 steps, usable anywhere."],
	[&"sandbox", "SANDBOX", &"common", &"explore", "First failed standard breach deals no damage."],
	[&"proxy", "PROXY", &"rare", &"explore", "The Hunter steps once per 3 ticks, not 2."],
	[&"worm", "WORM", &"common", &"hybrid", "Win with REP x2 or more: reveal a hidden link."],
	[&"trojan", "TROJAN", &"rare", &"hybrid", "Win synced: a Data Cache appears nearby. Once."],
	[&"protocol", "GHOST PROTOCOL", &"rare", &"hybrid", "Win synced on GHOST: refund 2 Trace."],
	[&"dividend", "DIVIDEND", &"common", &"hybrid", "Win synced on CACHE: +3 credits."],
	[&"backlash", "BACKLASH", &"rare", &"hybrid", "+1 POWER per original link you CUT (max +6)."],
	[&"zeroday", "ZERO DAY", &"rare", &"hybrid", "First execution after a BACKDOOR: POWER x2."],
]


static func ids(protocol := false) -> Array[StringName]:
	var out: Array[StringName] = []
	for d in (PROTOCOL if protocol else LIST):
		out.append(d[0])
	return out


static func get_def(id: StringName, protocol := false) -> Dictionary:
	for list in ([PROTOCOL, LIST] if protocol else [LIST, PROTOCOL]):
		for d in list:
			if d[0] == id:
				return {"id": d[0], "name": d[1], "rarity": d[2], "kind": d[3], "text": d[4]}
	return {}


static func price(id: StringName) -> int:
	return DsBalance.PRICE_RARE if get_def(id).rarity == &"rare" else DsBalance.PRICE_COMMON
