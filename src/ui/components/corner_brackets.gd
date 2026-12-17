@tool
class_name CornerBrackets
extends Control
## Gold L-brackets around the selected Database (Japan Ramen selection cue).

@export var arm := 14
@export var thickness := 2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := DemoPalette.GOLD
	var a := arm
	var t := thickness
	var w := size.x
	var h := size.y
	# Top-left
	draw_rect(Rect2(0, 0, a, t), c)
	draw_rect(Rect2(0, 0, t, a), c)
	# Top-right
	draw_rect(Rect2(w - a, 0, a, t), c)
	draw_rect(Rect2(w - t, 0, t, a), c)
	# Bottom-left
	draw_rect(Rect2(0, h - t, a, t), c)
	draw_rect(Rect2(0, h - a, t, a), c)
	# Bottom-right
	draw_rect(Rect2(w - a, h - t, a, t), c)
	draw_rect(Rect2(w - t, h - a, t, a), c)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
