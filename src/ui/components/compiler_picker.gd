extends ColorRect
## Preview a single edit by stable deck UID. The engine is the sole writer.
signal picked(index: int)

var _job: JobState
var _dest := OptionButton.new()
var _replacement := OptionButton.new()
var _preview := Label.new()
var _apply := Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = DemoPalette.ICE_SHADE
	theme = Theme.new()
	theme.default_font = DatabaseNode.PIXEL
	theme.default_font_size = 24
	var panel := PanelContainer.new()
	panel.position = Vector2(296, 136)
	panel.size = Vector2(688, 448)
	add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 13)
	panel.add_child(column)
	var title := Label.new()
	title.text = "COMPILER  //  ONE EDIT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", DemoPalette.ICE_MINT)
	title.add_theme_font_size_override("font_size", 36)
	column.add_child(title)
	var hint := Label.new()
	hint.text = "Choose an ordinary chip, then rewrite its suit or copy another chip.\nThe deck stays the same size. This edit lasts for this Job."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	for picker in [_dest, _replacement]:
		picker.custom_minimum_size = Vector2(560, 46)
		picker.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		picker.fit_to_longest_item = false
		column.add_child(picker)
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview.add_theme_color_override("font_color", DemoPalette.ICE_GOLD)
	column.add_child(_preview)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(buttons)
	var skip := Button.new()
	skip.text = "SKIP"
	_apply.text = "COMPILE"
	for control in [_dest, _replacement, skip, _apply]:
		for state in ["normal", "focus", "hover", "pressed"]:
			var panel_style := StyleBoxFlat.new()
			panel_style.set_border_width_all(2)
			panel_style.border_color = DemoPalette.ICE_MINT if state != "normal" else DemoPalette.TEXT_DIM
			panel_style.bg_color = DemoPalette.ICE_BLOCKED
			control.add_theme_stylebox_override(state, panel_style)
		for ink in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			control.add_theme_color_override(ink, DemoPalette.ICE_MINT if control == _apply else DemoPalette.CREAM)
	for b in [skip, _apply]:
		b.custom_minimum_size = Vector2(205, 48)
		buttons.add_child(b)
	_dest.item_selected.connect(_choices)
	_replacement.item_selected.connect(_show_change)
	skip.pressed.connect(_finish.bind(-1))
	_apply.pressed.connect(func(): _finish(_replacement.get_selected_id()))
	hide()


func open(job: JobState) -> void:
	_job = job
	_dest.clear()
	for item in job.pending_data.options:
		var c: CardInstance = item.dest
		if _dest.get_item_index(c.uid) < 0:
			_dest.add_item("EDIT    %s    [%d]" % [_name_of(c.rank, c.suit), c.uid], c.uid)
	if _dest.item_count == 0:
		_finish(-1)
		return
	_dest.select(0)
	_choices(0)
	show()
	_dest.grab_focus()


func _name_of(rank: int, suit: int) -> String:
	return "%s %s" % [CardInstance.RANK_LETTERS[rank].replace("T", "10"), Protocols.NAMES[suit]]


func _choices(index: int) -> void:
	_replacement.clear()
	for i in _job.pending_data.options.size():
		var item: Dictionary = _job.pending_data.options[i]
		if item.dest.uid == _dest.get_item_id(index):
			_replacement.add_item("%s    %s" % ["COPY" if item.copy else "REWRITE", _name_of(item.rank, item.suit)], i)
	_replacement.select(0)
	_show_change(0)


func _show_change(index: int) -> void:
	var item: Dictionary = _job.pending_data.options[_replacement.get_item_id(index)]
	var counts := [0, 0, 0, 0]
	for card in _job.deck:
		counts[item.suit if card == item.dest else card.suit] += 1
	_preview.text = "%s  >  %s\n" % [_name_of(item.dest.rank, item.dest.suit), _name_of(item.rank, item.suit)]
	_preview.text += "Force %d    Ghost %d    Logic %d    Cache %d" % counts


func _finish(index: int) -> void:
	hide()
	_job = null
	picked.emit(index)
