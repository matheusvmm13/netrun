@tool
class_name ScoreRail
extends Control
## Upper-left Open Board dock: selectable Main Server, captionless banked score, and a bar that fills only when points bank.

signal main_selected

@onready var _server: Label = $Main/ServerName
@onready var _target: Label = $Pair/TargetValue
@onready var _score: Label = $Pair/ScoreValue
@onready var _bar: ProgressBar = $Bar
@onready var _main_ring: Panel = $Main/Ring

var _count: Tween
var _target_score := 520
var _score_value := 240


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	$Main.gui_input.connect(_on_main_gui_input)
	$Main.focus_entered.connect(func(): $Main/FocusRing.visible = true)
	$Main.focus_exited.connect(func(): $Main/FocusRing.visible = false)


func set_level(server_name: String, target: int, score: int) -> void:
	if _count:
		_count.kill()
	_server.text = server_name
	_target_score = target
	_score_value = score
	_target.text = str(target)
	_score.text = str(score)
	_set_bar(score, false)


func set_main_targeted(on: bool) -> void:
	_main_ring.visible = on


func count_to(total: int) -> void:
	if _count:
		_count.kill()
	var start := _score_value
	_score_value = total
	if total == start:
		_set_bar(total, false)
		return
	_count = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_count.tween_method(_tick_score, start, total, 0.32)


func _tick_score(value: int) -> void:
	_score.text = str(value)
	_set_bar(value, true)


func _set_bar(score: int, clear_gold: bool) -> void:
	_bar.max_value = maxi(_target_score, 1)
	_bar.value = mini(score, _target_score) if score < _target_score else _target_score
	if score >= _target_score:
		_bar.theme_type_variation = &"ProgressBarThinGold"
		if clear_gold:
			_bar.value = _bar.max_value
	else:
		_bar.theme_type_variation = &"ProgressBarThin"


func _on_main_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed(&"ui_accept"):
		main_selected.emit()
		accept_event()
