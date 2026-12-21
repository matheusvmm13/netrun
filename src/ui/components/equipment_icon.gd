@tool
extends Control
## A 24-pixel sprite at 2x. Keep the light behind it so text and edges stay sharp.

const ICONS := {
	&"overclock": preload("res://assets/ui/equipment/overclock.png"),
	&"cache_line": preload("res://assets/ui/equipment/turbo_cache.png"),
	&"filter": preload("res://assets/ui/equipment/signal_filter.png"),
	&"duo": preload("res://assets/ui/equipment/duo.png"),
	&"black_hat": preload("res://assets/ui/equipment/black_hat.png"),
	&"crowbar": preload("res://assets/ui/equipment/crowbar.png"),
	&"backdoor": preload("res://assets/ui/equipment/backdoor.png"),
	&"spillway": preload("res://assets/ui/equipment/spillway.png"),
	&"laundromat": preload("res://assets/ui/equipment/laundromat.png"),
	&"overdrive": preload("res://assets/ui/equipment/overdrive.png"),
	&"ghost_protocol": preload("res://assets/ui/equipment/ghost_protocol.png"),
	&"buffer": preload("res://assets/ui/equipment/packet_buffer.png"),
	&"ram": preload("res://assets/ui/equipment/ram_board.png"),
}

var hardware := false
var icon: Texture2D
var light := DemoPalette.TERMINAL_CYAN


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(48, 48)
	pivot_offset = size * 0.5


func display(id: StringName, is_hardware: bool) -> void:
	hardware = is_hardware
	icon = ICONS.get(id)
	match id:
		&"overclock", &"laundromat":
			light = DemoPalette.TERMINAL_GOLD
		&"filter", &"ram", &"backdoor":
			light = DemoPalette.TERMINAL_GREEN
		&"black_hat", &"overdrive", &"crowbar":
			light = DemoPalette.PINK
		_:
			light = DemoPalette.TERMINAL_CYAN
	light.a = 0.055
	queue_redraw()


func _draw() -> void:
	if hardware:
		_socket()
	else:
		_corners(26, 8, 3, DemoPalette.CREAM if icon else DemoPalette.BORDER)
	if icon == null:
		_corners(7, 5, 2, DemoPalette.TEXT_DIM)
		return
	for radius in range(24, 5, -2):
		draw_circle(Vector2(24, 24), radius, light)
	draw_texture_rect(icon, Rect2(0, 0, 48, 48), false)


func _corners(radius: int, length: int, width: int, ink: Color) -> void:
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := Vector2(24 + x * radius, 24 + y * radius)
			draw_rect(Rect2(corner, Vector2(-x * length, -y * width)).abs(), ink)
			draw_rect(Rect2(corner, Vector2(-x * width, -y * length)).abs(), ink)


func _socket() -> void:
	draw_rect(Rect2(-4, 0, 56, 48), DemoPalette.BORDER)
	draw_rect(Rect2(0, -4, 48, 56), DemoPalette.BORDER)
	draw_rect(Rect2(0, -4, 48, 2), DemoPalette.TEXT_DIM)
	draw_rect(Rect2(-2, 0, 2, 46), DemoPalette.TEXT_DIM)
	draw_rect(Rect2(0, 0, 48, 48), DemoPalette.NAVY_0)
	for x in range(10, 40, 6):
		draw_rect(Rect2(x, 52, 4, 6), DemoPalette.AMBER)
		draw_rect(Rect2(x, 52, 2, 4), DemoPalette.GOLD)
