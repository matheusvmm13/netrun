class_name DsDaemons
extends RefCounted
## The 15 Daemons. Effects live in DsScoring (hand score) and DsRun (map); this is their data.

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


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for d in LIST:
		out.append(d[0])
	return out


static func get_def(id: StringName) -> Dictionary:
	for d in LIST:
		if d[0] == id:
			return {"id": d[0], "name": d[1], "rarity": d[2], "kind": d[3], "text": d[4]}
	return {}


static func price(id: StringName) -> int:
	return DsBalance.PRICE_RARE if get_def(id).rarity == &"rare" else DsBalance.PRICE_COMMON
