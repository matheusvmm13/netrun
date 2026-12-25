class_name ScoreCascade
extends Control
## Names what is firing under the cards: the operator and its source, then a stamp for a special hit.
## The numbers themselves live in the terminal.

@onready var _operator: Label = $Operator
@onready var _source: Label = $Source
@onready var _hint: Label = $Hint
@onready var _stamp: Label = $Stamp

const STAMP_SIZES: Array[int] = [32, 40, 48, 64]


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func show_beat(beat: Dictionary) -> void:
	show()
	_stamp.hide()
	_operator.show()
	_source.show()
	_hint.show()
	_operator.text = str(beat.get("operator", ""))
	_source.text = "ICE" if beat.get("kind") == &"ice" else str(beat.get("source", ""))
	var loud := bool(beat.get("loud", false))
	_operator.add_theme_font_size_override("font_size", 64 if loud else 32)
	_operator.add_theme_color_override("font_color", _ink(StringName(beat.get("kind", &"")), loud))
	Juice.pulse(_operator, 1.3 if loud else 1.08, 0.22 if loud else 0.12)


func _ink(kind: StringName, loud: bool) -> Color:
	if kind == &"ice":
		return DemoPalette.TERMINAL_ALERT
	if loud:
		return DemoPalette.TERMINAL_GOLD
	return DemoPalette.SERVER_LED_PINK if kind == &"add_mult" else DemoPalette.RIG_SIGNAL


## tier (0 to 3) sizes the stamp.
func show_stamp(text: String, tier: int) -> void:
	show()
	_operator.hide()
	_source.hide()
	_hint.hide()
	_stamp.show()
	_stamp.text = text
	_stamp.add_theme_font_size_override("font_size", STAMP_SIZES[tier])
	_stamp.add_theme_color_override("font_color", DemoPalette.CREAM if tier >= 3 else DemoPalette.TERMINAL_GOLD)
	Juice.pulse(_stamp, 1.3, 0.24)


func hide_cascade() -> void:
	hide()
	_stamp.hide()
