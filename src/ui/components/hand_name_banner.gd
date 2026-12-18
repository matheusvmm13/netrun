@tool
class_name HandNameBanner
extends Control
## Center hand-name preview. Style follows predicted Main Server gain; no points or projected fill.

@export var tiers: HandTiers = preload("res://src/ui/theme/hand_tiers.tres")

@onready var _hand_name: Label = $HandName
@onready var _plate: Panel = $Plate

var _rest := Vector2.ZERO
var _motion: Tween


func _ready() -> void:
	_rest = position
	scale = Vector2.ONE
	pivot_offset = size / 2.0


func show_preview(combo: String, main_gain: int, remaining: int) -> void:
	var style := tiers.style_for(main_gain, remaining)
	if _hand_name.theme_type_variation != style:
		if _motion:
			_motion.kill()
		position = _rest
		scale = Vector2.ONE
		_hand_name.theme_type_variation = style
		_plate.theme_type_variation = style + "Plate"
		_play_entry(style)
	_hand_name.text = combo
	_fit_name()


func _play_entry(style: StringName) -> void:
	if style == &"HandWeak" or not Juice.on():
		return
	_motion = create_tween()
	if style == &"HandCritical":
		for delta in [Vector2(4, -1), Vector2(-3, 1), Vector2(2, 0), Vector2(-2, -1), Vector2(0, 0)]:
			_motion.tween_property(self, "position", _rest + delta, 0.04)
		return
	# Solid and Strong land once with a short clamp-in.
	scale = Vector2(1.12, 1.12)
	_motion.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
