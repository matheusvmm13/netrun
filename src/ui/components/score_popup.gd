class_name ScorePopup
extends Label
## Short-lived score stamp that pops at a point, rises and fades, then frees itself. Spawned by GameplayScreen on RUN.

const RISE := 40.0


func pop(at_global: Vector2, message: String, ink: Color) -> void:
	text = message
	add_theme_color_override(&"font_color", ink)
	reset_size()
	global_position = at_global - size / 2.0
	pivot_offset = size / 2.0
	var t := Juice.tween(self)
	if t == null:
		queue_free()
		return
	scale = Vector2.ONE * 0.6
	t.set_parallel(true)
	t.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)
	t.tween_property(self, "position:y", position.y - RISE, 0.4)
	t.tween_property(self, "modulate:a", 0.0, 0.2).set_delay(0.32)
	t.chain().tween_callback(queue_free)
