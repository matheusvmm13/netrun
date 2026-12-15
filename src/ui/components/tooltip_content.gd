class_name TooltipContent
extends RefCounted
## Builds the tooltip payload shown by GameTooltip. Every number and sentence comes from the content
## catalogues or the GDD (card effects, Daemons, subroutines, ICE, Database tiers); nothing is invented here.
## A payload is {"name", "caption", "body", "rarity"}: caption and body are BBCode written with palette colors only;
## rarity is -1 when no rarity badge applies.

const SUIT_NAMES: Array[String] = ["Spade", "Heart", "Diamond", "Club"]
const SUIT_INK: Array[Color] = [Palette.SOOT, Palette.CRIMSON, Palette.VIOLET, Palette.OLIVE]
const RANK_NAMES := {14: "Ace", 13: "King", 12: "Queen", 11: "Jack"}
const TIER_NAMES: Array[String] = ["I", "II", "III"]
const SUBROUTINE_NAMES := {
	&"SUIT_LOCK": "SUIT LOCK",
}
## Level rules (GDD 6.1 and 10.2): id to {name, text}.
const RULES := {
	&"rationed_net": {"name": "Rationed Net", "text": "2 discards instead of 3."},
}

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


static func for_regular(rank: int, suit: int) -> Dictionary:
	var out := empty()
	out["name"] = card_title(rank, suit)
	out["body"] = "Scores %s when it is part of the combination." % color("%d Points" % CardInstance.rank_points_of(rank), Palette.TEAL)
	return out


static func for_special(special_id: StringName) -> Dictionary:
	var entry := CardCatalogue.entry(special_id)
	var effect: Dictionary = CardCatalogue.EFFECTS[entry["effect"]]
	var out := empty()
	out["name"] = entry["name"]
	out["caption"] = suit_chip(entry["suit"], card_title(entry["rank"], entry["suit"])) + " " + color("%d Points" % CardInstance.rank_points_of(entry["rank"]), Palette.TEAL)
	out["body"] = accent(effect["text"])
	out["rarity"] = effect["rarity"]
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


static func subroutine_text(sub: Dictionary) -> String:
	var text: String = IceCatalogue.SUBROUTINES[sub["id"]]["text"]
	if sub.has("x"):
		text = text.replace(" X ", " %d " % sub["x"])
	if sub.has("n"):
		text = text.replace(" N ", " %d " % sub["n"])
	if sub.has("pct"):
		text = text.replace("T%", "%d%%" % sub["pct"])
	return text


static func for_ice(ice_id: StringName) -> Dictionary:
	var def := IceCatalogue.def(ice_id)
	var lines: Array[String] = []
	for sub: Dictionary in def["subs"]:
		var info: Dictionary = IceCatalogue.SUBROUTINES[sub["id"]]
		var sub_name: String = SUBROUTINE_NAMES.get(sub["id"], String(sub["id"]))
		lines.append(color(info["code"] + " " + sub_name, Palette.SAGE) + "\n" + accent(subroutine_text(sub)))
	var out := empty()
	out["name"] = def["name"]
	out["caption"] = color("Tier %s ICE" % TIER_NAMES[int(def["tier"]) - 1], Palette.SAGE)
	out["body"] = "\n\n".join(lines) + "\n\n" + "Pay its Scrape Cost to destroy it."
	return out


static func for_database(db_name: String, tier: int, defense := 0) -> Dictionary:
	var def: Dictionary = LevelTable.DB_TIERS[tier]
	var out := empty()
	out["name"] = db_name
	out["caption"] = color("Tier %s Database" % def["name"], Palette.SAGE)
	if defense > 0:
		out["caption"] += "  " + color("Defense %d" % defense, Palette.GOLD)
	out["body"] = "Net Score of at least the defense breaches it: choose 1 of %d data cards, or skip.\n\nNet Score above the defense overflows to the Main Server score." % def["shown"]
	return out


static func for_rule(rule_id: StringName) -> Dictionary:
	var rule: Dictionary = RULES[rule_id]
	var out := empty()
	out["name"] = rule["name"]
	out["caption"] = color("Level rule", Palette.SAGE)
	out["body"] = accent(rule["text"])
	return out
