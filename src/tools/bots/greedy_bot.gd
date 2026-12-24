class_name GreedyBot
extends Bot
## Score-max baseline: always runs the best Hand Score into the Main Server, never discards,
## never pays Scrape, ignores Databases. Buys the most expensive Daemon it can install.

func _init(p_seed: int = 1) -> void:
	super(p_seed)
	bot_name = "greedy"

func level_turn(engine: JobEngine) -> Command:
	var job: JobState = engine.job
	var plays: Array = PlayFinder.best_plays(job, job.level.main, PlayFinder.subsets(PlayFinder.pool(job.level), job.protocols, Protocols.scoring_only(job)))
	return Commands.run(TargetNode.MAIN_ID, PlayFinder.uids(plays[0]["cards"]))

func shop_turn(engine: JobEngine) -> Command:
	if engine.job.rig:
		var j := engine.job
		if j.trace >= 30 and j.creds >= 4 and j.serviced_level != j.level_number:
			return Command.new(&"CoolTrace")
		if not j.hardware.has("filter") and j.hardware.size() < 2 and j.creds >= 6:
			return Command.new(&"BuyHardware", {"id": "filter"})
	var job: JobState = engine.job
	if job.daemons.size() < job.ram:
		var best_slot: int = -1
		var best_price: int = -1
		for i in job.shop.daemon_slots.size():
			var id: StringName = job.shop.daemon_slots[i]
			if id == &"":
				continue
			var price: int = int(DaemonCatalogue.DEFS[id]["price"])
			if price <= job.creds and price > best_price:
				best_price = price
				best_slot = i
		if best_slot >= 0:
			return Commands.buy_daemon(best_slot)
	return Commands.next_level()
