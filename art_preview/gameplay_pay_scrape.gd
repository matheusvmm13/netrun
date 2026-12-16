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
	_prompt.choice_changed.connect(_update_option)
	_prompt.pay_confirmed.connect(_confirm)
	_prompt.pay_nothing.connect(_confirm)
	_update_option()


func _update_option() -> void:
	_prompt.show_option(_screen.preview_scrape(_prompt.paid_rows()))


func _confirm(rows: Array[int] = []) -> void:
	_screen.resolve_run(rows)
	_prompt.hide()
	$Scrim.hide()
