extends Control

func _ready() -> void:
	theme = ThemeHelper.game_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = ThemeHelper.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(ThemeHelper.label("NETRUN", 24, ThemeHelper.CYAN))
	box.add_child(ThemeHelper.label("logic core and balance sim only - UI pending", 8, ThemeHelper.DIM))
	add_child(box)
