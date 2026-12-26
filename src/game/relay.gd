extends ColorRect
## Shared full-screen terminal for trading and the first-contact report.
signal transaction(command: Command)
signal purge_requested
signal closed

const Market := preload("res://src/game/relay_market.gd")

var board: Market

var _selected_id := 0
var _library: DiscoveryProfile
var _library_job: JobState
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
	_wallet.focus_mode = Control.FOCUS_CLICK
	_wallet.focus_entered.connect(func(): _wallet.add_theme_color_override("font_color", DemoPalette.TEAL))
	_wallet.focus_exited.connect(func(): _wallet.add_theme_color_override("font_color", DemoPalette.CREAM))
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
	var focus := get_viewport().gui_get_focus_owner()
	var trading := _connect.is_visible_in_tree()
	var previous := Vector2.ZERO
	if trading and focus and column.is_ancestor_of(focus):
		previous = focus.position
	_reset()
	var next := LevelTable.level(job.level_number + 1)
	_wallet.text = "MARKET      /      %d Creds       ·       %d cards" % [job.creds, job.deck.size()]
	_wallet.show()
	_scroll.custom_minimum_size.y = 544
	if not receipt.is_empty() and not job.route_history.is_empty():
		var route := job.route_history.back() as String
		_receipt.text = "%s     /     %s" % [NetworkRoutes.NAMES[route].to_upper(), receipt]
		_receipt.add_theme_color_override("font_color", NetworkMap.ACCENTS[route])
		_receipt.show()
	board = Market.new()
	column.add_child(board)
	board.trade.connect(transaction.emit)
	board.purge_requested.connect(purge_requested.emit)
	board.build(job)
	_connect.text = "CONNECT     /     %s" % next.name
	_connect.show()
	if not trading:
		_connect.grab_focus()
		return
	# Leave repeat Accept harmless when only Sell, Refresh or Connect remains.
	var nearest: Control = _wallet
	var distance := INF
	# Keep keyboard focus near the purchase when the shop rebuilds.
	for offer in board.purchases:
		if not offer.disabled and offer.position.distance_squared_to(previous) < distance:
			distance = offer.position.distance_squared_to(previous)
			nearest = offer
	nearest.grab_focus()


## fired: uids of ICE that already fired. Until then, a known type still hides which protocol this one locks.
func contact(job: JobState, node: TargetNode, profile: DiscoveryProfile = null, fired := {}) -> void:
	_reset()
	_scroll.scroll_vertical = 0
	var level := job.level
	_line(node.node_name if node == level.main else "Database", ProtocolFace.corp_ink(level.index), 30)
	if level.security_cancelled:
		_line("Security cancelled on this Server", DemoPalette.TEAL, 19)
	elif level.index > 1 and level.runs_total - level.runs_left <= 2:
		var when := "Next Run" if Protocols.pulse(level) else "Run 3"
		_line("Security    /    %s    ·    %s" % [when, Protocols.ALERTS[level.index - 1]], DemoPalette.AMBER, 19)
		_counterplay(level, profile)
	if level.boss:
		_line("Repeat a Script and lose 1 base Mult (minimum 1).", DemoPalette.PINK)
	elif level.rule == &"rationed_net":
		_line("%d discards left" % level.discards_left, DemoPalette.TEXT)
	for ice in node.ice:
		var drop := "    ·    May drop a card" if ice.may_drop else ""
		var ice_label: String = ice.ice_name if not ice.ice_name.is_empty() else str(IceCatalogue.def(ice.ice_id).name)
		if job.pilot:
			_line("ICE    /    Run to reveal%s" % drop, DemoPalette.TEAL, 18)
		else:
			_line("%s    /    %s    /    Scrape for %d Power%s" % [ice_label, IceCatalogue.role_label(ice.ice_id),
			ScrapeRules.ice_cost(job, ice), drop], DemoPalette.TEAL, 18)
		if job.pilot and not fired.has(ice.uid):
			continue
		if profile != null and profile.data.has_section_key("ice_sub", str(ice.ice_id)):
			for effect in ice.subs:
				if effect.id == IceCatalogue.SUIT_LOCK and not fired.has(ice.uid):
					_line("Cards of one protocol score 0 and lose effects. Encounter it to see which.", DemoPalette.CREAM, 16)
					continue
				_line(TooltipContent.routine(effect, level.target_score), DemoPalette.CREAM, 16)
		else:
			_line("Subroutines unknown until encounter.", DemoPalette.CREAM, 16)
	var help := Button.new()
	help.text = "How do I stop ICE?"
	help.toggle_mode = true
	help.custom_minimum_size.y = 40
	DemoPalette.secondary(help)
	column.add_child(help)
	_line("Play a Chain, a Stream or a scoring Breaker to stop one effect this Run. Security still applies.\nInterrupted or destroyed ICE adds no Trace. Scrape destroys ICE before it fires.")
	var instructions := column.get_child(-1) as Label
	instructions.hide()
	help.toggled.connect(func(open: bool):
		instructions.visible = open
		help.text = "Hide help" if open else "How do I stop ICE?")
	_back = _button("RETURN TO BOARD", closed.emit, false, true)
	_back.grab_focus()


