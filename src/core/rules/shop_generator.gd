class_name ShopGenerator
extends RefCounted
## Shop stock (GDD 11.2).

static func daemon_offers(job: JobState, count: int, exclude: Array = []) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in count:
		var rarities: Array[int] = []
		var weights: Array = []
		for r in 3:
			if not _pool(job, r, out + exclude).is_empty():
				rarities.append(r)
				weights.append(Economy.DAEMON_RARITY_WEIGHTS[r])
		if rarities.is_empty():
			out.append(&"")
			continue
		var r_pick: int = rarities[job.rng.weighted_index(&"shop", weights)]
		var pool: Array = _pool(job, r_pick, out + exclude)
		out.append(pool[job.rng.randi_range(&"shop", 0, pool.size() - 1)])
	return out

static func _pool(job: JobState, rarity: int, taken: Array) -> Array:
	var pool: Array = []
	for id in DaemonCatalogue.ids():
		if int(DaemonCatalogue.DEFS[id]["rarity"]) != rarity:
			continue
		if not job.unlocked_daemons.has(id) or job.daemons.has(id) or taken.has(id):
			continue
		pool.append(id)
	return pool

static func card_offers(job: JobState, count: int) -> Array[StringName]:
	return OfferGenerator.generate(job, count, Economy.SHOP_CARD_SPECIAL_PCT, Economy.SHOP_CARD_RARITY_WEIGHTS, &"shop", true)

static func fill(job: JobState, shop: ShopState) -> void:
	shop.daemon_slots = daemon_offers(job, Economy.DAEMON_SLOTS)
	shop.card_slots = card_offers(job, Economy.CARD_SLOTS)

static func reroll(job: JobState, shop: ShopState) -> void:
	shop.daemon_slots = daemon_offers(job, Economy.DAEMON_SLOTS)
	shop.card_slots = card_offers(job, Economy.CARD_SLOTS)

static func purge_price(job: JobState) -> int:
	return Economy.PURGE_PRICE + Economy.PURGE_PRICE_STEP * job.purge_count
