class_name OfferGenerator
extends RefCounted
## Catalogue offers for Databases, Data Packs and shop card slots (GDD 4.6, 7, 11.2).

static func _pick_weighted(job: JobState, stream: StringName, ids: Array, copy_weighted: bool) -> StringName:
	if ids.is_empty():
		return &""
	var weights: Array = []
	for id in ids:
		var w: float = 1.0
		if copy_weighted and Economy.COPY_WEIGHT_HALVING:
			w = pow(0.5, float(job.copies_in_deck(id)))
		weights.append(w)
	return ids[job.rng.weighted_index(stream, weights)]

## Entry ids, never repeating an entry within one offer.
static func generate(job: JobState, count: int, special_pct: int, rarity_weights: Array, stream: StringName,
		copy_weighted: bool = false, exclude: Array = []) -> Array[StringName]:
	var offered: Array[StringName] = []
	for i in count:
		var taken: Array = offered + exclude
		var picked: StringName = &""
		if job.rng.chance(stream, special_pct):
			var rarities: Array[int] = []
			var weights: Array = []
			for r in 3:
				var pool: Array = _special_pool(job, r, taken)
				if not pool.is_empty():
					rarities.append(r)
					weights.append(rarity_weights[r])
			if not rarities.is_empty():
				var ri: int = job.rng.weighted_index(stream, weights)
				picked = _pick_weighted(job, stream, _special_pool(job, rarities[ri], taken), copy_weighted)
		if picked == &"":
			var regulars: Array = []
			for id in CardCatalogue.regular_ids():
				if not taken.has(id):
					regulars.append(id)
			picked = _pick_weighted(job, stream, regulars, copy_weighted)
		offered.append(picked)
	return offered

static func _special_pool(job: JobState, rarity: int, taken: Array) -> Array:
	var out: Array = []
	for id in CardCatalogue.unlocked_specials(job.unlocked_cards, rarity):
		if not taken.has(id):
			out.append(id)
	return out

## One catalogue card for a Salvage pool (GDD 8.3). Returns null when the pool is empty.
static func salvage_card(job: JobState, spec: Dictionary) -> CardInstance:
	var rng: SeededRng = job.rng
	if spec["kind"] == &"regular":
		var rank: int = rng.randi_range(&"salvage", int(spec["rank_lo"]), int(spec["rank_hi"]))
		var suit: int = rng.randi_range(&"salvage", 0, 3)
		return CardInstance.make(job.new_uid(), rank, suit)
	var pool: Array[StringName] = []
	for r in range(int(spec["rarity_lo"]), int(spec["rarity_hi"]) + 1):
		pool.append_array(CardCatalogue.unlocked_specials(job.unlocked_cards, r))
	if pool.is_empty():
		return null
	var id: StringName = pool[rng.randi_range(&"salvage", 0, pool.size() - 1)]
	return CardCatalogue.make_card(id, job.new_uid())
