extends Control
## Draw in the existing ProgressBar's coordinate space. Its Range remains authoritative.

const FONT = preload("res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf")

var bar: ProgressBar
var ink := DemoPalette.TERMINAL_CYAN
var forecast := 0
var trace := false
var hazard := false
var lethal := false
var phase := 0.0


func attach(source: ProgressBar, is_trace := false) -> void:
	bar = source
	trace = is_trace
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	bar.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
	bar.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.value_changed.connect(func(_value: float): queue_redraw())
	set_process(false)


func preview(current: int, gain: int) -> void:
	bar.value = current
	forecast = mini(current + gain, RigRules.LIMIT)
	hazard = forecast >= 75
	lethal = forecast >= RigRules.LIMIT
	ink = DemoPalette.TRACE_LIMIT if lethal else DemoPalette.TRACE
	if not hazard:
		phase = 0.0
	set_process(hazard and Juice.on())
	queue_redraw()


func _process(delta: float) -> void:
	phase += delta * (5.0 if lethal else 3.0)
	queue_redraw()


func _draw() -> void:
	if bar == null:
		return
	var edge := DemoPalette.CREAM
	if lethal:
		edge = edge.lerp(ink, 0.6 + 0.4 * sin(phase))
	for x in [-6.0, size.x + 4.0]:
		var start: float = x if x < 0 else x - 3
		draw_rect(Rect2(x, -2, 2, size.y + 4), edge)
		draw_rect(Rect2(start, -2, 5, 2), edge)
		draw_rect(Rect2(start, size.y, 5, 2), edge)
	draw_rect(Rect2(Vector2.ZERO, size), DemoPalette.TRACK)
	var end := roundi(size.x * bar.ratio)
	var fill := Rect2(0, 0, end, size.y)
	if end > 0:
		var glow := ink
		glow.a = 0.12 + (0.09 + 0.07 * sin(phase) if hazard else 0.0)
		draw_rect(fill.grow(2), glow)
		draw_rect(fill, ink)
	if not trace:
		return
	# Clip the stripes to the actual delta, including one-point changes.
	var stop := roundi(size.x * forecast / bar.max_value)
	if stop > end:
		draw_rect(Rect2(end, 0, stop - end, size.y), DemoPalette.TRACE_DARK)
		for y in range(int(size.y)):
			for x in range(end - y, stop, 6):
				var left := maxi(end, x)
				var right := mini(stop, x + 3)
				if right > left:
					draw_rect(Rect2(left, y, right - left, 1), DemoPalette.TRACE_STRIPE)
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_rect(Rect2(Vector2(0, -16) + dir * 5 - Vector2.ONE * 2, Vector2(4, 4)), ink)
