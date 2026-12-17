@tool
class_name ActionPad
extends Control
## Compact vertical Run / Discard pad (VBox). One coherent label per button (no nested count badge).
## Presentation: press squash, a soft RUN glow while a playable hand is selected, and a short fade into the disabled look.

signal run_pressed
signal discard_pressed

const DISABLED_ALPHA := 0.7

@onready var run_button: Button = $Run
@onready var discard_button: Button = $Discard

var _runs_max := 4
var _discards_max := 3
var _glow: Tween


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	# Stacked VBox: vertical neighbors. GameplayScreen._link_focus must not clobber this pair.
	run_button.focus_neighbor_bottom = run_button.get_path_to(discard_button)
	discard_button.focus_neighbor_top = discard_button.get_path_to(run_button)
	run_button.pressed.connect(run_pressed.emit)
	discard_button.pressed.connect(discard_pressed.emit)
	for button in [run_button, discard_button]:
		button.button_down.connect(_squash.bind(button))


func set_state(selected_count: int, runs_left: int, discards_left: int, locked := false, runs_max := -1, discards_max := -1) -> void:
	if runs_max >= 0:
		_runs_max = runs_max
	if discards_max >= 0:
		_discards_max = discards_max
	_set_disabled(run_button, locked or selected_count == 0 or runs_left == 0)
	_set_disabled(discard_button, locked or selected_count == 0 or discards_left == 0)
	run_button.text = ">> RUN            %d/%d" % [runs_left, _runs_max]
	discard_button.text = "DISCARD           %d/%d" % [discards_left, _discards_max]
	_refresh_glow()


func _set_disabled(button: Button, off: bool) -> void:
	var changed := button.disabled != off
	button.disabled = off
	var alpha := DISABLED_ALPHA if off else 1.0
	if not changed and is_equal_approx(button.modulate.a, alpha):
		return
	var t := Juice.tween(button)
	if t == null or Engine.is_editor_hint():
		button.modulate.a = alpha
		return
	t.tween_property(button, "modulate:a", alpha, 0.15)


func _squash(button: Button) -> void:
	var t := Juice.tween(button)
	if t == null:
		return
	Juice.center_pivot(button)
	t.tween_property(button, "scale", Vector2(1.04, 0.9), 0.06)
	t.tween_property(button, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)


func _refresh_glow() -> void:
	var want := not run_button.disabled and Juice.on() and is_inside_tree() and not Engine.is_editor_hint()
	if _glow and _glow.is_valid():
		if want:
			return
		_glow.kill()
	_glow = null
	run_button.self_modulate = DemoPalette.MOD_ID
	if not want:
		return
	_glow = run_button.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_glow.tween_property(run_button, "self_modulate", Juice.bright(1.35), 0.4)
	_glow.tween_property(run_button, "self_modulate", DemoPalette.MOD_ID, 0.4)
