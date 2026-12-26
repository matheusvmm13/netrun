class_name Commands
extends RefCounted
## Typed factories for every command the engine accepts.

const SELECT_TARGET: StringName = &"SelectTarget"
const RUN: StringName = &"Run"
const PAY_SCRAPE: StringName = &"PayScrape"
const DISCARD: StringName = &"Discard"
const PICK_DATA: StringName = &"PickData"
const BUY_DAEMON: StringName = &"BuyDaemon"
const BUY_CARD: StringName = &"BuyCard"
const BUY_PACK: StringName = &"BuyPack"
const BUY_UPGRADE: StringName = &"BuyUpgrade"
const SELL_DAEMON: StringName = &"SellDaemon"
const PURGE: StringName = &"Purge"
const REROLL: StringName = &"Reroll"
const REORDER_DAEMONS: StringName = &"ReorderDaemons"
const CHOOSE_ROUTE: StringName = &"ChooseRoute"
const GO_DEEPER: StringName = &"GoDeeper"
const NEXT_LEVEL: StringName = &"NextLevel"
const ABANDON: StringName = &"Abandon"

static func select_target(target_id: int) -> Command:
	return Command.new(SELECT_TARGET, {"target": target_id})

## card_uids is the play order (hand cards left to right, then Salvage cards).
static func run(target_id: int, card_uids: Array) -> Command:
	return Command.new(RUN, {"target": target_id, "cards": card_uids.duplicate()})

## An explicit empty list means Skip all. Older replays omit this key and pay after the run.
static func run_with_scrape(target_id: int, card_uids: Array, ice_uids: Array) -> Command:
	return Command.new(RUN, {"target": target_id, "cards": card_uids.duplicate(), "pre_scrape": ice_uids.duplicate()})

## The same Run with the result of its timing game (TimingRules.RESULTS).
static func with_timing(command: Command, result: StringName) -> Command:
	command.args["timing"] = result
	return command

static func pay_scrape(ice_uids: Array) -> Command:
	return Command.new(PAY_SCRAPE, {"ice": ice_uids.duplicate()})

static func discard(card_uids: Array) -> Command:
	return Command.new(DISCARD, {"cards": card_uids.duplicate()})

## index -1 skips the data reward.
static func pick_data(index: int) -> Command:
	return Command.new(PICK_DATA, {"index": index})

static func buy_daemon(slot: int) -> Command:
	return Command.new(BUY_DAEMON, {"slot": slot})

static func buy_card(slot: int) -> Command:
	return Command.new(BUY_CARD, {"slot": slot})

static func buy_pack() -> Command:
	return Command.new(BUY_PACK)

## Upgrades the most played Script.
static func buy_upgrade() -> Command:
	return Command.new(BUY_UPGRADE)

static func sell_daemon(index: int) -> Command:
	return Command.new(SELL_DAEMON, {"index": index})

static func purge(card_uid: int) -> Command:
	return Command.new(PURGE, {"card": card_uid})

static func reroll() -> Command:
	return Command.new(REROLL)

static func reorder_daemons(order: Array) -> Command:
	return Command.new(REORDER_DAEMONS, {"order": order.duplicate()})

static func choose_route(id: String) -> Command:
	return Command.new(CHOOSE_ROUTE, {"id": id})

static func go_deeper() -> Command:
	return Command.new(GO_DEEPER)

static func next_level() -> Command:
	return Command.new(NEXT_LEVEL)

static func abandon() -> Command:
	return Command.new(ABANDON)
