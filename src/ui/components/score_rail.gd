@tool
class_name ScoreRail
extends Control
## Only the hand's name and styling preview a selection. Score changes on resolution.

@export var tiers: HandTiers = preload("res://src/ui/theme/hand_tiers.tres")

@onready var _server: Label = $ServerName
@onready var _target: Label = $TargetValue
@onready var _score: Label = $ScoreValue
@onready var _hand_name: Label = $Hand/HandName
@onready var _hit: AnimationPlayer = $Hit
@onready var _rest: Vector2 = $Hand.position

var _count: Tween


func set_level(server_name: String, target: int, score: int) -> void:
	if _count:
		_count.kill()
	_server.text = server_name
	_target.text = str(target)
	_score.text = str(score)


func show_preview(combo: String, main_gain: int, remaining: int) -> void:
	var style := tiers.style_for(main_gain, remaining)
	if _hand_name.theme_type_variation != style:
		_hit.stop()
		$Hand.position = _rest
		_hand_name.theme_type_variation = style
		$Hand/Plate.theme_type_variation = style + "Plate"
		if style == &"HandCritical":
			_hit.play(&"critical")
	_hand_name.text = combo
	_fit_name()


func _fit_name() -> void:
	# Long names such as Three of a Kind must still fit in two lines within the rim.
	_hand_name.remove_theme_font_size_override("font_size")
	var size_px := _hand_name.get_theme_font_size("font_size")
	var font := _hand_name.get_theme_font("font")
	var width := _hand_name.size.x
	while size_px > 10:
		var bounds := font.get_multiline_string_size(_hand_name.text, HORIZONTAL_ALIGNMENT_CENTER, width, size_px)
		if bounds.x <= width and bounds.y <= _hand_name.size.y - 4:
			break
		size_px -= 1
		_hand_name.add_theme_font_size_override("font_size", size_px)


func count_to(total: int) -> void:
	if _count:
		_count.kill()
	var start := _score.text.to_int()
	if total == start:
		return
	_count = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_count.tween_method(func(value: int): _score.text = str(value), start, total, 0.55)
