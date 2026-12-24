@tool  # CardView needs the static rank and suit data when editing scenes.
class_name CardCatalogue
extends RefCounted
## The fixed card catalogue (GDD 4.3 to 4.6): 52 regular cards plus the designed special cards.

# Effects: rarity, hook id and parameters are data; the hook semantics live in RunResolver.
static var EFFECTS: Dictionary = {
	&"bonus_points": {"rarity": 0, "hook": &"add_points", "n": 8, "text": "+8 Points."},
	&"recycler": {"rarity": 0, "hook": &"recycle", "n": 1, "text": "When discarded, draw 1 extra card."},
	&"lockpick": {"rarity": 0, "hook": &"scrape_discount", "n": 10, "text": "Total Scrape Cost paid this Run -10 (once, min 0)."},
	&"payload": {"rarity": 0, "hook": &"breach_creds", "n": 2, "text": "+2 Creds if the Run breaches a Database."},
	&"shielded": {"rarity": 1, "hook": &"shield", "n": 0, "text": "ICE cannot modify this card."},
	&"breaker": {"rarity": 1, "hook": &"break_first", "n": 1, "text": "Interrupt one ICE effect when this card scores."},
	&"wide_net": {"rarity": 1, "hook": &"extra_data", "n": 1, "text": "If this Run breaches a Database, reveal 1 extra data card."},
	&"surge": {"rarity": 1, "hook": &"add_mult", "n": 1, "text": "+1 Mult."},
	&"chameleon": {"rarity": 2, "hook": &"wild_suit", "n": 0, "text": "Wild for matching suits and Daemon bonuses."},
	&"glass_cannon": {"rarity": 2, "hook": &"x_mult", "n": 2, "destroy_pct": 25, "text": "x2 Mult; 25% chance the card is destroyed after the Run."},
}

# id, name, fixed rank, fixed suit, effect, Rep unlock cost (0 = Start), optional price override.
static var SPECIALS: Array = [
	{"id": &"bonus_packet", "name": "Bonus Packet", "rank": 9, "suit": 1, "effect": &"bonus_points", "unlock": 0},
	{"id": &"recycler", "name": "Recycler", "rank": 12, "suit": 3, "effect": &"recycler", "unlock": 0},
	{"id": &"lockpick", "name": "Lockpick", "rank": 7, "suit": 0, "effect": &"lockpick", "unlock": 0},
	{"id": &"payload", "name": "Payload", "rank": 8, "suit": 2, "effect": &"payload", "unlock": 0},
	{"id": &"shielded_chip", "name": "Shielded Chip", "rank": 8, "suit": 1, "effect": &"shielded", "unlock": 20},
	{"id": &"breaker", "name": "Breaker", "rank": 10, "suit": 0, "effect": &"breaker", "unlock": 0},
	{"id": &"wide_net", "name": "Wide Net", "rank": 3, "suit": 0, "effect": &"wide_net", "unlock": 20},
	{"id": &"surge_chip", "name": "Surge Chip", "rank": 3, "suit": 3, "effect": &"surge", "unlock": 0},
	{"id": &"chameleon", "name": "Chameleon", "rank": 3, "suit": 2, "effect": &"chameleon", "unlock": 40},
	{"id": &"glass_cannon", "name": "Glass Cannon", "rank": 2, "suit": 3, "effect": &"glass_cannon", "unlock": 40},
]

# Card Value bands (GDD 4.5) and the rank rule per rarity.
const VALUE_BANDS: Array = [[15, 18], [19, 24], [25, 32]]
const RANK_RANGES: Array = [[7, 14], [3, 10], [2, 4]]
# Effect value estimates (points-equivalent) used by the validator; GDD 4.4 "effect value" column.
static var EFFECT_VALUES: Dictionary = {
	&"bonus_points": 8, &"recycler": 6, &"lockpick": 10, &"payload": 8, &"shielded": 12,
	&"breaker": 12, &"wide_net": 18, &"surge": 20, &"chameleon": 24, &"glass_cannon": 24,
}

static var _entries: Dictionary = {}
static var _regular_ids: Array[StringName] = []
static var _special_ids: Array[StringName] = []

static func _ensure() -> void:
	if not _entries.is_empty():
		return
	for suit in 4:
		for rank in range(2, 15):
			var id := StringName(CardInstance.entry_code(rank, suit))
			_entries[id] = {"id": id, "name": id, "rank": rank, "suit": suit, "effect": &"", "unlock": 0}
			_regular_ids.append(id)
	for s in SPECIALS:
		_entries[s["id"]] = s
		_special_ids.append(s["id"])

static func entry(entry_id: StringName) -> Dictionary:
	_ensure()
	return _entries[entry_id]

static func has_entry(entry_id: StringName) -> bool:
	_ensure()
	return _entries.has(entry_id)

static func regular_ids() -> Array[StringName]:
	_ensure()
	return _regular_ids

static func special_ids() -> Array[StringName]:
	_ensure()
	return _special_ids

static func is_special(entry_id: StringName) -> bool:
	return entry(entry_id)["effect"] != &""

static func effect_of(entry_id: StringName) -> Dictionary:
	var e: StringName = entry(entry_id)["effect"]
	return EFFECTS[e] if e != &"" else {}

static func rarity_of(entry_id: StringName) -> int:
	var fx: Dictionary = effect_of(entry_id)
	return int(fx["rarity"]) if not fx.is_empty() else -1

static func make_card(entry_id: StringName, uid: int) -> CardInstance:
	var e: Dictionary = entry(entry_id)
	return CardInstance.make(uid, int(e["rank"]), int(e["suit"]), e["effect"], entry_id)

## The special card that carries this effect names it.
static func effect_name(effect_id: StringName) -> String:
	for s in SPECIALS:
		if s["effect"] == effect_id:
			return str(s["name"])
	return "Card effect"


## A special card's name, or its Patch when an ordinary card was given the effect.
static func special_name(card: CardInstance) -> String:
	if has_entry(card.entry_id) and entry(card.entry_id)["effect"] == card.effect_id:
		return str(entry(card.entry_id)["name"])
	return "%s Patch" % effect_name(card.effect_id)

static func card_value(entry_id: StringName) -> int:
	var e: Dictionary = entry(entry_id)
	return CardInstance.rank_points_of(int(e["rank"])) + int(EFFECT_VALUES.get(e["effect"], 0))

## Special entries available for a set of unlocked Rep thresholds (0 = start).
static func unlocked_specials(unlocked: Dictionary, rarity: int = -1) -> Array[StringName]:
	var result: Array[StringName] = []
	for id in special_ids():
		if not unlocked.has(id):
			continue
		if rarity >= 0 and rarity_of(id) != rarity:
			continue
		result.append(id)
	return result
