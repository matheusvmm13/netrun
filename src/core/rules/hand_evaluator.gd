class_name HandEvaluator
extends RefCounted
## Combination detection (GDD 5.1) for 1 to 5 played cards.

static func is_wild(c: CardInstance) -> bool:
	return c.effect_id == &"chameleon"

static func _is_flush(cards: Array, wilds := true) -> bool:
	if cards.size() != 5:
		return false
	var suit: int = -1
	for c: CardInstance in cards:
		if wilds and is_wild(c):
			continue
		if suit == -1:
			suit = c.suit
		elif c.suit != suit:
			return false
	return true

static func _is_straight(counts: PackedInt32Array, distinct: int, cards: Array) -> bool:
	if cards.size() != 5 or distinct != 5:
		return false
	var lo: int = 15
	var hi: int = 0
	for r in range(2, 15):
		if counts[r] > 0:
			lo = mini(lo, r)
			hi = maxi(hi, r)
	if hi - lo == 4:
		return true
	return counts[14] > 0 and counts[2] > 0 and counts[3] > 0 and counts[4] > 0 and counts[5] > 0

## wilds: false reads every card as its printed protocol.
static func evaluate(cards: Array, wilds := true) -> ComboResult:
	var result := ComboResult.new()
	var n: int = cards.size()
	var counts := PackedInt32Array()
	counts.resize(15)
	var distinct: int = 0
	for c: CardInstance in cards:
		if counts[c.rank] == 0:
			distinct += 1
		counts[c.rank] += 1
	var max_count: int = 0
	var pair_ranks: Array[int] = []
	var best_rank: int = 0
	for r in range(2, 15):
		var k: int = counts[r]
		if k > max_count:
			max_count = k
			best_rank = r
		if k == 2:
			pair_ranks.append(r)
	var flush: bool = _is_flush(cards, wilds)
	var straight: bool = _is_straight(counts, distinct, cards)
	var combo: int = Combos.HIGH_CARD
	var scoring_ranks: Array[int] = []
	if n == 5 and max_count == 5:
		combo = Combos.FLUSH_FIVE if flush else Combos.FIVE_OF_A_KIND
	elif n == 5 and max_count == 3 and pair_ranks.size() == 1:
		combo = Combos.FLUSH_HOUSE if flush else Combos.FULL_HOUSE
	elif straight and flush:
		combo = Combos.STRAIGHT_FLUSH
	elif max_count == 4:
		combo = Combos.FOUR_OF_A_KIND
		scoring_ranks.append(best_rank)
	elif flush:
		combo = Combos.FLUSH
	elif straight:
		combo = Combos.STRAIGHT
	elif max_count == 3:
		combo = Combos.THREE_OF_A_KIND
		scoring_ranks.append(best_rank)
	elif pair_ranks.size() == 2:
		combo = Combos.TWO_PAIR
		scoring_ranks = pair_ranks
	elif pair_ranks.size() == 1:
		combo = Combos.PAIR
		scoring_ranks = pair_ranks
	result.combo = combo
	if combo == Combos.HIGH_CARD:
		var best_idx: int = 0
		var best_pts: int = -1
		for i in n:
			var p: int = (cards[i] as CardInstance).points()
			if p > best_pts:
				best_pts = p
				best_idx = i
		result.scoring.append(best_idx)
	elif scoring_ranks.is_empty():
		for i in n:
			result.scoring.append(i)
	else:
		for i in n:
			if scoring_ranks.has((cards[i] as CardInstance).rank):
				result.scoring.append(i)
	return result
