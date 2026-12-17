class_name RunFlow
extends Control
## Prototype slice: hub → one small server (Level 1) → data reward on breach → hub.
## Shop, later levels and the Pay Scrape prompt stay out of this slice. Pay-nothing is the board's existing commit.

var engine: JobEngine

@onready var _hub: HubScreen = %Hub
@onready var _game: GameplayScreen = %Game
@onready var _reward: RewardPickScreen = %Reward


func _ready() -> void:
	_hub.new_job_pressed.connect(func() -> void: start_job())
	_game.data_offered.connect(_on_data_offered)
	_game.job_ended.connect(_finish)
	_reward.picked.connect(_on_picked)
	_show_hub()


## seed_value < 0 rolls a clock seed. Tests pass a fixed seed.
func start_job(seed_value: int = -1) -> void:
	var seed := seed_value
	if seed < 0:
		seed = int(Time.get_unix_time_from_system())
		if seed <= 0:
			seed = 1
	engine = JobEngine.create({
		"seed": seed,
		"starter_deck": &"standard_issue",
		"unlock_all": false,
	})
	engine.start()
	_reward.visible = false
	_hub.visible = false
	AudioManager.music(&"combat")
	_game.process_mode = Node.PROCESS_MODE_INHERIT
	_game.visible = true
	_game.bind_live(engine)


func _on_data_offered() -> void:
	var cards: Array = engine.job.pending_data.get("cards", [])
	_game.settle_score()
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	_reward.show_offer(cards, _game.last_breach_name)
	_reward.visible = true


func _on_picked(index: int) -> void:
	var events := engine.apply(Commands.pick_data(index))
	if GameEvents.is_rejected(events):
		var cards: Array = []
		if not engine.job.pending_data.is_empty():
			cards = engine.job.pending_data["cards"]
		_reward.show_offer(cards, _game.last_breach_name)
		_reward.visible = true
		return
	_reward.visible = false
	if GameEvents.level_ended(events):
		_finish(GameEvents.level_summary(events, engine.job.level))
		return
	_game.process_mode = Node.PROCESS_MODE_INHERIT
	_game.resume_after_data()


func _finish(summary: Dictionary) -> void:
	_reward.visible = false
	_game.visible = false
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	AudioManager.music(&"hub")
	_hub.show_result(summary)
	_hub.visible = true


func _show_hub() -> void:
	_reward.visible = false
	_game.visible = false
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	_hub.visible = true
	AudioManager.music(&"hub")


