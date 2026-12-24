class_name ScoreCascade
extends Control
## Overlay for the scoring cascade. Shows operators and running Points / Mult.
## The product stays hidden until slam().

@onready var _operator: Label = $Operator
@onready var _source: Label = $Source
@onready var _running: Label = $Running
@onready var _slam: Label = $Slam
@onready var _hint: Label = $Hint
@onready var _stamp: Label = $Stamp

const TIER_SIZES: Array[int] = [36, 48, 60, 76]
var _count: Tween


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	_slam.hide()


func show_beat(beat: Dictionary) -> void:
	show()
	_slam.hide()
	_stamp.hide()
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


## tier (0 to 3) sizes the hit by raw Power. From tier 1 the number counts up before it lands.
func show_slam(power: int, loud: bool, tier := 0, best := false) -> void:
	show()
	_operator.hide()
	_source.hide()
	_running.hide()
	_slam.show()
	_stamp.visible = best
	_stamp.text = "NEW BEST HAND"
	_slam.add_theme_font_size_override("font_size", maxi(TIER_SIZES[tier], 48 if loud else 36))
	_slam.add_theme_color_override("font_color", DemoPalette.CREAM if tier >= 3 else DemoPalette.GOLD)
	_hint.text = "Space   /   Skip"
	_stop_count()
	if tier > 0 and Juice.on():
		_show_power(0)
		_count = create_tween()
		_count.tween_method(_show_power, 0, power, ScorePlayback.count_seconds(tier)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		_count.tween_callback(_land.bind(loud, tier))
		return
	_show_power(power)
	_land(loud, tier)


func _show_power(power: int) -> void:
	_slam.text = "%d Power" % power


func _land(loud: bool, tier: int) -> void:
	Juice.pulse(_slam, 1.18 if loud or tier > 0 else 1.08, 0.24)
	if _stamp.visible:
		Juice.pulse(_stamp, 1.3, 0.24)
	AudioManager.sfx(&"score_pop")
	if tier >= 2:
		AudioManager.sfx(&"breach_hit")
	if tier >= 3:
		AudioManager.sfx(&"access_granted")


func _stop_count() -> void:
	if _count != null:
		_count.kill()
		_count = null


func hide_cascade() -> void:
	_stop_count()
	hide()
	_slam.hide()
	_stamp.hide()
