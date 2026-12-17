class_name Juice
extends RefCounted
## Presentation-only motion for the combat HUD. Gameplay state is always applied before any of this runs, so every
## helper may be skipped. Tweens are created on the node they animate: freeing the node kills its tween.
## With `reduced_motion` on, helpers snap to the end state and return null.

const FAST := 0.1
const MID := 0.2
const SLOW := 0.4

static var reduced_motion := false


static func on() -> bool:
	return not reduced_motion


static func tween(node: Node) -> Tween:
	if reduced_motion or node == null or not node.is_inside_tree():
		return null
	return node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## A brighter-than-white modulate for flashes; no new palette colour.
static func bright(amount := 1.6) -> Color:
	var c := DemoPalette.MOD_ID * amount
	c.a = 1.0
	return c


static func center_pivot(control: Control) -> void:
	control.pivot_offset = control.size / 2.0


## Quick scale bump and settle.
static func pulse(control: Control, peak := 1.15, seconds := MID) -> Tween:
	_kill(control, &"pulse")
	control.scale = Vector2.ONE
	var t := tween(control)
	if t == null:
		return null
	center_pivot(control)
	t.tween_property(control, "scale", Vector2.ONE * peak, seconds * 0.35)
	t.tween_property(control, "scale", Vector2.ONE, seconds * 0.65).set_trans(Tween.TRANS_BACK)
	control.set_meta(&"juice_pulse", t)
	return t


## Modulate flash to `ink` and back to untinted.
static func flash(item: CanvasItem, ink: Color, seconds := MID) -> Tween:
	_kill(item, &"flash")
	item.modulate = DemoPalette.MOD_ID
	var t := tween(item)
	if t == null:
		return null
	item.modulate = ink
	t.tween_property(item, "modulate", DemoPalette.MOD_ID, seconds)
	item.set_meta(&"juice_flash", t)
	return t


## Horizontal shake around `home`, decaying, ending exactly on `home`.
static func shake(control: Control, home: Vector2, amplitude := 6.0, seconds := 0.3) -> Tween:
	_kill(control, &"shake")
	control.position = home
	var t := tween(control)
	if t == null:
		return null
	var steps := 6
	for i in steps:
		var dir := 1.0 if i % 2 == 0 else -1.0
		var amp := amplitude * (1.0 - float(i) / steps)
		t.tween_property(control, "position", home + Vector2(dir * amp, 0.0), seconds / (steps + 1)).set_trans(Tween.TRANS_SINE)
	t.tween_property(control, "position", home, seconds / (steps + 1))
	control.set_meta(&"juice_shake", t)
	return t


## A few fast alpha dips; ends fully visible.
static func flicker(item: CanvasItem, seconds := 0.24) -> Tween:
	_kill(item, &"flicker")
	item.modulate.a = 1.0
	var t := tween(item)
	if t == null:
		return null
	for i in 3:
		t.tween_property(item, "modulate:a", 0.25, seconds / 6.0).set_trans(Tween.TRANS_LINEAR)
		t.tween_property(item, "modulate:a", 1.0, seconds / 6.0).set_trans(Tween.TRANS_LINEAR)
	item.set_meta(&"juice_flicker", t)
	return t


## Counts a label's integer text from `from` to `to`.
static func count_label(label: Label, from: int, to: int, seconds := MID, fmt := "%d") -> Tween:
	_kill(label, &"count")
	label.text = fmt % to
	if from == to:
		return null
	var t := tween(label)
	if t == null:
		return null
	label.text = fmt % from
	t.tween_method(func(v: int) -> void: label.text = fmt % v, from, to, seconds)
	label.set_meta(&"juice_count", t)
	return t


static func _kill(item: Object, kind: StringName) -> void:
	var key := StringName("juice_" + String(kind))
	if item.has_meta(key):
		var old := item.get_meta(key) as Tween
		if old != null and old.is_valid():
			old.kill()
		item.remove_meta(key)
