class_name ScoreCascade
extends Control
## Overlay for the scoring cascade. Shows operators and running Points / Mult.
## The product stays hidden until slam().

@onready var _operator: Label = $Operator
@onready var _source: Label = $Source
@onready var _running: Label = $Running
@onready var _slam: Label = $Slam
@onready var _hint: Label = $Hint


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	_slam.hide()


func show_beat(beat: Dictionary) -> void:
	show()
	_slam.hide()
	_operator.show()
	_source.show()
	_running.show()
	_operator.text = str(beat.get("operator", ""))
	_source.text = str(beat.get("source", ""))
	_running.text = str(beat.get("running", ""))
	_hint.text = "Space   /   Skip"
	var loud := bool(beat.get("loud", false))
	_operator.add_theme_font_size_override("font_size", 42 if loud else 26)
	_operator.add_theme_color_override("font_color", DemoPalette.GOLD if loud else DemoPalette.TEAL)
	_running.add_theme_color_override("font_color", DemoPalette.CREAM)
	if loud:
		Juice.pulse(_operator, 1.22, 0.22)
		AudioManager.sfx(&"score_pop")
	else:
		Juice.pulse(_operator, 1.08, 0.12)


func show_slam(power: int, loud: bool) -> void:
	show()
	_operator.hide()
	_source.hide()
	_running.hide()
	_slam.show()
	_slam.text = "%d Power" % power
	_slam.add_theme_font_size_override("font_size", 48 if loud else 36)
	_slam.add_theme_color_override("font_color", DemoPalette.GOLD)
	_hint.text = "Space   /   Skip"
	Juice.pulse(_slam, 1.18 if loud else 1.08, 0.24)
	AudioManager.sfx(&"score_pop")


func hide_cascade() -> void:
	hide()
	_slam.hide()
