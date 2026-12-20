extends ColorRect
## Shared full-screen terminal for trading and the first-contact report.
signal transaction(command: Command)
signal closed

var _selected_id := 0
var _library: DiscoveryProfile
var _details: Label
var _entries := {}
var _options := {}
var _back: Button


@onready var _wallet := Label.new()
@onready var _connect := Button.new()
@onready var _receipt := Label.new()
@onready var _scroll := ScrollContainer.new()
@onready var column := VBoxContainer.new()


func _ready() -> void:
	color = DemoPalette.NAVY_0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack := VBoxContainer.new()
	center.add_child(stack)
	stack.add_child(_wallet)
	_wallet.add_theme_font_size_override("font_size", 19)
	_wallet.add_theme_color_override("font_color", DemoPalette.CREAM)
	_wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wallet.hide()
	stack.add_child(_receipt)
	_receipt.custom_minimum_size.y = 42
	_receipt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_receipt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_receipt.add_theme_font_size_override("font_size", 18)
	_receipt.hide()
	var scroll := _scroll
	scroll.custom_minimum_size = Vector2(1080, 680)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	stack.add_child(_connect)
	_connect.theme_type_variation = &"ButtonLime"
	_connect.custom_minimum_size.y = 48
	_connect.pressed.connect(transaction.emit.bind(Commands.next_level()))
	_connect.hide()
	var content := CenterContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	content.add_child(column)
	column.custom_minimum_size.x = 1020
	column.add_theme_constant_override("separation", 7)
	hide()


func _reset() -> void:
	_receipt.hide()
	_wallet.hide()
	_connect.hide()
	_scroll.custom_minimum_size.y = 680
	_back = null
	_entries.clear()
	_options.clear()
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


func market(job: JobState, receipt := "") -> void:
	var trading := _connect.is_visible_in_tree()
	var focus := get_viewport().gui_get_focus_owner()
	var previous := focus.get_index() if trading and focus != null and focus.get_parent() == column else -1
	var offset := _scroll.scroll_vertical if trading else 0
	_reset()
	var shop := job.shop
	var next := LevelTable.level(job.level_number + 1)
	_wallet.text = "MARKET     /     %d Creds      ·      %d cards      ·      RAM %d of %d      ·      Trace %d / 100" % [
		job.creds, job.deck.size(), job.daemons.size(), job.ram, job.trace]
	_wallet.show()
	_scroll.custom_minimum_size.y = 590
	if not receipt.is_empty() and not job.route_history.is_empty():
		var route := job.route_history.back() as String
		_receipt.text = "%s     /     %s" % [NetworkRoutes.NAMES[route].to_upper(), receipt]
		_receipt.add_theme_color_override("font_color", NetworkMap.ACCENTS[route])
		_scroll.custom_minimum_size.y = 544
		_receipt.show()
	_line("Next Server    /    %s    ·    Target %d" % [next.name, next.target], ProtocolFace.corp_ink(job.level_number + 1), 26)
	var forecast: String = "Run 3   ·   " + Protocols.ALERTS[job.level_number]
	if job.rig:
		forecast = "Base Trace +%d per Run     /     " % RigRules.base_trace(job, job.level_number + 1) + forecast
	_line(forecast, DemoPalette.AMBER, 18)
	if job.rig:
		if job.trace > 0 and job.serviced_level != job.level_number:
			_button("4 Creds    Reduce Trace from %d to %d    ·    Once per visit" % [job.trace, maxi(0, job.trace - 15)],
				transaction.emit.bind(Command.new(&"CoolTrace")), job.creds < 4)
		var installed := PackedStringArray()
		for id in job.hardware:
			installed.append(RigRules.HARDWARE[id].name)
		_line("HARDWARE    %d / 2     %s" % [job.hardware.size(), "   ·   ".join(installed)], DemoPalette.TEAL)
		if job.hardware.size() < 2:
			for id in ShopGenerator.hardware_offers(job):
				if job.hardware.has(id):
					continue
				var item: Dictionary = RigRules.HARDWARE[id]
				_button("%d Creds    %s    ·    %s" % [item.price, item.name, item.text],
					transaction.emit.bind(Command.new(&"BuyHardware", {"id": id})), job.creds < int(item.price))
	var ram_full := job.daemons.size() >= job.ram
	if shop.daemon_slots.count(&"") < shop.daemon_slots.size():
		_line("RAM FULL    ·    Sell a Daemon to free a slot" if ram_full else "DAEMONS", DemoPalette.PINK if ram_full else DemoPalette.AMBER)
	for i in shop.daemon_slots.size():
		var id := shop.daemon_slots[i]
		if id == &"":
			continue
		var d := DaemonCatalogue.def(id)
		_button("%d Creds   %s     /     %s" % [d.price, d.name, d.text],
			transaction.emit.bind(Commands.buy_daemon(i)), job.creds < int(d.price) or ram_full)
	if shop.card_slots.count(&"") < shop.card_slots.size():
		_line("ADD TO DECK", DemoPalette.AMBER)
	for i in shop.card_slots.size():
		var id := shop.card_slots[i]
		if id == &"":
			continue
		var card := CardCatalogue.make_card(id, 0)
		var price := Economy.card_price(id)
		var title := TooltipContent.command_title(card)
		var effect := TooltipContent.command_effect(card)
		if Protocols.BREAKERS.has(card.effect_id):
			effect = "Interrupt one ICE effect." + (" Shields itself." if card.effect_id == &"shielded" else "")
		title += "    ·    " + effect
		_button("%d Creds   %s" % [price, title], transaction.emit.bind(Commands.buy_card(i)), job.creds < price)
	var cost := shop.reroll_price()
	_button("%d Creds   Refresh cards and Daemons" % cost, transaction.emit.bind(Commands.reroll()), job.creds < cost)
	if not job.daemons.is_empty():
		_line("SELL DAEMONS", DemoPalette.PINK)
		for i in job.daemons.size():
			var id := job.daemons[i]
			_button("SELL   +%d Creds   %s" % [DaemonCatalogue.sell_price(id), DaemonCatalogue.def(id).name],
				transaction.emit.bind(Commands.sell_daemon(i)))
	_connect.text = "CONNECT    /    %s" % next.name
	_connect.show()
	_scroll.scroll_vertical = offset
	# Keep keyboard shoppers near their purchase, away from an accidental departure.
	if previous >= 0:
		for distance in column.get_child_count():
			for index in [previous + distance, previous - distance]:
				if index >= 0 and index < column.get_child_count():
					var option := column.get_child(index) as Button
					if option and not option.disabled:
						option.grab_focus()
						return
	_connect.grab_focus()


