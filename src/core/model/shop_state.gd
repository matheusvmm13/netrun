class_name ShopState
extends RefCounted

## Daemon ids per slot (&"" when bought).
var daemon_slots: Array[StringName] = []
## Catalogue entry ids per card slot (&"" when bought).
var card_slots: Array[StringName] = []
var pack_available: bool = true
var upgrade_available: bool = true
var rerolls_this_visit: int = 0

func reroll_price() -> int:
	return Economy.REROLL_PRICE + Economy.REROLL_PRICE_STEP * rerolls_this_visit
