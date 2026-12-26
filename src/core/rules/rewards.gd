class_name Rewards
extends RefCounted
## Demo reward offers. Every source builds the same shape, so one screen and one command serve them all:
## {"source", "operation", "options": [{"card"} | {"daemon"} | {"script"} | {"creds"} | {"trace"}], "cards"}.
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
	if ScriptUpgrades.active(job):
		return offer(&"jack_in", _daemon_options(job))
	var entries := OfferGenerator.generate(job, 1, 100, Economy.SHOP_CARD_RARITY_WEIGHTS, &"reward")
	var options := card_options(job, entries)
	var daemon := _pick_daemon(job, &"reward")
	if daemon != &"":
		options.append({"daemon": daemon})
	options.append({"creds": JACK_IN_CREDS})
	return offer(&"jack_in", options)


## Since route version 10 a clear offers two cards or an upgrade to the most played Script. The clear before the
## Market offers Daemons instead while a RAM slot is free.
static func server_clear(job: JobState) -> Dictionary:
	if ScriptUpgrades.active(job) and job.level_number == NetworkRoutes.MARKET_AFTER_LEVEL and job.daemons.size() < job.ram:
		return offer(&"clear", _daemon_options(job))
	var upgrade := ScriptUpgrades.can_upgrade(job)
	var entries := OfferGenerator.generate(job, OFFER_SIZE - 1 if upgrade else OFFER_SIZE, CLEAR_SPECIAL_PCT,
		Economy.SHOP_CARD_RARITY_WEIGHTS, &"reward", true)
	var options := card_options(job, BuildFit.steer_cards(job, entries, &"reward"))
	if upgrade:
		options.append({"script": ScriptUpgrades.favourite(job)})
	return offer(&"clear", options)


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
	return offer(&"database", options + card_options(job, BuildFit.steer_cards(job, entries, &"data")))


## Up to three different Daemons the player does not have.
static func _daemon_options(job: JobState) -> Array:
	var options: Array = []
	var taken: Array[StringName] = []
	for i in OFFER_SIZE:
		var id := _build_daemon(job, i, taken)
		if id == &"":
			id = _pick_daemon(job, &"reward", taken)
		if id == &"":
			break
		taken.append(id)
		options.append({"daemon": id})
	return options


## Jack In shows one Daemon for each build. Later offers open with one that fits the build so far.
static func _build_daemon(job: JobState, slot: int, taken: Array[StringName]) -> StringName:
	if not BuildFit.active(job):
		return &""
	var pool: Array[StringName] = []
	for id in DaemonCatalogue.ids():
		if not job.unlocked_daemons.has(id) or job.daemons.has(id) or taken.has(id):
			continue
		if BuildFit.lean(job) == &"":
			if DaemonCatalogue.def(id).get("family", &"") == BuildFit.FAMILIES[slot]:
				pool.append(id)
		elif slot == 0 and BuildFit.daemon_fits(job, id):
			pool.append(id)
	return &"" if pool.is_empty() else pool[job.rng.randi_range(&"reward", 0, pool.size() - 1)]


static func _pick_daemon(job: JobState, stream: StringName, taken: Array[StringName] = []) -> StringName:
	var pool: Array[StringName] = []
	for id in DaemonCatalogue.ids():
		if job.unlocked_daemons.has(id) and not job.daemons.has(id) and not taken.has(id):
			pool.append(id)
	if pool.is_empty():
		return &""
	return pool[job.rng.randi_range(stream, 0, pool.size() - 1)]
