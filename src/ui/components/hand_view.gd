@tool
class_name HandView
extends Control
## Lays the CardView children out as an overlapped hand: 32 px step, a 3 px arc and an 8 px resting offset
## so a selected card (lifted 8 px by CardView) stays inside the control (GDD 14.1, art direction 5.1).

const STEP := 32
const REST_Y := 8
const ARC := 3

signal selection_changed(indices: Array[int])


func _ready() -> void:
	child_order_changed.connect(layout)
	layout()


func layout() -> void:
	var cards := get_children().filter(func(c): return c is CardView)
	var n := cards.size()
	for i in n:
		var t: float = absf(i - (n - 1) / 2.0) / maxf((n - 1) / 2.0, 1.0)
		cards[i].position = Vector2(i * STEP, REST_Y + roundi(t * t * ARC))


func toggle(index: int) -> void:
	var cards := get_children().filter(func(c): return c is CardView)
	if index < 0 or index >= cards.size():
		return
	cards[index].selected = not cards[index].selected
	var picked: Array[int] = []
	for i in cards.size():
		if cards[i].selected:
			picked.append(i)
	selection_changed.emit(picked)
