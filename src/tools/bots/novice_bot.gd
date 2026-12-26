class_name NoviceBot
extends Bot
## First-jobs player model. Reads combinations but not ICE or card effects: it ranks plays by the printed
## combination (points x mult), sometimes plays the second or third best, keeps pairs and throws the rest when the
## hand is weak, cracks an unguarded Database when the printed score covers its defense, pays Scrape on a whim and buys the priciest Points or Mult Daemon it can afford.

## Daemons whose text plainly says Points or Mult; a new player buys those first.
const SCORING_HOOKS: Array[StringName] = [&"add_mult", &"add_points", &"add_mult_if_pair", &"add_mult_per_suit", &"x_mult",
	&"add_mult_if_family", &"add_mult_per_play", &"add_points_per_suit", &"x_mult_if_upgraded", &"protocol_extra"]

var miss_pct: int = 15
var discard_pct: int = 85
var database_pct: int = 50
var pay_pct: int = 25
## How much the "fits your build" tag draws a new player.
const FIT_BONUS := 5

var data_skip_pct: int = 20
var daemon_buy_pct: int = 85
var card_buy_pct: int = 25
var upgrade_buy_pct: int = 50

func _init(p_seed: int = 1) -> void:
	super(p_seed)
	bot_name = "novice"

func _roll(pct: int) -> bool:
	return rng.bounded(100) < pct

func _ranked(level: LevelState, protocols: bool, scoring_only: bool, job: JobState = null) -> Array:
	var cands: Array = PlayFinder.subsets(PlayFinder.pool(level), protocols, scoring_only, job)
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["estimate"] > b["estimate"])
	return cands

func level_turn(engine: JobEngine) -> Command:
	var job: JobState = engine.job
	var level: LevelState = job.level
	var cands: Array = _ranked(level, job.protocols, Protocols.scoring_only(job), job)
	var best: Dictionary = cands[0]
	if level.discards_left > 0 and int(best["combo"]) <= Combos.TWO_PAIR and _roll(discard_pct):
		var drop: Array = _novice_discard(level.hand, best, job.protocols)
		if not drop.is_empty():
			return Commands.discard(PlayFinder.uids(drop))
	var index: int = 0
	if _roll(miss_pct):
		index = rng.bounded(mini(3, cands.size()))
	var target_id: int = TargetNode.MAIN_ID
	var reachable: Array = level.live_databases().filter(func(d: TargetNode) -> bool:
		return d.ice.is_empty() and int(cands[index]["estimate"]) >= d.defense)
	if not reachable.is_empty() and _roll(database_pct):
		target_id = reachable[rng.bounded(reachable.size())].uid
	return Commands.run(target_id, PlayFinder.uids(cands[index]["cards"]))

## A new player chases an obvious Flush or Straight draw and otherwise keeps pairs and throws the rest.
func _novice_discard(hand: Array, best: Dictionary, protocols: bool) -> Array:
	var keep: Array = []
	var combo: int = int(best["combo"])
	var by_suit: Dictionary = {}
	for c: CardInstance in hand:
		by_suit[c.suit] = by_suit.get(c.suit, 0) + 1
	for suit in by_suit:
		if by_suit[suit] >= 4:
			keep = hand.filter(func(c: CardInstance) -> bool: return c.suit == suit)
	if keep.is_empty():
		for lo in range(1, 11):
			var window: Array = []
			var seen: Dictionary = {}
			for c: CardInstance in hand:
				var r: int = 1 if c.rank == 14 and lo == 1 else c.rank
				if r >= lo and r <= lo + 4 and not seen.has(r):
					seen[r] = true
					window.append(c)
			if window.size() >= 4:
				keep = window
				break
	if keep.is_empty():
		keep = _scoring_cards(best["cards"], protocols)
	var spare: Array = hand.filter(func(c: CardInstance) -> bool: return not keep.has(c))
	spare.sort_custom(func(a: CardInstance, b: CardInstance) -> bool: return a.points() < b.points())
	return spare.slice(0, mini(LevelTable.MAX_DISCARD_CARDS, spare.size()))

func _scoring_cards(cards: Array, protocols: bool) -> Array:
	var cr: ComboResult = Protocols.evaluate(cards) if protocols else HandEvaluator.evaluate(cards)
	var out: Array = []
	for i in cr.scoring:
		out.append(cards[i])
	return out

