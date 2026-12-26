@tool
extends Control
## Shared right-panel sockets for Daemons and Hardware at 2x.

const ICONS := {
	&"overclock": preload("res://assets/ui/equipment/overclock.png"),
	&"cache_line": preload("res://assets/ui/equipment/turbo_cache.png"),
	&"packet_train": preload("res://assets/ui/equipment/packet_train.png"),
	&"splitter": preload("res://assets/ui/equipment/splitter.png"),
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

var icon: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(48, 48)
	pivot_offset = size * 0.5


func display(id: StringName, _is_hardware: bool) -> void:
	icon = ICONS.get(id)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-5, -1, 58, 50), DemoPalette.SOCKET_EDGE)
	draw_rect(Rect2(-1, -5, 50, 58), DemoPalette.SOCKET_EDGE)
	draw_rect(Rect2(-3, 0, 54, 48), DemoPalette.SOCKET_BG)
	draw_rect(Rect2(0, -3, 48, 54), DemoPalette.SOCKET_BG)
	if icon == null:
		draw_rect(Rect2(17, 23, 14, 2), DemoPalette.SOCKET_EDGE)
		draw_rect(Rect2(23, 17, 2, 14), DemoPalette.SOCKET_EDGE)
		return
	draw_texture_rect(icon, Rect2(0, 0, 48, 48), false)
