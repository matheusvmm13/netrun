class_name Bot
extends RefCounted
## Base class for simulation bots. A bot only reads the engine state and returns Commands.

var bot_name: String = "bot"
var rng: Pcg32 = Pcg32.new()
## How often this bot hits the timing game, in percent. All zero means that it never taps.
var tap_green := 0
var tap_gold := 0
var tap_miss := 0
## Its own dice, so timing does not change what the bot plays.
var _tap_rng: Pcg32 = Pcg32.new()
## Targets whose ICE effects this bot has seen, as "server:target".
var _read_targets: Dictionary = {}

func _init(p_seed: int = 1) -> void:
	rng.seed_with(p_seed, 77)
	_tap_rng.seed_with(p_seed, 78)

func level_turn(_engine: JobEngine) -> Command:
	return Commands.abandon()

func tap() -> StringName:
	var roll := _tap_rng.range_int(1, 100)
	for pair: Array in [[TimingRules.GOLD, tap_gold], [TimingRules.GREEN, tap_green], [TimingRules.MISS, tap_miss]]:
		if roll <= pair[1]:
			return pair[0]
		roll -= pair[1]
	return TimingRules.NONE

## The demo keeps ICE effects unread until a Run reaches that target. Names and Scrape costs are always shown.
func mark_read(job: JobState, target: TargetNode) -> void:
	_read_targets["%d:%d" % [job.level.index, target.uid]] = true

## The target as a player knows it while choosing a Script.
func as_read(job: JobState, target: TargetNode) -> TargetNode:
	if not job.protocols or target.ice.is_empty() or _read_targets.has("%d:%d" % [job.level.index, target.uid]):
		return target
	var seen := TargetNode.new()
	seen.uid = target.uid
	seen.is_main = target.is_main
	seen.defense = target.defense
	seen.tier = target.tier
	for ice in target.ice:
		var blank := IceInstance.new()
		blank.uid = ice.uid
		blank.ice_id = ice.ice_id
		blank.tier = ice.tier
		blank.scrape_cost = ice.scrape_cost
		seen.ice.append(blank)
	return seen

## ICE uids to destroy before a Run (protocol Jobs).
func choose_scrape(_engine: JobEngine, _target: TargetNode, _card_uids: Array) -> Array:
	return []

## A copy of the target with some ICE destroyed.
static func without(target: TargetNode, removed: Array) -> TargetNode:
	var rest := TargetNode.new()
	rest.uid = target.uid
	rest.is_main = target.is_main
	rest.defense = target.defense
	rest.tier = target.tier
	for ice in target.ice:
		if not removed.has(ice):
			rest.ice.append(ice)
	return rest

func choose_payment(_engine: JobEngine) -> Array:
	return []

func choose_data(_engine: JobEngine) -> int:
	return 0

func shop_turn(_engine: JobEngine) -> Command:
	return Commands.next_level()

static func _can_buy_upgrade(job: JobState) -> bool:
	return ScriptUpgrades.can_upgrade(job) and job.shop.upgrade_available and job.creds >= ScriptUpgrades.PRICE
