extends ColorRect
## Shared full-screen terminal for trading and the first-contact report.
signal transaction(command: Command)
signal closed

@onready var column := VBoxContainer.new()


func _ready() -> void:
	color = DemoPalette.NAVY_0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(column)
	column.custom_minimum_size.x = 930
	column.add_theme_constant_override("separation", 10)
	hide()


func _reset() -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	show()


func _line(value: String, ink := DemoPalette.TEXT, font_size := 17) -> void:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	column.add_child(label)


func _button(value: String, action: Callable, off := false, primary := false) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 42
	button.disabled = off
	button.theme_type_variation = &"ButtonLime" if primary else &"Button"
	button.add_theme_font_size_override("font_size", 16)
	if not primary:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_color_override("font_color", DemoPalette.TEXT)
		button.add_theme_color_override("font_disabled_color", DemoPalette.TEXT_DIM)
		var style := StyleBoxFlat.new()
		style.bg_color = DemoPalette.NAVY_2
		style.content_margin_left = 16
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("disabled", style)
		var hover := style.duplicate() as StyleBoxFlat
		hover.bg_color = DemoPalette.BORDER
		for state in ["hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, hover)
			button.add_theme_color_override("font_" + state + "_color", DemoPalette.CREAM)
	button.pressed.connect(action)
	column.add_child(button)
	return button


func market(job: JobState) -> void:
	_reset()
	var shop := job.shop
	var next := LevelTable.level(job.level_number + 1)
	_line("KESTREL    /    RELAY  0%d     +     %d CREDS     /     %d CARDS     /     RAM %d of %d" % [
		job.level_number, job.creds, job.deck.size(), job.daemons.size(), job.ram], DemoPalette.TEAL)
	_line("Night market", DemoPalette.CREAM, 35)
	_line("INSTALL    /    Active for the rest of the job", DemoPalette.AMBER)
	for i in shop.daemon_slots.size():
		var id := shop.daemon_slots[i]
		if id == &"":
			continue
		var d := DaemonCatalogue.def(id)
		_button("%d CR      %s     /     %s" % [d.price, d.name, d.text],
			transaction.emit.bind(Commands.buy_daemon(i)), job.creds < int(d.price) or job.daemons.size() >= job.ram)
	_line("ADD TO DECK    /    Draw from the next server onward", DemoPalette.AMBER)
	for i in shop.card_slots.size():
		var id := shop.card_slots[i]
		if id == &"":
			continue
		var card := CardCatalogue.make_card(id, 0)
		var price := Economy.card_price(id)
		var title := TooltipContent.card_title(card.rank, card.suit)
		if card.has_effect():
			title += "     /     " + str(CardCatalogue.EFFECTS[card.effect_id].text)
		_button("%d CR      %s" % [price, title], transaction.emit.bind(Commands.buy_card(i)), job.creds < price)
	var cost := shop.reroll_price()
	_button("%d CR      Refresh stock" % cost, transaction.emit.bind(Commands.reroll()), job.creds < cost)
	if not job.daemons.is_empty():
		_line("INSTALLED    /    Select to sell", DemoPalette.PINK)
		for i in job.daemons.size():
			var id := job.daemons[i]
			_button("SELL   +%d CR      %s" % [DaemonCatalogue.sell_price(id), DaemonCatalogue.def(id).name],
				transaction.emit.bind(Commands.sell_daemon(i)))
	_line("Main ICE encrypted    /    Connect to reveal its subroutines.", DemoPalette.TEXT_DIM)
	_button("CONNECT    /    %s    ·    %d" % [next.name, next.target],
		transaction.emit.bind(Commands.next_level()), false, true).grab_focus()


func contact(job: JobState, node: TargetNode) -> void:
	_reset()
	var level := job.level
	_line("KESTREL    /    0%d OF 04     +     %d CREDS     /     %d RUNS LEFT" % [
		level.index, job.creds, level.runs_left], DemoPalette.TEAL)
	_line(node.node_name + "    /    ICE decoded", DemoPalette.CREAM, 32)
	if level.boss:
		_line("ADAPTIVE    /    Repeating a combination costs 1 base Mult, down to 1.", DemoPalette.PINK)
	elif level.rule == &"rationed_net":
		_line("RATIONED NET    /    Only two discards on this server.", DemoPalette.PINK)
	for ice in node.ice:
		_line("%s    /    Scrape %d before card discounts    /    %s" % [ice.ice_name,
			ScrapeRules.ice_cost(job, ice), "Possible Salvage" if ice.may_drop else "No Salvage"], DemoPalette.AMBER, 20)
		for sub in ice.subs:
			_line("    " + TooltipContent.routine(sub, level.target_score))
	_line("ICE fires on every run here. Pay from your score afterward to remove it for future runs.", DemoPalette.TEAL)
	_line("No run spent. You can change your hand or switch targets.", DemoPalette.TEXT_DIM)
	_button("RETURN TO BOARD", closed.emit, false, true).grab_focus()
