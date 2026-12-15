class_name Economy
extends RefCounted
## Shop, income and RAM numbers (GDD 9, 11).

static var RAM: int = 3
static var DAEMON_SLOTS: int = 2
static var CARD_SLOTS: int = 2
static var DAEMON_RARITY_WEIGHTS: Array = [40, 40, 20]
static var CARD_BASE_PRICE: int = 2
static var EFFECT_PRICE: Array = [2, 4, 7]
static var PACK_PRICE: int = 5
static var PACK_SHOWN: int = 3
static var PACK_TIER: int = 2
static var SHOP_CARD_SPECIAL_PCT: int = 50
static var SHOP_CARD_RARITY_WEIGHTS: Array = [45, 35, 20]
static var COPY_WEIGHT_HALVING: bool = true
static var PURGE_PRICE: int = 4
static var PURGE_PRICE_STEP: int = 2
static var REROLL_PRICE: int = 3
static var REROLL_PRICE_STEP: int = 1
static var MIN_DECK_SIZE: int = 12
static var REP_PER_LEVEL: int = 10
static var REP_BOSS_BONUS: int = 40

static func card_price(entry_id: StringName) -> int:
	var e: Dictionary = CardCatalogue.entry(entry_id)
	if e.has("price"):
		return int(e["price"])
	var r: int = CardCatalogue.rarity_of(entry_id)
	return CARD_BASE_PRICE + (int(EFFECT_PRICE[r]) if r >= 0 else 0)