func contact(job: JobState, node: TargetNode) -> void:
	_reset()
	_scroll.scroll_vertical = 0
	var level := job.level
	_line(node.node_name if node == level.main else "Database", ProtocolFace.corp_ink(level.index), 30)
	if level.index > 1 and level.runs_total - level.runs_left <= 2:
		var when := "Next Run" if Protocols.pulse(level) else "Run 3"
		_line("Security    /    %s    ·    %s" % [when, Protocols.ALERTS[level.index - 1]], DemoPalette.AMBER, 19)
	if level.boss:
		_line("Repeat a Script and lose 1 base Mult (minimum 1).", DemoPalette.PINK)
	elif level.rule == &"rationed_net":
		_line("%d discards left" % level.discards_left, DemoPalette.TEXT)
	for ice in node.ice:
		var drop := "    ·    May drop a card" if ice.may_drop else ""
		_line("ICE    /    Scrape for %d Power%s" % [ScrapeRules.ice_cost(job, ice), drop], DemoPalette.TEAL, 18)
		for effect in ice.subs:
			_line("    >    " + TooltipContent.routine(effect, level.target_score), DemoPalette.CREAM, 21)
	var help := Button.new()
	help.text = "How do I stop ICE?"
	help.toggle_mode = true
	help.custom_minimum_size.y = 40
	DemoPalette.secondary(help)
	column.add_child(help)
	_line("Play a Chain, Stream or ICE-Breaker to stop one effect this Run. Security still applies.\nAfter a Run, spend Power to remove ICE. Cards can lower the cost.")
	var instructions := column.get_child(-1) as Label
	instructions.hide()
	help.toggled.connect(func(open: bool):
		instructions.visible = open
		help.text = "Hide help" if open else "How do I stop ICE?")
	_back = _button("RETURN TO BOARD", closed.emit, false, true)
	_back.grab_focus()


