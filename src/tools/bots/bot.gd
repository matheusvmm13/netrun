class_name Bot
extends RefCounted
## Base class for simulation bots. A bot only reads the engine state and returns Commands.

var bot_name: String = "bot"
var rng: Pcg32 = Pcg32.new()

func _init(p_seed: int = 1) -> void:
	rng.seed_with(p_seed, 77)

func level_turn(_engine: JobEngine) -> Command:
	return Commands.abandon()

func choose_payment(_engine: JobEngine) -> Array:
	return []

func choose_data(engine: JobEngine) -> int:
	var kind := str(engine.job.pending_data.get("kind", "cards"))
	if kind in ["daemon", "creds", "trace"]:
		return 0
	return 0

func shop_turn(_engine: JobEngine) -> Command:
	return Commands.next_level()
