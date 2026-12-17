@tool
extends Control
## Preview of the Pay Scrape moment: the screen opens its InteractionWindow with the hosted prompt
## (one run spent, Run and Discard locked). The prompt reads the same runs-left number as the pad.

@onready var _screen: GameplayScreen = $Screen


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	await get_tree().process_frame
	_screen.begin_pay_scrape()
