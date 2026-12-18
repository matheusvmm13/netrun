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
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1080, 680)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(scroll)
	var content := CenterContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	content.add_child(column)
	column.custom_minimum_size.x = 1020
	column.add_theme_constant_override("separation", 7)
	hide()


func _reset() -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	show()


func _line(value: String, ink := DemoPalette.TEXT, font_size := 17) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	column.add_child(label)


func _button(value: String, action: Callable, off := false, primary := false) -> Button:
	var button := Button.new()
	button.text = value
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
		style.border_width_left = 4
		style.border_color = DemoPalette.TEXT_DIM if off else DemoPalette.TEAL
		if value.begins_with("SELL"):
			style.border_color = DemoPalette.PINK
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("disabled", style)
		var hover := style.duplicate() as StyleBoxFlat
		hover.bg_color = DemoPalette.BORDER
		hover.border_color = DemoPalette.GOLD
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
	_line("Next link    /    " + Protocols.CORPS[job.level_number], ProtocolFace.corp_ink(job.level_number + 1), 30)
	_line("RUN 3    /    " + Protocols.ALERTS[job.level_number] + "    ·    Main ICE encrypted until connection", DemoPalette.TEXT_DIM)
	if job.rig:
		_line("TRACE %d / 100    ·    Reaching 100 forfeits your haul" % job.trace, DemoPalette.PINK)
		_button("4 CR    Cool relay / −15 Trace / once here", transaction.emit.bind(Command.new(&"CoolTrace")), job.creds < 4 or job.serviced_level == job.level_number or job.trace == 0)
		_line("HARDWARE    /    Two permanent rig slots for this job", DemoPalette.TEAL)
		for id in RigRules.HARDWARE:
			var item: Dictionary = RigRules.HARDWARE[id]
			_button("%d CR    %s / %s%s" % [item.price, item.name, item.text, " / INSTALLED" if job.hardware.has(id) else ""], transaction.emit.bind(Command.new(&"BuyHardware", {"id": id})), job.hardware.has(id) or job.hardware.size() >= 2 or job.creds < int(item.price))
	if job.daemons.size() >= job.ram:
		_line("RAM FULL    /    Sell an installed Daemon below to free a slot", DemoPalette.PINK)
	else:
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
		var title := TooltipContent.command_title(card)
		if card.has_effect():
			title += "     /     " + TooltipContent.command_effect(card)
		_button("%d CR      %s" % [price, title], transaction.emit.bind(Commands.buy_card(i)), job.creds < price)
	var cost := shop.reroll_price()
	_button("%d CR      Refresh stock" % cost, transaction.emit.bind(Commands.reroll()), job.creds < cost)
	if not job.daemons.is_empty():
		_line("INSTALLED    /    Select to sell", DemoPalette.PINK)
		for i in job.daemons.size():
			var id := job.daemons[i]
			_button("SELL   +%d CR      %s" % [DaemonCatalogue.sell_price(id), DaemonCatalogue.def(id).name],
				transaction.emit.bind(Commands.sell_daemon(i)))
	_button("CONNECT    /    %s    ·    %d" % [next.name, next.target],
		transaction.emit.bind(Commands.next_level()), false, true).grab_focus()


func contact(job: JobState, node: TargetNode) -> void:
	_reset()
	var level := job.level
	_line("KESTREL    /    0%d OF 04     +     %d CREDS     /     %d RUNS LEFT" % [
		level.index, job.creds, level.runs_left], DemoPalette.TEAL)
	_line(Protocols.forecast(level) + "     ·     Network pulses cannot be broken.", DemoPalette.AMBER)
	_line(Protocols.CORPS[level.index - 1] + "    /    " + node.node_name, ProtocolFace.corp_ink(level.index), 30)
	if level.boss:
		_line("ADAPTIVE    /    Repeating a combination costs 1 base Mult, down to 1.", DemoPalette.PINK)
	elif level.rule == &"rationed_net":
		_line("RATIONED NET    /    Only two discards on this server.", DemoPalette.PINK)
	for ice in node.ice:
		_line("%s    /    Scrape %d before card discounts    /    %s" % [ice.ice_name,
			ScrapeRules.ice_cost(job, ice), "Possible Salvage" if ice.may_drop else "No Salvage"], DemoPalette.AMBER, 20)
		for index in ice.subs.size():
			_line("    %02d    /    " % (index + 1) + TooltipContent.routine(ice.subs[index], level.target_score))
			if not Juice.reduced_motion:
				var row := column.get_child(-1) as Label
				row.modulate.a = 0.0
				row.create_tween().tween_property(row, "modulate:a", 1.0, 0.15).set_delay(0.1 * (index + 1))
	_line("ICE fires on every run here. Pay from your score afterward to remove it for future runs.", DemoPalette.TEAL)
	_line("Try a Chain, Stream or Break card to interrupt ICE. You can still change targets.", DemoPalette.TEXT_DIM)
	_button("RETURN TO BOARD", closed.emit, false, true).grab_focus()


func guide() -> void:
	_reset()
	_line("KESTREL    /    FIELD MANUAL                                           01    SCRIPTING", DemoPalette.TEAL)
	_line("Build a Script", DemoPalette.CREAM, 34)
	_line("Trace persists across servers. Runs add 4–7 plus fired routines and pulses. Discard adds 1. Inspection is free.")
	_line("Select 1–5 cards. Run spends a turn. Discard replaces cards without spending a turn.")
	_line("Fill Main in six Runs. Trace 100 ends the job. Breach a Database for a card and send excess power to Main.")
	_line("Weak   /   Stable   /   Strong   /   Critical      ·      Critical reaches the selected target.", DemoPalette.GOLD)
	_line("PATTERNS    /    Exact card counts for Chain and Stream", DemoPalette.PINK)
	_line("Ping   High card       ·       Echo   Pair       ·       Double Echo   Two pairs       ·       Fork   Three equal")
	_line("Chain   3 consecutive       ·       Pipeline   5 consecutive       ·       Trinity   Triple + pair")
	_line("Stream   4 of one protocol       ·       Bandwidth   5 of one       ·       Swarm   Four equal")
	_line("Singularity   Same-protocol Pipeline       ·       Cascade   Five equal       ·       Nexus / Supernova   Single-protocol Trinity / Cascade", DemoPalette.TEXT_DIM, 13)
	_line("PROTOCOLS    /    Force +3 each. Two Ghosts break. Two Logic +1 Mult. Two Cache +1 Cred.", DemoPalette.TEAL)
	_line("BREAK    /    Each Break card, Chain, Stream, two Ghosts or all four protocols blocks one routine.")
	_line("Force, Logic and Cache must score. Breaks stack. Pay Scrape after ICE fires to remove it. Network pulses bypass breaks.")
	_button("BACK TO THE BOARD", closed.emit, false, true).grab_focus()