func choose_payment(engine: JobEngine) -> Array:
	var job: JobState = engine.job
	var comp: RunComputation = job.pending_run["computation"]
	var target: TargetNode = job.level.target(int(job.pending_run["target_id"]))
	if not _roll(pay_pct):
		return []
	var payable: Array[IceInstance] = ScrapeRules.payable_ice(job, comp, target)
	payable.sort_custom(func(a: IceInstance, b: IceInstance) -> bool: return a.scrape_cost < b.scrape_cost)
	return [payable[0].uid]

## Same whim as choose_payment: now and then, scrape the cheapest ICE the Script can afford.
func choose_scrape(engine: JobEngine, target: TargetNode, card_uids: Array) -> Array:
	var job: JobState = engine.job
	if not _roll(pay_pct):
		return []
	var cards: Array = card_uids.map(func(uid: int) -> CardInstance: return job.level.find_play_card(uid))
	var budget: RunComputation = ScrapeRules.budget(job, target, cards)
	var affordable: Array = target.ice.filter(func(i: IceInstance) -> bool:
		return ScrapeRules.total_cost(job, budget, [i]) <= budget.hand_score)
	affordable.sort_custom(func(a: IceInstance, b: IceInstance) -> bool: return a.scrape_cost < b.scrape_cost)
	return [] if affordable.is_empty() else [affordable[0].uid]

## Takes the card that looks strongest: any card with an effect first, then the highest rank.
func choose_data(engine: JobEngine) -> int:
	if _roll(data_skip_pct):
		return -1
	var options: Array = engine.job.pending_data["options"]
	var best: int = 0
	var best_value: int = -1
	for i in options.size():
		var value: int = _option_value(options[i], engine.job)
		if value > best_value:
			best_value = value
			best = i
	return best

## A new player likes a Daemon best (a plain Points or Mult one first), then a Script upgrade, then a card with an
## effect, then high ranks.
func _option_value(option: Dictionary, job: JobState) -> int:
	if option.has("daemon"):
		# Before Script upgrades no offer held two Daemons.
		var def: Dictionary = DaemonCatalogue.def(option.daemon)
		return 24 + (int(def["price"]) if SCORING_HOOKS.has(def["hook"]) else 0) \
			+ (FIT_BONUS if BuildFit.active(job) and BuildFit.daemon_fits(job, option.daemon) else 0)
	if option.has("script"):
		return 20 + (10 if BuildFit.active(job) else 0)
	if option.has("card"):
		var c: CardInstance = option.card
		return c.points() + (12 if c.has_effect() else 0) + (FIT_BONUS if BuildFit.active(job) and BuildFit.card_fits(job, c.rank, c.suit) else 0)
	return int(option.get("creds", option.get("trace", 0)))


func shop_turn(engine: JobEngine) -> Command:
	if engine.job.rig:
		var j := engine.job
		if j.trace >= 30 and j.creds >= 4 and j.serviced_level != j.level_number:
			return Command.new(&"CoolTrace")
		if not j.hardware.has("filter") and j.hardware.size() < 2 and j.creds >= 6:
			return Command.new(&"BuyHardware", {"id": "filter"})
	var job: JobState = engine.job
	var shop: ShopState = job.shop
	if job.daemons.size() < job.ram and _roll(daemon_buy_pct):
		var pick: int = -1
		var pick_price: int = -1
		for i in shop.daemon_slots.size():
			var id: StringName = shop.daemon_slots[i]
			var price: int = int(DaemonCatalogue.def(id)["price"]) if id != &"" else 999
			if id != &"" and not SCORING_HOOKS.has(DaemonCatalogue.def(id)["hook"]):
				price = 999
			if price <= job.creds and price > pick_price:
				pick = i
				pick_price = price
		if pick >= 0:
			return Commands.buy_daemon(pick)
	if _can_buy_upgrade(job) and _roll(upgrade_buy_pct):
		return Commands.buy_upgrade()
	for i in shop.card_slots.size():
		var id2: StringName = shop.card_slots[i]
		if id2 != &"" and Economy.card_price(id2) <= job.creds and _roll(card_buy_pct):
			return Commands.buy_card(i)
	return Commands.next_level()
