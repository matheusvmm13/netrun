class_name TooltipContent
extends RefCounted
## Builds the tooltip payload shown by GameTooltip. Every number and sentence comes from the content
## catalogues or the GDD (card effects, Daemons, subroutines, ICE, Database tiers); nothing is invented here.
## A payload is {"name", "caption", "body", "rarity"}: caption and body are BBCode written with palette colors only;
## rarity is -1 when no rarity badge applies. Only cards, Databases and Daemons have tooltips.

const SUIT_NAMES: Array[String] = ["Spade", "Heart", "Diamond", "Club"]
## Spades/clubs ink, hearts/diamonds pink (flat demo). Pixel Palette ink kept for parked art.
const SUIT_INK: Array[Color] = [DemoPalette.INK, DemoPalette.PINK, DemoPalette.PINK, DemoPalette.INK]
const RANK_NAMES := {14: "Ace", 13: "King", 12: "Queen", 11: "Jack"}
## What a protocol is for. The terminal shows the numbers for the selected cards.
const PROTOCOL_IDENTITY := [
	"Force: 2 or more add Points.",
	"Ghost: 2 or more interrupt ICE and cut Trace.",
	"Logic: 2 or more add Mult.",
	"Cache: 2 or more earn Creds, and Creds add Points.",
]

static var _accent_regex: RegEx


static func hex(color: Color) -> String:
	return "#" + color.to_html(false)


static func empty() -> Dictionary:
	return {"name": "", "caption": "", "body": "", "rarity": -1}


static func color(text: String, c: Color) -> String:
	return "[color=%s]%s[/color]" % [hex(c), text]


static func mult_chip(text: String) -> String:
	return "[bgcolor=%s][color=%s] [font_size=12][b]%s[/b][/font_size] [/color][/bgcolor]" % [hex(Palette.CRIMSON), hex(Palette.FROST), text]


static func suit_chip(suit: int, text := "") -> String:
	var label := text if text != "" else SUIT_NAMES[suit]
	return "[bgcolor=%s][color=%s] %s [/color][/bgcolor]" % [hex(Palette.BONE), hex(SUIT_INK[suit]), label]


## Colors the key terms of a catalogue sentence: Mult on a crimson chip, Points teal, Creds gold, Salvage amber, suits on bone chips.
static func accent(text: String) -> String:
	if _accent_regex == null:
		_accent_regex = RegEx.new()
		_accent_regex.compile("(?<mult>[+x\\-]?\\d+(?:\\.\\d+)? Mult|Mult)|(?<points>(?i:[+\\-]?\\d+ Points|Points))|(?<creds>[+\\-]?\\d+ Creds|Creds)|(?<suit>Spade|Heart|Diamond|Club)s?|(?<salvage>Salvage)")
	var out := ""
	var at := 0
	for m in _accent_regex.search_all(text):
		out += text.substr(at, m.get_start() - at)
		var hit := m.get_string()
		if m.get_string("mult") != "":
			out += mult_chip(hit)
		elif m.get_string("points") != "":
			out += color(hit, Palette.TEAL)
		elif m.get_string("creds") != "":
			out += color(hit, Palette.GOLD)
		elif m.get_string("suit") != "":
			out += suit_chip(SUIT_NAMES.find(m.get_string("suit")), hit)
		else:
			out += color(hit, Palette.AMBER)
		at = m.get_end()
	return out + text.substr(at)


static func card_title(rank: int, suit: int) -> String:
	var rank_name: String = RANK_NAMES.get(rank, str(rank))
	return "%s of %ss" % [rank_name, SUIT_NAMES[suit]]


static func points_line(rank: int) -> String:
	return color("+%d points" % CardInstance.rank_points_of(rank), Palette.TEAL)


## "7 of Spades" and "+7 points".
static func for_regular(rank: int, suit: int) -> Dictionary:
	var out := empty()
	out["name"] = card_title(rank, suit)
	out["caption"] = points_line(rank)
	return out


