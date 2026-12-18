class_name Combos
extends RefCounted
## Combination table (GDD 5.1). Index = combination id.

const HIGH_CARD: int = 0
const PAIR: int = 1
const TWO_PAIR: int = 2
const THREE_OF_A_KIND: int = 3
const STRAIGHT: int = 4
const FLUSH: int = 5
const FULL_HOUSE: int = 6
const FOUR_OF_A_KIND: int = 7
const STRAIGHT_FLUSH: int = 8
const FIVE_OF_A_KIND: int = 9
const FLUSH_HOUSE: int = 10
const FLUSH_FIVE: int = 11

# [name, base points, base mult]
const TABLE: Array = [
	["High Card", 5, 1],
	["Pair", 10, 2],
	["Two Pair", 20, 2],
	["Three of a Kind", 30, 3],
	["Straight", 30, 4],
	["Flush", 35, 4],
	["Full House", 40, 4],
	["Four of a Kind", 60, 7],
	["Straight Flush", 100, 8],
	["Five of a Kind", 120, 12],
	["Flush House", 140, 14],
	["Flush Five", 160, 16],
]

static func combo_name(combo: int) -> String:
	return Protocols.SCRIPTS[combo] if combo >= TABLE.size() else TABLE[combo][0]

static func base_points(combo: int) -> int:
	return 10 if combo == Protocols.CHAIN else (18 if combo == Protocols.STREAM else TABLE[combo][1])

static func base_mult(combo: int) -> int:
	return 2 if combo == Protocols.CHAIN else (3 if combo == Protocols.STREAM else TABLE[combo][2])

## "Contains a Pair" (GDD 4.4): every combination that includes two equal ranks.
static func contains_pair(combo: int) -> bool:
	return combo == PAIR or combo == TWO_PAIR or combo == THREE_OF_A_KIND or combo == FULL_HOUSE \
		or combo == FOUR_OF_A_KIND or combo == FIVE_OF_A_KIND or combo == FLUSH_HOUSE or combo == FLUSH_FIVE
