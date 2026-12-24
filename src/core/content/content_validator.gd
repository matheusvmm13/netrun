class_name ContentValidator
extends RefCounted
## Content validator (GDD 17.4): errors reject the content, warnings flag a balance concern.

static func validate() -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	_cards(errors, warnings)
	_decks(errors)
	_daemons(errors)
	_ice(errors)
	_levels(errors)
	return {"errors": errors, "warnings": warnings}

static func _cards(errors: Array[String], warnings: Array[String]) -> void:
	if CardCatalogue.regular_ids().size() != 52:
		errors.append("catalogue must hold 52 regular cards")
	var seen: Dictionary = {}
	for id in CardCatalogue.special_ids():
		var e: Dictionary = CardCatalogue.entry(id)
		if seen.has(id):
			errors.append("duplicate catalogue id %s" % id)
		seen[id] = true
		var rank: int = int(e["rank"])
		var suit: int = int(e["suit"])
		if rank < 2 or rank > 14 or suit < 0 or suit > 3:
			errors.append("%s: rank and suit are required and must be valid" % id)
			continue
		if not CardCatalogue.EFFECTS.has(e["effect"]):
			errors.append("%s: unknown effect %s" % [id, e["effect"]])
			continue
		var r: int = CardCatalogue.rarity_of(id)
		var rr: Array = CardCatalogue.RANK_RANGES[r]
		if rank < int(rr[0]) or rank > int(rr[1]):
			errors.append("%s: rank %d breaks the rank rule for %s effects" % [id, rank, Rarity.NAMES[r]])
		var band: Array = CardCatalogue.VALUE_BANDS[r]
		var value: int = CardCatalogue.card_value(id)
		if value < int(band[0]) or value > int(band[1]):
			warnings.append("%s: Card Value %d outside the %s band %d-%d" % [id, value, Rarity.NAMES[r], band[0], band[1]])

static func _decks(errors: Array[String]) -> void:
	for deck_id in StarterDecks.DECKS:
		var cards: Array = StarterDecks.DECKS[deck_id]["cards"]
		if cards.size() < 15 or cards.size() > 20:
			errors.append("starter deck %s has %d cards (15 to 20 required)" % [deck_id, cards.size()])
		for c in cards:
			if not CardCatalogue.has_entry(StringName(c)):
				errors.append("starter deck %s: unknown card %s" % [deck_id, c])

static func _daemons(errors: Array[String]) -> void:
	for id in DaemonCatalogue.DEFS:
		var d: Dictionary = DaemonCatalogue.DEFS[id]
		if int(d["rarity"]) < 0 or int(d["rarity"]) > 2 or int(d["price"]) <= 0:
			errors.append("daemon %s: bad rarity or price" % id)
	if DaemonCatalogue.DEFS.size() < 8:
		errors.append("MVP needs at least 8 Daemons")

static func _ice(errors: Array[String]) -> void:
	for id in IceCatalogue.DEFS:
		var d: Dictionary = IceCatalogue.DEFS[id]
		for sub in d["subs"]:
			if not IceCatalogue.SUBROUTINES.has(sub["id"]):
				errors.append("ice %s: unknown subroutine %s" % [id, sub["id"]])
		var sal: Dictionary = d["salvage"]
		if int(sal["chance"]) < 0 or int(sal["chance"]) > 100:
			errors.append("ice %s: salvage chance out of range" % id)
		if d["subs"].any(func(s: Dictionary) -> bool: return s["id"] == &"SEVER") and bool(d["guards_main"]):
			errors.append("ice %s: SEVER must never guard the Main Server" % id)

	for id in IceCatalogue.ids():
		if not IceCatalogue.ROLE_LABELS.has(IceCatalogue.DEFS[id].get("role", &"")):
			errors.append("ice %s: missing role" % id)

static func _levels(errors: Array[String]) -> void:
	for i in LevelTable.LEVELS.size():
		var l: Dictionary = LevelTable.LEVELS[i]
		if int(l["runs"]) < 1 or int(l["discards"]) < 0 or int(l["target"]) <= 0:
			errors.append("level %d: bad runs, discards or target" % (i + 1))
		if i > 0 and int(l["target"]) <= int(LevelTable.LEVELS[i - 1]["target"]):
			errors.append("level %d: targets must escalate" % (i + 1))
	if not bool(LevelTable.LEVELS[LevelTable.FINAL_LEVEL - 1]["boss"]):
		errors.append("the final level must be a boss")
