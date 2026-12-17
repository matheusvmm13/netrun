class_name InPcSample
extends RefCounted
## Sample job for the gameplay mockup, built from the real catalogues and the engine's own state classes so that every
## previewed number is the engine's: Level 2 "NightMarket Core" (target 520, Rationed Net), Daemon Cache Line, Archive-7
## (tier II) behind Tripwire and Tarpit, Vault-2 (tier I) with no ICE and a Main Server behind a Sentry.

const LEVEL_TARGET := 520
const ARCHIVE_UID := 1
const VAULT_UID := 2
const CACHE_UID := 3


static func make() -> Dictionary:
	var job := JobState.new()
	job.seed_value = 1
	job.rng = SeededRng.new(1)
	job.unlocked_cards = Unlocks.cards()
	job.unlocked_daemons = Unlocks.daemons()
	job.creds = 12
	job.daemons.append(&"cache_line")
	job.daemons.append(&"laundromat")
	var level := LevelState.new()
	level.index = 2
	level.level_name = "NightMarket Core"
	level.rule = &"rationed_net"
	level.target_score = LEVEL_TARGET
	level.score = 240
	level.runs_total = 4
	level.runs_left = 3
	level.discards_total = 2
	level.discards_left = 1
	level.main = TargetNode.new()
	level.main.is_main = true
	level.main.node_name = level.level_name
	level.main.ice.append(_ice(&"sentry", 102))
	var archive := _database(ARCHIVE_UID, "Archive-7", 2)
	archive.ice.append(_ice(&"tripwire", 100))
	archive.ice.append(_ice(&"tarpit", 101))
	var vault := _database(VAULT_UID, "Vault-2", 1)
	var cache := _database(CACHE_UID, "Cache-9", 3)
	cache.ice.append(_ice(&"sentry", 103))
	level.databases.append(archive)
	level.databases.append(vault)
	level.databases.append(cache)
	level.selected_target = ARCHIVE_UID
	job.level = level
	return {"job": job, "level": level, "archive": archive, "vault": vault, "cache": cache}


static func _database(uid: int, node_name: String, tier: int) -> TargetNode:
	var t := TargetNode.new()
	t.uid = uid
	t.tier = tier
	t.node_name = node_name
	t.defense = LevelTable.defense_of(tier, LEVEL_TARGET)
	return t


## Mid-run mock piles: the staged hand becomes level.hand; draw starts at 27 and discard at 5.
static func seed_mid_run_piles(board: HandBoard, job: JobState, level: LevelState) -> void:
	level.hand_size = LevelTable.HAND_SIZE
	level.hand.clear()
	level.draw_pile.clear()
	level.discard_pile.clear()
	var used: Dictionary = {}
	var next_uid := 1
	for card in board.cards():
		var uid := board.uid_of(card)
		next_uid = maxi(next_uid, uid + 1)
		var inst: CardInstance = card.to_instance(uid)
		level.hand.append(inst)
		used[inst.entry_id] = true
	for spec in ["2S", "3H", "4D", "5C", "6S"]:
		var discarded := CardInstance.parse(spec, next_uid)
		next_uid += 1
		level.discard_pile.append(discarded)
		used[discarded.entry_id] = true
	for id in CardCatalogue.regular_ids():
		if used.has(id):
			continue
		level.draw_pile.append(CardCatalogue.make_card(id, next_uid))
		next_uid += 1
		if level.draw_pile.size() >= 27:
			break
	var pile: Array = []
	for c in level.draw_pile:
		pile.append(c)
	job.rng.shuffle(&"shuffle", pile)
	level.draw_pile.clear()
	for c in pile:
		level.draw_pile.append(c)


static func _ice(ice_id: StringName, uid: int) -> IceInstance:
	var def: Dictionary = IceCatalogue.DEFS[ice_id]
	var i := IceInstance.new()
	i.uid = uid
	i.ice_id = ice_id
	i.ice_name = def["name"]
	i.tier = int(def["tier"])
	i.scrape_cost = IceCatalogue.scrape_cost(ice_id, LEVEL_TARGET)
	for sub: Dictionary in def["subs"]:
		i.subs.append(sub.duplicate())
	return i
