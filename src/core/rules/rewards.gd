class_name Rewards
extends RefCounted
## Demo reward offers. Every source builds the same shape, so one screen and one command serve them all:
## {"source", "operation", "options": [{"card"} | {"daemon"} | {"creds"} | {"trace"}], "cards"}.
## The player takes one option or skips (PickData -1).

## First route version with reward offers and Database categories.
const VERSION := 5
const DOWNLOAD: StringName = &"download"
const OFFER_SIZE := 3
static var CLEAR_SPECIAL_PCT := 50
const JACK_IN_CREDS := 6
const HIDDEN_CREDS := 4
const TRACE_RECOVER := 10
## Server targets as a percentage of the level table. It offsets the extra rewards, so bot win rates
## stay within 5 points of the Phase 0 baseline.
static var TARGET_PCT := 148


static func active(job: JobState) -> bool:
	return job.routes and job.protocols and job.rig and job.route_version >= VERSION


## `cards` mirrors the options when all of them are cards (packs, caches and older Jobs read it).
static func offer(source: StringName, options: Array) -> Dictionary:
	var cards: Array[CardInstance] = []
	for option: Dictionary in options:
		if option.has("card"):
			cards.append(option.card)
	if cards.size() != options.size():
		cards.clear()
	return {"source": source, "operation": DOWNLOAD, "options": options, "cards": cards}


static func card_options(job: JobState, entries: Array[StringName]) -> Array:
	return entries.map(func(id: StringName) -> Dictionary: return {"card": CardCatalogue.make_card(id, job.new_uid())})


static func jack_in(job: JobState) -> Dictionary:
	var entries := OfferGenerator.generate(job, 1, 100, Economy.SHOP_CARD_RARITY_WEIGHTS, &"reward")
	var options := card_options(job, entries)
	var daemon := _pick_daemon(job, &"reward")
	if daemon != &"":
		options.append({"daemon": daemon})
	options.append({"creds": JACK_IN_CREDS})
	return offer(&"jack_in", options)


static func server_clear(job: JobState) -> Dictionary:
	var entries := OfferGenerator.generate(job, OFFER_SIZE, CLEAR_SPECIAL_PCT,
		Economy.SHOP_CARD_RARITY_WEIGHTS, &"reward", true)
	return offer(&"clear", card_options(job, entries))


## Visible: special cards. Encrypted: a Daemon. Hidden: Creds or Trace recovery.
## extra_data (Wide Net) adds special cards. Before route version 9 only Visible Databases used it.
static func database(job: JobState, target: TargetNode, extra_data: int) -> Dictionary:
	var creds := HIDDEN_CREDS + target.tier
	var tdef: Dictionary = LevelTable.DB_TIERS[target.tier]
	var options: Array = []
	match target.category:
		TargetNode.ENCRYPTED:
			var daemon := _pick_daemon(job, &"data")
			if daemon != &"" and job.daemons.size() < job.ram:
				options = [{"daemon": daemon}]
			else:
				options = [{"creds": creds}]
		TargetNode.HIDDEN:
			options = [{"creds": creds}, {"trace": TRACE_RECOVER}]
	var shown := extra_data if job.route_version >= DemoPool.VERSION else 0
	if options.is_empty():
		shown = int(tdef["shown"]) + extra_data
	var entries := OfferGenerator.generate(job, shown, 100, tdef["rarity_weights"], &"data")
	return offer(&"database", options + card_options(job, entries))


static func _pick_daemon(job: JobState, stream: StringName) -> StringName:
	var pool: Array[StringName] = []
	for id in DaemonCatalogue.ids():
		if job.unlocked_daemons.has(id) and not job.daemons.has(id):
			pool.append(id)
	if pool.is_empty():
		return &""
	return pool[job.rng.randi_range(stream, 0, pool.size() - 1)]
