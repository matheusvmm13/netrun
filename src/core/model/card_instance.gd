class_name CardInstance
extends RefCounted
## A runtime card: rank + suit + optional effect, with a unique id (GDD 4.2, 17.4).

const SPADES: int = 0
const HEARTS: int = 1
const DIAMONDS: int = 2
const CLUBS: int = 3
const SUIT_LETTERS: String = "SHDC"
const SUIT_GLYPHS: Array[String] = ["\u2660", "\u2665", "\u2666", "\u2663"]
const RANK_LETTERS: String = "..23456789TJQKA"

var uid: int = 0
var rank: int = 2
var suit: int = SPADES
var effect_id: StringName = &""
var entry_id: StringName = &""
var salvage: bool = false

static func make(p_uid: int, p_rank: int, p_suit: int, p_effect: StringName = &"", p_entry: StringName = &"") -> CardInstance:
	var c := CardInstance.new()
	c.uid = p_uid
	c.rank = p_rank
	c.suit = p_suit
	c.effect_id = p_effect
	c.entry_id = p_entry if p_entry != &"" else StringName(entry_code(p_rank, p_suit))
	return c

static func entry_code(p_rank: int, p_suit: int) -> String:
	return RANK_LETTERS[p_rank] + SUIT_LETTERS[p_suit]

## "9H", "TS", "AD"; optional effect and uid. Used by tests and fixtures.
static func parse(spec: String, p_uid: int = 0, p_effect: StringName = &"") -> CardInstance:
	var s: String = spec.strip_edges().to_upper()
	if s.begins_with("10"):
		s = "T" + s.substr(2)
	return make(p_uid, RANK_LETTERS.find(s[0]), SUIT_LETTERS.find(s[1]), p_effect)

static func rank_points_of(p_rank: int) -> int:
	if p_rank == 14:
		return 11
	if p_rank >= 11:
		return 10
	return p_rank

func points() -> int:
	return rank_points_of(rank)

func has_effect() -> bool:
	return effect_id != &""

func label() -> String:
	return RANK_LETTERS[rank].replace("T", "10") + SUIT_GLYPHS[suit]
