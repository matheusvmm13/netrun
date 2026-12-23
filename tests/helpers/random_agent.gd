class_name RandomAgent
extends RefCounted
## Picks a legal-ish random command for the current phase; used by the property and replay tests.
## Invalid picks are fine: the engine rejects them without changing state.

var rng := RandomNumberGenerator.new()

func _init(p_seed: int = 1) -> void:
	rng.seed = p_seed

func _pick_cards(pool: Array, max_n: int) -> Array:
	var shuffled: Array = pool.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = tmp
	var n: int = rng.randi_range(1, mini(max_n, shuffled.size()))
	return shuffled.slice(0, n).map(func(c: CardInstance) -> int: return c.uid)

func next_command(eng: JobEngine) -> Command:
	var job: JobState = eng.job
	match job.phase:
		JobState.Phase.LEVEL:
			var level: LevelState = job.level
			if level.discards_left > 0 and rng.randf() < 0.2 and not level.hand.is_empty():
				return Commands.discard(_pick_cards(level.hand, 5))
			var targets: Array = [level.main]
			for db in level.databases:
				if not db.consumed:
					targets.append(db)
			var target: TargetNode = targets[rng.randi_range(0, targets.size() - 1)]
			var pool: Array = level.hand + level.salvage
			return Commands.run(target.uid, _pick_cards(pool, 5))
		JobState.Phase.AWAITING_PAYMENT:
			var preview: Dictionary = PreviewBuilder.build_for_cards(job, job.level.target(int(job.pending_run["target_id"])),
				job.pending_run["computation"].cards)
			var options: Array = preview["options"]
			return Commands.pay_scrape(options[rng.randi_range(0, options.size() - 1)]["paid_uids"])
		JobState.Phase.AWAITING_DATA:
			var cards: Array = job.pending_data.get("cards", [])
			var top: int = 0 if cards.is_empty() else cards.size() - 1
			return Commands.pick_data(rng.randi_range(-1, top))
		JobState.Phase.SHOP:
			var roll: float = rng.randf()
			if roll < 0.2:
				return Commands.buy_daemon(rng.randi_range(0, 1))
			if roll < 0.4:
				return Commands.buy_card(rng.randi_range(0, 2))
			if roll < 0.5:
				return Commands.reroll()
			if roll < 0.55:
				return Commands.buy_pack()
			if roll < 0.62:
				return Commands.purge(job.deck[rng.randi_range(0, job.deck.size() - 1)].uid)
			if roll < 0.7 and not job.daemons.is_empty():
				return Commands.sell_daemon(rng.randi_range(0, job.daemons.size() - 1))
			return Commands.next_level()
	return Commands.abandon()