func guide(profile: DiscoveryProfile, selected := -1) -> void:
	_reset()
	_library = profile
	_line("SCRIPT LIBRARY     /     %02d of 14 discovered" % profile.discovered(), DemoPalette.CREAM, 30)
	_line("Focus a tile for a clue. Execute a Script to save it. New discoveries are marked +.", DemoPalette.TEAL)
	_line("Seen    /    %d protocol bonuses    ·    %d ICE types    ·    %d Daemons    ·    %d Hardware" % [
		profile.seen("protocols"), profile.seen("ice"), profile.seen("daemons"), profile.seen("hardware")], DemoPalette.TEXT_DIM, 15)
	for family in DiscoveryProfile.FAMILIES:
		var row := _library_row()
		var title := Label.new()
		title.custom_minimum_size.x = 150
		title.text = family
		title.add_theme_color_override("font_color", DemoPalette.AMBER)
		row.add_child(title)
		for id in DiscoveryProfile.FAMILIES[family]:
			var button := _tile(row, _describe.bind(id), 163)
			_entries[id] = button
			button.focus_entered.connect(_describe.bind(id))
			button.mouse_entered.connect(_describe.bind(id))
	_details = Label.new()
	_details.custom_minimum_size.y = 105
	_details.add_theme_font_size_override("font_size", 19)
	_details.add_theme_color_override("font_color", DemoPalette.CREAM)
	column.add_child(_details)
	_line("Force +3 each    /    Two Logic +1 Mult    /    Two Cache +1 Cred    ·    Only scoring cards earn these.")
	_line("Each ICE-Breaker, two Ghosts or all four protocols grant an Interrupt. Spare cards count too.")
	_line("Critical reaches the target before Scrape. Overkill reaches 150%. Trace 100 ends the Job.", DemoPalette.GOLD)
	var settings := _library_row()
	for key in ["reveal", "math", "hints"]:
		_options[key] = _tile(settings, _toggle.bind(key), 240)
	_tile(settings, _reset_tips, 240).text = "Reset hints"
	if profile.save_failed:
		_line("Library changes could not be saved to disk.", DemoPalette.PINK)
	_back = _button("BACK TO THE BOARD", closed.emit, false, true)
	_refresh_library()
	_describe(selected if selected >= 0 else Combos.PAIR)
	_back.grab_focus()


func _library_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	return row


func _tile(row: HBoxContainer, action: Callable, width: int) -> Button:
	var button := Button.new()
	DemoPalette.secondary(button)
	button.custom_minimum_size = Vector2(width, 44)
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(action)
	row.add_child(button)
	return button


func _reset_tips() -> void:
	if _library.data.has_section("tips"):
		_library.data.erase_section("tips")
	_library.data.set_value("options", "hints", true)
	_library.save()
	_refresh_library()


func _toggle(key: String) -> void:
	_library.toggle(key)
	_refresh_library()
	_describe(_selected_id)


func _known(id: int) -> bool:
	return _library.count(id) > 0 or _library.recognized.has(id) or _library.option("reveal")


func _refresh_library() -> void:
	for id in _entries:
		var prefix := "+ " if _library.recent.has(id) else ""
		_entries[id].text = prefix + Protocols.SCRIPTS[id] if _known(id) else "?   %02d" % (id + 1)
	for key in _options:
		var caption: String = {"reveal": "All patterns", "math": "Base scoring", "hints": "Hints"}[key]
		_options[key].text = caption + ("   ON" if _library.option(key) else "   OFF")


func _describe(id: int) -> void:
	_selected_id = id
	if not _known(id):
		_details.text = "UNDISCOVERED   /   %02d\n%s\nTurn on All patterns for the full recipe." % [id + 1, DiscoveryProfile.CLUES[id]]
		return
	var count := _library.count(id)
	var stats := "Ready to discover"
	if count > 0:
		stats = "%d plays   ·   Best %d Power" % [count, _library.best(id)]
	elif _library.recognized.has(id):
		stats = "Recognized   ·   Run to discover"
	_details.text = "%s    /    %s\n%s    ·    %s\n%s" % [Protocols.SCRIPTS[id].to_upper(),
		DiscoveryProfile.PATTERNS[id], DiscoveryProfile.EXAMPLES[id], DiscoveryProfile.effect(id), stats]
	if _library.option("math"):
		_details.text += "     /     Base %d points × %d Mult" % [Combos.base_points(id), Combos.base_mult(id)]


func warn_trace(current: int, gain: int, discard: bool, commit: Callable) -> void:
	_reset()
	_line("CONNECTION AT RISK", DemoPalette.PINK, 30)
	_line("Trace %d + %d reaches the limit. You will lose the job and Payout, even on a clear." % [current, gain])
	_button("DISCARD AND END JOB" if discard else "RUN AND END JOB", commit)
	_back = _button("CANCEL    /    KEEP MY HAND", closed.emit, false, true)
	_back.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and is_instance_valid(_back) and _back.is_inside_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func history(entries: Array[PackedStringArray], index: int) -> void:
	_reset()
	var actions := _library_row()
	_back = _tile(actions, closed.emit, 230)
	_back.text = "RETURN"
	var earlier := _tile(actions, history.bind(entries, index - 1), 230)
	earlier.text = "Earlier"
	earlier.disabled = index == 0
	var later := _tile(actions, history.bind(entries, index + 1), 230)
	later.text = "Later"
	later.disabled = index == entries.size() - 1
	var lines := entries[index]
	_line("RUN %02d   /   %s" % [index + 1, lines[0]], DemoPalette.CREAM, 26)
	for i in range(1, lines.size()):
		_line(lines[i], DemoPalette.TEAL if lines[i].contains("Power") else DemoPalette.TEXT)
	_back.grab_focus()
