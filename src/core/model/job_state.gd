class_name JobState
extends RefCounted

enum Phase { LEVEL, AWAITING_PAYMENT, AWAITING_DATA, SHOP, WON, LOST, ROUTE }

var pilot := false
var protocols := false
var rig := false
var routes := false
var route_version := 1
var route_history: Array[String] = []
var trace := 0
var hardware: Array[String] = []
var serviced_level := -1
var seed_value: int = 1
var rng: SeededRng = null
var phase: int = Phase.LEVEL
var starter_deck: StringName = &"standard_issue"
## Level targets as a percentage of the table (starter deck difficulty).
var target_pct: int = 100
## Server targets fixed for this Job. Empty means the level table times target_pct.
var targets: Array[int] = []
## Unlocked catalogue entries and Daemons: id -> true.
var unlocked_cards: Dictionary = {}
var unlocked_daemons: Dictionary = {}

var deck: Array[CardInstance] = []
var daemons: Array[StringName] = []
var ram: int = Economy.RAM
## Script upgrades bought or picked, and Runs of each Script: combination id -> count.
var script_levels: Dictionary = {}
var script_plays: Dictionary = {}
var creds: int = 4
var purge_count: int = 0
var next_uid: int = 1
var level_number: int = 0
var level: LevelState = null
var levels_cleared: int = 0
## Sum of clear rewards. Spending Creds does not lower it.
var clear_rewards: int = 0

var shop: ShopState = null
## Pending data choice: {"source": &"database"|&"pack"|&"cache", "cards": Array[CardInstance]}.
var pending_data: Dictionary = {}
## Pending Scrape payment: {"computation": RunComputation, "target_id": int, "cards": Array}.
var pending_run: Dictionary = {}

var action_log: Array = []

func new_uid() -> int:
	var u: int = next_uid
	next_uid += 1
	return u

func has_daemon(daemon_id: StringName) -> bool:
	return daemons.has(daemon_id)

func copies_in_deck(entry_id: StringName) -> int:
	var n: int = 0
	for c in deck:
		if c.entry_id == entry_id:
			n += 1
	return n

func is_over() -> bool:
	return phase == Phase.WON or phase == Phase.LOST

func rep_earned() -> int:
	var r: int = levels_cleared * Economy.REP_PER_LEVEL
	if phase == Phase.WON:
		r += Economy.REP_BOSS_BONUS
	return r
