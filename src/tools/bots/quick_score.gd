class_name QuickScore
extends RefCounted
## Fast best-hand estimate (base combination and rank points only) for bot discard sampling.

static func best(cards: Array) -> int:
	var cnt := PackedInt32Array()
	cnt.resize(15)
	var suit_pts: Array = [[], [], [], []]
	for c: CardInstance in cards:
		cnt[c.rank] += 1
		suit_pts[c.suit].append(c.points())
	var result: int = 0
	var pair_ranks: Array[int] = []
	var trip_ranks: Array[int] = []
	for r in range(14, 1, -1):
		if cnt[r] == 0:
			continue
		var p: int = CardInstance.rank_points_of(r)
		result = maxi(result, 5 + p)
		if cnt[r] >= 2:
			pair_ranks.append(r)
			result = maxi(result, (10 + 2 * p) * 2)
		if cnt[r] >= 3:
			trip_ranks.append(r)
			result = maxi(result, (30 + 3 * p) * 3)
		if cnt[r] >= 4:
			result = maxi(result, (60 + 4 * p) * 7)
	if pair_ranks.size() >= 2:
		var p1: int = CardInstance.rank_points_of(pair_ranks[0])
		var p2: int = CardInstance.rank_points_of(pair_ranks[1])
		result = maxi(result, (20 + 2 * p1 + 2 * p2) * 2)
	for t in trip_ranks:
		for q in pair_ranks:
			if q != t:
				result = maxi(result, (40 + 3 * CardInstance.rank_points_of(t) + 2 * CardInstance.rank_points_of(q)) * 4)
	for s in 4:
		var pts: Array = suit_pts[s]
		if pts.size() >= 5:
			pts.sort()
			var sum: int = 0
			for i in range(pts.size() - 5, pts.size()):
				sum += int(pts[i])
			result = maxi(result, (35 + sum) * 4)
	for lo in range(1, 11):
		var sum2: int = 0
		var ok: bool = true
		for r in range(lo, lo + 5):
			var rr: int = 14 if r == 1 else r
			if cnt[rr] == 0:
				ok = false
				break
			sum2 += CardInstance.rank_points_of(rr)
		if ok:
			result = maxi(result, (30 + sum2) * 4)
	return result
