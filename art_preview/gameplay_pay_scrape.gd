@tool
extends Control
## Preview of the Pay Scrape moment: the screen enters its post-commit state (one run spent, Run and Discard locked) and the
## prompt reads the same runs-left number as the rail.

@onready var _screen: GameplayScreen = $Screen
@onready var _prompt: PayScrapePrompt = $Prompt


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	await get_tree().process_frame
	_prompt.set_runs_left(_screen.begin_pay_scrape())
