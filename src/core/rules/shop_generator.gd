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
		if int(DaemonCatalogue.def(id)["rarity"]) != rarity:
			continue
		if not job.unlocked_daemons.has(id) or job.daemons.has(id) or taken.has(id):
			continue
		pool.append(id)
	return pool

static func card_offers(job: JobState, count: int) -> Array[StringName]:
	return OfferGenerator.generate(job, count, Economy.SHOP_CARD_SPECIAL_PCT, Economy.SHOP_CARD_RARITY_WEIGHTS, &"shop", true)

## Version 3 unlocks one Hardware choice per visit. Older Jobs keep all offers.
static func hardware_offers(job: JobState) -> Array:
	if not job.rig:
		return []
	if not job.routes or job.route_version < 3:
		return RigRules.HARDWARE.keys()
	return ["filter", "buffer", "ram"].slice(0, job.level_number)


static func fill(job: JobState, shop: ShopState) -> void:
	# Draw the same stock as v2 so subsequent seeded visits stay comparable.
	shop.daemon_slots = daemon_offers(job, Economy.DAEMON_SLOTS)
	shop.card_slots = card_offers(job, Economy.CARD_SLOTS)
	if job.routes and job.route_version >= 3:
		if job.level_number == 1:
			shop.daemon_slots = shop.daemon_slots.slice(0, 1)
		if job.level_number <= 2 and not BuildFit.active(job):
			shop.card_slots = shop.card_slots.slice(0, 1)
	BuildFit.steer_cards(job, shop.card_slots, &"shop")
	_steer_daemon(job, shop)


## One Daemon in the Market fits the build, when there is one left.
static func _steer_daemon(job: JobState, shop: ShopState) -> void:
	if not BuildFit.active(job) or shop.daemon_slots.is_empty() \
			or shop.daemon_slots.any(func(id: StringName) -> bool: return id != &"" and BuildFit.daemon_fits(job, id)):
		return
	var pool := DaemonCatalogue.ids().filter(func(id: StringName) -> bool:
		return job.unlocked_daemons.has(id) and not job.daemons.has(id) and BuildFit.daemon_fits(job, id))
	if not pool.is_empty():
		shop.daemon_slots[0] = pool[job.rng.randi_range(&"shop", 0, pool.size() - 1)]


static func reroll(job: JobState, shop: ShopState) -> void:
	fill(job, shop)


static func purge_price(job: JobState) -> int:
	return Economy.PURGE_PRICE + Economy.PURGE_PRICE_STEP * job.purge_count


## Why the Market cannot Purge right now, or an empty string. The price is checked separately.
static func purge_block(job: JobState) -> String:
	return "%d cards is the minimum" % Economy.MIN_DECK_SIZE if job.deck.size() <= Economy.MIN_DECK_SIZE else ""
