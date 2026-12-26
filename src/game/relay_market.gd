extends Control
## One screen at the game's 1280 × 720 design resolution.
signal trade(command: Command)
signal purge_requested

const LEFT := 340
const WIDTH := 720
var offers: Array[Button] = []
var purchases: Array[Button] = []
var purge: Button


func _label(parent: Control, rect: Rect2, value: String, px: int, ink: Color, right := false) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if right:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = value
	parent.add_child(label)
	return label


func _plate(ink: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = ink
	style.set_corner_radius_all(6)
	return style


## A null command asks for a card to Purge instead of trading at once.
func _offer(rect: Rect2, title: String, detail: String, price: int, job: JobState,
		command: Command, reason := "", selling := false, fits := false) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.name = "Offer%d" % offers.size()
	button.accessibility_name = title
	if price > job.creds and not selling and reason.is_empty():
		reason = "%d Creds   ·   Need %d more" % [price, price - job.creds]
	button.disabled = not reason.is_empty()
	var cost := "%s%d %s" % ["+" if selling else "", price, "Cred" if price == 1 else "Creds"]
	var tag := cost if reason.is_empty() else reason
	if reason in ["RAM full", "Slots full"]:
		tag = cost + "   ·   " + reason
	if fits:
		tag += "   ·   " + (BuildFit.FITS if rect.size.x > 240 else "FITS")
	button.accessibility_description = tag + ". " + detail
	var ink := DemoPalette.PINK if selling else DemoPalette.GOLD
	var base := _plate(DemoPalette.NAVY_2)
	base.border_width_left = 3
	base.border_color = DemoPalette.PINK if selling else DemoPalette.TEAL
	var active := _plate(DemoPalette.BORDER)
	active.set_border_width_all(2)
	active.border_color = DemoPalette.TEAL
	button.add_theme_stylebox_override("normal", base)
	button.add_theme_stylebox_override("disabled", _plate(DemoPalette.NAVY_1))
	for state in ["focus", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, active)
	add_child(button)
	offers.append(button)
	if not selling and (command == null or command.type != Commands.REROLL):
		purchases.append(button)
	var w := rect.size.x
	if selling:
		_label(button, Rect2(9, 0, w - 96, 30), title, 15, DemoPalette.TEXT)
		_label(button, Rect2(w - 86, 0, 78, 30), tag, 14, ink, true)
	elif rect.size.y < 90:
		_label(button, Rect2(12, 3, w - 24, 24), title, 16, DemoPalette.TEXT)
		_label(button, Rect2(12, 27, w - 24, 22), detail, 15, DemoPalette.TEXT_DIM)
		_label(button, Rect2(12, 50, w - 24, 23), tag, 15, ink if not button.disabled else DemoPalette.TEXT_DIM)
	else:
		_label(button, Rect2(12, 5, w - 24, 25), title, 18, DemoPalette.CREAM if not button.disabled else DemoPalette.TEXT)
		_label(button, Rect2(12, 32, w - 24, 21), tag, 15, ink if not button.disabled else DemoPalette.TEXT_DIM)
		var narrow := w < 200
		_label(button, Rect2(12, 52 if narrow else 55, w - (16 if narrow else 24), rect.size.y - 57), detail, 14 if narrow else 15, DemoPalette.TEXT if not button.disabled else DemoPalette.TEXT_DIM)
	button.pressed.connect(purge_requested.emit if command == null else trade.emit.bind(command))
	return button


func _heading(y: int, value: String) -> void:
	_label(self, Rect2(LEFT, y, WIDTH, 26), value, 16, DemoPalette.TEAL)


func _slot(index: int, count: int, y: int, height: int) -> Rect2:
	var step := (WIDTH + 12) / count
	return Rect2(LEFT + index * step, y, step - 12, height)


func build(job: JobState) -> void:
	custom_minimum_size = Vector2(1060, 528)
	var server := job.level_number + 1
	var next := LevelTable.level(server)
	var panel := Panel.new()
	panel.size = Vector2(316, 528)
	panel.add_theme_stylebox_override("panel", _plate(DemoPalette.NAVY_1))
	add_child(panel)
	_label(self, Rect2(20, 16, 280, 24), "NEXT SERVER    %02d / 04" % server, 16, DemoPalette.TEAL)
	_label(self, Rect2(20, 42, 280, 82), next.name, 28, DemoPalette.CREAM)
	_label(self, Rect2(20, 126, 280, 24), Protocols.corp_name(job, server), 17, DemoPalette.TEXT_DIM)
	_label(self, Rect2(20, 158, 280, 28), "Target   %d" % LevelTable.target_for(job, server), 21, DemoPalette.TEXT)
	_label(self, Rect2(20, 190, 280, 24), "ICE revealed on connection", 16, DemoPalette.TEXT_DIM)
	_label(self, Rect2(20, 232, 280, 24), "SECURITY    /    RUN 3", 15, DemoPalette.AMBER)
	_label(self, Rect2(20, 258, 280, 28), Protocols.ALERTS[server - 1], 19, DemoPalette.TEXT)
	if Protocols.counterplay(job):
		_label(self, Rect2(20, 284, 290, 22), "Breach the marked Database to cancel", 14, DemoPalette.TEXT_DIM)
	if job.rig:
		var tint := DemoPalette.PINK if job.trace >= 75 else DemoPalette.TEAL
		_label(self, Rect2(20, 310, 276, 28), "Trace   %d / 100" % job.trace, 19, tint)
		var bar := ColorRect.new()
		bar.position = Vector2(20, 346)
		bar.size = Vector2(276, 6)
		bar.color = DemoPalette.BORDER
		add_child(bar)
		var fill := ColorRect.new()
		fill.size = Vector2(276 * job.trace / 100.0, 6)
		fill.color = tint
		bar.add_child(fill)
		_label(self, Rect2(20, 361, 280, 26), "Base Trace   +%d per Run" % RigRules.base_trace(job, server), 17, DemoPalette.TEXT)
		_label(self, Rect2(20, 388, 280, 24), "100 Trace ends the Job", 15, DemoPalette.TEXT_DIM)
		var used := job.serviced_level == job.level_number
		if not used and job.trace > 0:
			var cooling := "Reduce Trace from %d to %d" % [job.trace, maxi(0, job.trace - 15)]
			_offer(Rect2(18, 430, 280, 80), cooling, "Once per visit", 4, job, Command.new(&"CoolTrace"))
		elif used:
			_label(self, Rect2(20, 445, 276, 58), "Cooling used this visit", 16, DemoPalette.TEXT_DIM)
		var installed := PackedStringArray()
		var available := ShopGenerator.hardware_offers(job)
		for id in job.hardware:
			installed.append(RigRules.HARDWARE[id].name)
			available.erase(id)
		_heading(0, "HARDWARE     %d / 2      %s" % [installed.size(), "   ·   ".join(installed)])
		if installed.size() >= 2 or available.is_empty():
			var message := "Both slots filled" if installed.size() >= 2 else "All available Hardware installed"
			_label(self, Rect2(LEFT + 12, 30, WIDTH - 24, 110), message, 17, DemoPalette.TEXT_DIM)
		else:
			for i in available.size():
				var id: String = available[i]
				var item: Dictionary = RigRules.HARDWARE[id]
				_offer(_slot(i, available.size(), 30, 110), item.name, item.text, item.price, job,
					Command.new(&"BuyHardware", {"id": id}))
	var shop := job.shop
	var full := job.daemons.size() >= job.ram
	_heading(150, "DAEMONS     %d / %d RAM" % [job.daemons.size(), job.ram])
	for i in shop.daemon_slots.size():
		var id := shop.daemon_slots[i]
		if id == &"":
			_label(self, Rect2(LEFT + i * 366 + 12, 180, 328, 99), "Sold", 17, DemoPalette.TEXT_DIM)
		else:
			var d := DaemonCatalogue.def(id)
			_offer(_slot(i, shop.daemon_slots.size(), 180, 99), d.name, d.text, d.price, job, Commands.buy_daemon(i), "RAM full" if full else "", false,
				BuildFit.option_fits(job, {"daemon": id}))
	_heading(289, "CHANGE YOUR DECK     %d cards" % job.deck.size())
	var upgrades := ScriptUpgrades.active(job)
	var slots := shop.card_slots.size() + (2 if upgrades else 1)
	for i in shop.card_slots.size():
		var id := shop.card_slots[i]
		if id == &"":
			var sold := _slot(i, slots, 319, 110)
			_label(self, Rect2(sold.position + Vector2(12, 0), sold.size - Vector2(24, 0)), "Added to deck", 17, DemoPalette.TEXT_DIM)
		else:
			var card := CardCatalogue.make_card(id, 0)
			var effect := TooltipContent.command_effect(card)
			_offer(_slot(i, slots, 319, 110), TooltipContent.special_name(card) if card.has_effect() else TooltipContent.command_title(card),
				"%s. %s" % [TooltipContent.command_title(card), effect] if card.has_effect() else effect, Economy.card_price(id), job, Commands.buy_card(i), "", false, BuildFit.option_fits(job, {"card": card}))
	if upgrades:
		_upgrade(_slot(slots - 2, slots, 319, 110), job)
	purge = _offer(_slot(slots - 1, slots, 319, 110), "Purge a card", "Remove 1 card. The next Purge costs %d more." % Economy.PURGE_PRICE_STEP,
		ShopGenerator.purge_price(job), job, null, ShopGenerator.purge_block(job))
	_offer(Rect2(LEFT + WIDTH - 206, 440, 206, 80), "Refresh stock", "Cards and Daemons only", shop.reroll_price(), job, Commands.reroll())
	if not job.daemons.is_empty():
		_heading(436, "SELL DAEMON")
		for i in job.daemons.size():
			var id := job.daemons[i]
			const W := 255
			_offer(Rect2(LEFT + i % 2 * W, 464 + floori(i / 2.0) * 32, W - 8, 30), DaemonCatalogue.def(id).name,
				"", DaemonCatalogue.sell_price(id), job, Commands.sell_daemon(i), "", true)


func _upgrade(rect: Rect2, job: JobState) -> void:
	var combo := ScriptUpgrades.favourite(job)
	if ScriptUpgrades.can_upgrade(job) and job.shop.upgrade_available:
		_offer(rect, "Upgrade build" if BuildFit.active(job) and BuildFit.family_of(combo) != &"" else "Upgrade %s" % Protocols.SCRIPTS[combo],
			"%s %s%s" % [Protocols.SCRIPTS[combo], ScriptUpgrades.change(job, combo, true),
				"" if ScriptUpgrades.reach(job, combo).is_empty() else ", and its build too."], ScriptUpgrades.PRICE, job, Commands.buy_upgrade())
		return
	var note := "%d upgrades is the maximum" % ScriptUpgrades.MAX_PER_JOB
	if not job.shop.upgrade_available:
		note = "%s is now Lv %d" % [ScriptUpgrades.target_name(job, combo), ScriptUpgrades.upgrades(job, combo) + 1]
	_label(self, Rect2(rect.position + Vector2(12, 0), rect.size - Vector2(24, 0)), note, 17, DemoPalette.TEXT_DIM)