## Full explanation the first time a marked Database appears, one line after that.
func _counterplay(level: LevelState, profile: DiscoveryProfile) -> void:
	var node := Protocols.security_node(level)
	if node == null:
		return
	if node.kind == PilotRules.SWITCH:
		_line("Breach the Switch on Run 1 or 2 to prevent the penalty and +3 Trace.", DemoPalette.TEAL)
		_line("Relay cools 8 Trace after Run costs. Its first attack offers optional SYNC. Aim for gold.", DemoPalette.TEXT)
		return
	if profile == null or profile.data.has_section_key("tips", "counterplay"):
		_line("Breach the marked Database before Run 3 to cancel Security.", DemoPalette.TEAL)
		return
	_line("The Database marked SECURITY runs this Server's defense. Breach it with Run 1 or Run 2 and Security never fires here: no penalty and no extra %d Trace." % RigRules.SECURITY_TRACE, DemoPalette.TEAL)
	_line("It costs a Run aimed away from Main, and Security raises its Defense by half. Only Power above its Defense reaches Main, and a failed breach adds nothing. Interrupts and Scrape cannot stop Security.", DemoPalette.TEXT)
	profile.remember("tips", "counterplay")


func guide(profile: DiscoveryProfile, selected := -1, job: JobState = null) -> void:
	_reset()
	_library_job = job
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
	if job != null and job.pilot:
		_line("One scoring chip: Force +5 Points, Logic +1 Mult, Ghost cuts 1 Trace against ICE, Cache +1 Point per 3 Creds (max 5). Match more to boost the effect.")
	else:
		_line("Protocols start at 2 scoring cards and grow up to 5. Force adds Points, Logic adds Mult, Cache turns Creds into Points, Ghost interrupts ICE and cuts Trace.")
	_line("A Breaker, two Ghosts or all four protocols grant an Interrupt when they score. Spare cards do not count.")
	_line("Signal    /    Steady from 25% of the target, Close from 60%, Strong from 100%, Overload from 150%. Unread ICE is not counted.", DemoPalette.GOLD)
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
		_details.text += "     /     Base %d points × %d Mult" % [
			ScriptUpgrades.base_points(_library_job, id) if _library_job != null else Combos.base_points(id),
			ScriptUpgrades.base_mult(_library_job, id) if _library_job != null else Combos.base_mult(id)]


func warn_trace(current: int, gain: int, discard: bool, commit: Callable, guarded := false, unread := false) -> void:
	_reset()
	_line("CONNECTION AT RISK", DemoPalette.PINK, 30)
	if unread:
		_line("Unread ICE can add up to %d Trace each. This Run could reach the limit and lose the Job and Payout." % RigRules.worst_ice_trace())
		_button("CONTINUE TO ICE", commit)
	elif guarded:
		_line("Without Scrape, Trace %d + %d reaches the limit. You risk losing the job and Payout." % [current, gain])
		_button("CONTINUE TO ICE", commit)
	else:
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
