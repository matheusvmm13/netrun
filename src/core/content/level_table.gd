@tool  # DatabaseNode needs the static Database tier table when editing scenes.
class_name LevelTable
extends RefCounted
## Level parameters, Database tiers and generation rules (GDD 6.1, 7, 10).

const FINAL_LEVEL: int = 4

# rule ids: "" none, "rationed_net", "hardened_perimeter", "aegis_adaptive"
# db_tiers: fixed tier list, or {"pool": [tier weights]} drawn per Database.
# main_ice: tiers to place on the Main Server; boss adds Black Ice.
# start_discovered: how many Databases begin known. Demo Jobs hide the rest behind discovery conditions.
static var LEVELS: Array = [
	{"name": "Public Gateway", "target": 300, "boss": false, "rule": &"", "reward": 4, "runs": 4, "discards": 3,
		"db_count": [2, 2], "db_tiers": [1, 1], "db_ice": [0, 1], "main_ice_tiers": [], "black_ice": false,
		"ice_tier_weights": [1, 0, 0], "free_tier1_db": true, "start_discovered": 1},
	{"name": "Transaction Network", "target": 520, "boss": false, "rule": &"rationed_net", "reward": 5, "runs": 4, "discards": 2,
		"db_count": [2, 2], "db_tiers": [1, 2], "db_ice": [1, 2], "main_ice_tiers": [1], "black_ice": false,
		"ice_tier_weights": [1, 1, 0], "free_tier1_db": true, "start_discovered": 1},
	{"name": "Secure Archives", "target": 950, "boss": false, "rule": &"hardened_perimeter", "reward": 6, "runs": 4, "discards": 3,
		"db_count": [2, 3], "db_tiers": {"pool": [1, 1, 1]}, "db_ice": [2, 3], "main_ice_tiers": [2], "black_ice": false,
		"ice_tier_weights": [3, 4, 3], "free_tier1_db": false, "start_discovered": 1},
	{"name": "Central Vault", "target": 1050, "boss": true, "rule": &"aegis_adaptive", "reward": 8, "runs": 4, "discards": 3,
		"db_count": [2, 3], "db_tiers": {"pool": [0, 1, 1]}, "db_ice": [2, 3], "main_ice_tiers": [2], "black_ice": true,
		"ice_tier_weights": [2, 4, 4], "free_tier1_db": false, "start_discovered": 1},
]
## Live demo targets since route version 10. They climb with Daemon picks and Script upgrades.
static var DEMO_TARGETS: Array[int] = [450, 1100, 2300, 3800]
## Live demo Database counts: one accessible node plus two or three hidden nodes.
const DEMO_DB_COUNT: Array = [[3, 3], [3, 3], [4, 4], [4, 4]]

static var REWARD_PER_UNUSED_RUN: int = 2
const HAND_SIZE: int = 8
const MAX_PLAY_CARDS: int = 5
const MAX_DISCARD_CARDS: int = 5
static var SALVAGE_SLOTS: int = 3
const MAX_ICE_PER_TARGET: int = 2
static var SCRAPE_FLOOR_PCT: int = 25
static var MAIN_ICE_COST_CAP_PCT: int = 60
static var SURVIVABILITY_MAX_LOSS_PCT: int = 50

# Database tiers: defense % of target, data cards shown, pick count, regular-card %, rarity weights C/U/R.
static var DB_TIERS: Array = [
	{},
	{"name": "I", "defense_pct": 20, "shown": 3, "special_pct": 25, "rarity_weights": [70, 25, 5]},
	{"name": "II", "defense_pct": 35, "shown": 3, "special_pct": 50, "rarity_weights": [55, 34, 11]},
	{"name": "III", "defense_pct": 55, "shown": 4, "special_pct": 75, "rarity_weights": [42, 38, 20]},
]
const DB_NAMES: Array[String] = ["Archive-7", "Vault-2", "Ledger-X", "Cold-Store", "Mirror-9", "Deep-Index"]

static func level(index: int) -> Dictionary:
	return LEVELS[index - 1]

static func target_of(index: int, pct: int = 100) -> int:
	return IceCatalogue.round5(int(LEVELS[index - 1]["target"]) * pct)

## The target of a Server in this Job.
static func target_for(job: JobState, index: int) -> int:
	return target_of(index, job.target_pct) if job.targets.is_empty() else job.targets[index - 1]

## The level definition with the target scaled by a starter deck's difficulty percentage (100 = as written).
static func level_for(index: int, pct: int) -> Dictionary:
	var ldef: Dictionary = LEVELS[index - 1].duplicate()
	ldef["target"] = target_of(index, pct)
	return ldef

static func defense_of(tier: int, target: int) -> int:
	return IceCatalogue.round5(int(DB_TIERS[tier]["defense_pct"]) * target)