## The same two lines as a regular card, then the effect description (the effect's own name and rarity are not shown).
static func for_special(special_id: StringName) -> Dictionary:
	var entry := CardCatalogue.entry(special_id)
	var effect: Dictionary = CardCatalogue.EFFECTS[entry["effect"]]
	var out := for_regular(entry["rank"], entry["suit"])
	out["body"] = accent(effect["text"])
	return out


static func for_special_index(index: int) -> Dictionary:
	return for_special(CardCatalogue.SPECIALS[index]["id"])


static func for_daemon(daemon_id: StringName) -> Dictionary:
	var def := DaemonCatalogue.def(daemon_id)
	var out := empty()
	out["name"] = def["name"]
	out["caption"] = color("Daemon", Palette.SAGE)
	out["body"] = accent(def["text"]) + "\n\n" + color("Sells for %d Creds." % DaemonCatalogue.sell_price(daemon_id), Palette.GOLD)
	out["rarity"] = def["rarity"]
	return out


static func for_hardware(id: StringName) -> Dictionary:
	var item: Dictionary = RigRules.HARDWARE[id]
	var out := empty()
	out.name = item.name
	out.caption = color("Hardware", Palette.SAGE)
	out.body = item.text
	return out


## A Database: its defense, and one "ICE Scrape" line per guarding ICE with that ICE's exact cost.
static func for_database(defense: int, scrape_costs: Array = [], security_alert := "") -> Dictionary:
	var out := empty()
	out["name"] = "Defense %d" % defense
	var lines: Array[String] = []
	for cost: int in scrape_costs:
		lines.append("ICE Scrape " + color(str(cost), Palette.GOLD))
	if not security_alert.is_empty():
		lines.append("Runs Security. Breach before Run 3 to cancel: %s." % security_alert)
	out["body"] = "\n".join(lines)
	return out


## Probe slot that has not been discovered yet.
static func for_offline_database() -> Dictionary:
	var out := empty()
	out["name"] = "Unknown connection"
	out["body"] = "Land a Run on the Main Server or breach a Database to reveal it."
	return out


## Encrypted Database: on the board but locked, with part of its condition.
static func for_locked_database(hint: String) -> Dictionary:
	var out := empty()
	out["name"] = "Encrypted Database"
	out["body"] = "Locked. The key involves %s." % hint
	return out


static func routine(sub: Dictionary, target: int) -> String:
	var id := String(sub.id)
	var body := String(IceCatalogue.SUBROUTINES[sub.id].text)
	match id:
		"SHRED": body = body.replace("X", str(sub.x))
		"HUNT": body = body.replace("N", str(sub.n))
		"SIPHON": body = body.replace("N Creds", "%d Creds" % sub.n)
		"SUIT_LOCK": body = body.replace("the shown suit", Protocols.NAMES[sub.suit])
		"SEVER": body = body.replace("T% of the target", str(IceCatalogue.round5(target * int(sub.pct))))
	return body


static func special_name(card: CardInstance) -> String:
	if card.has_effect() and CardCatalogue.has_entry(card.entry_id):
		return str(CardCatalogue.entry(card.entry_id).name)
	return "Command"


static func command_title(card: CardInstance) -> String:
	return "%s   /   %s" % [Protocols.NAMES[card.suit], CardInstance.RANK_LETTERS[card.rank].replace("T", "10")]


static func protocol_identity(suit: int) -> String:
	return PROTOCOL_IDENTITY[clampi(suit, 0, PROTOCOL_IDENTITY.size() - 1)]


static func command_effect(card: CardInstance) -> String:
	if card.has_effect():
		if card.effect_id == &"chameleon":
			return "Wild for Scripts and Daemon bonuses. Stays Logic for traits and Interrupts."
		return str(CardCatalogue.EFFECTS[card.effect_id].text)
	return protocol_identity(card.suit)


static func command_tip(card: CardInstance) -> Dictionary:
	var info := empty()
	info.name = command_title(card)
	info.caption = "One use · Run only" if card.salvage else special_name(card)
	info.body = command_effect(card)
	if card.has_effect():
		info.body += "\n" + protocol_identity(card.suit)
	return info
