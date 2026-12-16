@tool
class_name HandNameBanner
extends Control
## Center hand-name preview. Style follows predicted Main Server gain; no points or projected fill.

@export var tiers: HandTiers = preload("res://src/ui/theme/hand_tiers.tres")

@onready var _hand_name: Label = $HandName
@onready var _plate: Panel = $Plate

var _rest := Vector2.ZERO
var _shake: Tween


func _ready() -> void:
	_rest = position


func show_preview(combo: String, main_gain: int, remaining: int) -> void:
	var style := tiers.style_for(main_gain, remaining)
	if _hand_name.theme_type_variation != style:
		if _shake:
			_shake.kill()
		position = _rest
		_hand_name.theme_type_variation = style
		_plate.theme_type_variation = style + "Plate"
		if style == &"HandCritical":
			_play_critical()
	_hand_name.text = combo
	_fit_name()


func _play_critical() -> void:
	_shake = create_tween()
	for delta in [Vector2(4, -1), Vector2(-3, 1), Vector2(2, 0), Vector2(-2, -1), Vector2(0, 0)]:
		_shake.tween_property(self, "position", _rest + delta, 0.04)


func _fit_name() -> void:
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
