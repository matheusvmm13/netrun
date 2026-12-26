class_name RunFlow
extends Control
## One four-server contract. The relay only dispatches commands and displays live state.

@export var pilot := false
var _compiler: Control
var engine: JobEngine
@onready var _relay := preload("res://src/game/relay.gd").new()
@onready var _map := NetworkMap.new()
@onready var _extract := Button.new()
@onready var _stakes := ExtractionPanel.new()
@onready var _seed_entry := LineEdit.new()
var _at_market := false
var _route_receipt := ""
var _history: Array[PackedStringArray] = []
var _history_from_hub := false
@onready var _hub_history := Button.new()
@onready var _deck_view := DeckView.new()
@onready var _market_deck := Button.new()
var _summary: Dictionary = {}
var _deck_from: Control
## The deck is open to pick a card to Purge, not to read.
var _purging := false
var _haul := 0
var _peak := 0
var _breaches := 0
var _interrupts := 0
## ICE that has fired on this Server, by uid. Every Server counts its uids from the same number.
## Its seeded protocol is no longer a secret.
var _fired_ice := {}
var _runs := 0
@onready var _recap := Label.new()
var _best := 0
const SEED_DIGITS := 12
var profile := DiscoveryProfile.new()
@onready var _notice := Label.new()
@onready var _notice_timer := Timer.new()
var enable_rig := true

@onready var _hub: HubScreen = %Hub
@onready var _game: GameplayScreen = %Game
@onready var _reward: RewardPickScreen = %Reward


func _ready() -> void:
	if get_tree().current_scene == self:
		profile = DiscoveryProfile.new(DiscoveryProfile.SAVE_PATH)
		var tree := get_tree()
		if tree.auto_accept_quit:
			tree.auto_accept_quit = false
			tree.root.close_requested.connect(_close_game, CONNECT_ONE_SHOT)
			tree_exiting.connect(func() -> void: tree.auto_accept_quit = true, CONNECT_ONE_SHOT)
	if pilot:
		add_to_group(&"aurum_pilot")
		profile = DiscoveryProfile.new("user://aurum_pilot.cfg")
		_compiler = preload("res://src/ui/components/compiler_picker.gd").new()
		add_child(_compiler)
		_compiler.picked.connect(_on_picked)
	_game.profile = profile
	_best = profile.best_payout()
	add_child(_relay)
	add_child(_map)
	_map.chosen.connect(_choose_route)
	_map.back.connect(_back_from_map)
	_setup_notice()
	_game.trace_warning.connect(_warn_trace)
	_relay.transaction.connect(_trade)
	_relay.closed.connect(_resume)
	_game.contact_requested.connect(_contact)
	_game.resolved.connect(_track)
	_game.database_discovered.connect(_show_database_discovery)
	_game.history_requested.connect(_open_history.bind(false))
	_hub_history.position = Vector2(1060, 24)
	_hub_history.size = Vector2(196, 40)
	_hub_history.text = "RUN HISTORY"
	DemoPalette.secondary(_hub_history)
	_hub_history.hide()
	_hub_history.pressed.connect(_open_history.bind(true))
	_hub.add_child(_hub_history)
	_game.guide_requested.connect(func() -> void:
		_game.process_mode = Node.PROCESS_MODE_DISABLED
		_game.hide()
		_notice.hide()
		_relay.guide(profile, _game.preview_id(), engine.job)
		profile.recent.clear())
	_recap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_recap.add_theme_color_override("font_color", DemoPalette.TEAL)
	_hub.get_node("Center/Box").add_child(_recap)
	_recap.hide()
	var box := _hub.get_node("Center/Box")
	box.move_child(_recap, box.get_node("NextTarget").get_index())
	_recap.add_theme_font_size_override("font_size", 14)
	box.add_child(_stakes)
	box.move_child(_stakes, box.get_node("NextTarget").get_index())
	box.add_child(_extract)
	_setup_seed_entry(box)
	_extract.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_extract.custom_minimum_size.x = 322
	DemoPalette.secondary(_extract)
	_extract.custom_minimum_size.y = 40
	_extract.pressed.connect(_cash_out)
	_hub.new_job_pressed.connect(_enter)
	_game.data_offered.connect(_on_data_offered)
	_game.job_ended.connect(_finish)
	_reward.picked.connect(_on_picked)
	_game.deck_requested.connect(_open_deck.bind(_game))
	_reward.deck_requested.connect(_open_deck.bind(_reward))
	DemoPalette.secondary(_market_deck)
	_market_deck.text = "VIEW DECK"
	_market_deck.position = Vector2(1060, 24)
	_market_deck.size = Vector2(196, 40)
	_market_deck.hide()
	_market_deck.pressed.connect(_open_deck.bind(_relay))
	add_child(_market_deck)
	_relay.visibility_changed.connect(func() -> void:
		if not _relay.visible:
			_market_deck.hide())
	add_child(_deck_view)
	_deck_view.closed.connect(_close_deck)
	_deck_view.chosen.connect(_purge)
	_relay.purge_requested.connect(_choose_purge)
	_show_hub()


func _close_game() -> void:
	var tree := get_tree()
	process_mode = Node.PROCESS_MODE_DISABLED
	var audio := AudioManager.instance()
	if audio != null:
		audio.stop_all()
	# Stopping playback is asynchronous. Let the mixer retire outstanding voices.
	tree.create_timer(0.1, true, false, true).timeout.connect(tree.quit)


## seed_value < 0 rolls a clock seed. Tests pass a fixed seed.
func start_job(seed_value: int = -1, use_rig := true) -> void:
	var seed := seed_value
	if seed < 0:
		seed = int(Time.get_unix_time_from_system())
		if seed <= 0:
			seed = 1
	engine = JobEngine.create({
		"seed": seed,
		"starter_deck": &"standard_issue",
		"unlock_all": false,
		"protocols": true,
		"rig": use_rig and enable_rig,
		"routes": true,
		"route_version": NetworkRoutes.VERSION,
		"pilot": pilot,
	})
	_notice.hide()
	_at_market = false
	_history.clear()
	_history_from_hub = false
	_game.history_button.disabled = true
	_hub_history.hide()
	engine.start()
	_runs = 0
	_interrupts = 0
	_breaches = 0
	_peak = 0
	_recap.hide()
	_haul = 0
	if engine.job.phase == JobState.Phase.AWAITING_DATA:
		_hub.hide()
		_game.hide()
		_game.process_mode = Node.PROCESS_MODE_DISABLED
		_reward.show()
		_reward.show_pending(engine.job.pending_data, "", engine.job)
	else:
		_open_level()


func _open_deck(from: Control) -> void:
	if engine == null or _deck_view.visible:
		return
	_deck_from = from
	_notice.hide()
	from.process_mode = Node.PROCESS_MODE_DISABLED
	_deck_view.open(engine.job)


func _choose_purge() -> void:
	if engine == null or _deck_view.visible:
		return
	_deck_from = _relay
	_purging = true
	_notice.hide()
	_relay.process_mode = Node.PROCESS_MODE_DISABLED
	var job := engine.job
	var price := ShopGenerator.purge_price(job)
	_deck_view.choose(job, "PURGE A CARD", "Choose the card to remove, then confirm.", "PURGE",
		func(card: CardInstance) -> String:
			var special := " (%s)" % TooltipContent.special_name(card) if card.has_effect() else ""
			return "Remove %s%s for %d Creds. Your deck goes from %d to %d cards." % [
				TooltipContent.command_title(card), special, price, job.deck.size(), job.deck.size() - 1])


func _purge(uid: int) -> void:
	_close_deck()
	_trade(Commands.purge(uid))


func _close_deck() -> void:
	_deck_from.process_mode = Node.PROCESS_MODE_INHERIT
	if _deck_from == _game:
		_game.restore_board_focus()
	elif _deck_from == _reward:
		_reward.focus_deck_button()
	elif _purging:
		_relay.board.purge.grab_focus()
	else:
		_market_deck.grab_focus()
	_purging = false


func _open_level() -> void:
	_route_receipt = ""
	_fired_ice.clear()
	_map.hide()
	_relay.hide()
	_reward.visible = false
	_hub.visible = false
	AudioManager.music(&"combat", self)
	_game.process_mode = Node.PROCESS_MODE_INHERIT
	_game.visible = true
	_game.bind_live(engine)
	if not engine.job.level.main.ice.is_empty():
		_contact(engine.job.level.main)


func _on_data_offered() -> void:
	_game.settle_score()
	_notice.hide()
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	_summary = _game.last_summary if engine.job.pending_data.source == &"clear" else {}
	if engine.job.pending_data.get("operation", &"") == PilotRules.COMPILER:
		_compiler.open(engine.job)
		return
	_reward.visible = true
	_reward.show_pending(engine.job.pending_data, _game.last_breach_name, engine.job)


func _on_picked(index: int) -> void:
	var source: StringName = engine.job.pending_data.get("source", &"")
	var editing: bool = engine.job.pending_data.get("operation", &"") == PilotRules.COMPILER
	var events := engine.apply(Commands.pick_data(index))
	if editing and not GameEvents.is_rejected(events):
		_game.refresh_compiled_hand()
	if GameEvents.is_rejected(events):
		if not engine.job.pending_data.is_empty():
			_reward.show_pending(engine.job.pending_data, _game.last_breach_name, engine.job)
		_reward.visible = true
		return
	if GameEvents.level_ended(events):
		_summary = GameEvents.level_summary(events, engine.job.level)
	# A breach that also clears the Server offers both rewards, one after the other.
	if not engine.job.pending_data.is_empty():
		_reward.show()
		_reward.show_pending(engine.job.pending_data, _game.last_breach_name, engine.job)
		return
	_reward.visible = false
	if source == &"cache":
		if index < 0:
			_route_receipt += "    ·    Card skipped"
		else:
			var card: CardInstance = engine.job.deck.back()
			_route_receipt += "    ·    Added " + TooltipContent.command_title(card)
		_game.hide()
		_market()
	elif source == &"jack_in":
		_open_level()
	elif not _summary.is_empty():
		var summary := _summary
		_summary = {}
		_finish(summary)
	else:
		_game.process_mode = Node.PROCESS_MODE_INHERIT
		_game.resume_after_data()


func _finish(summary: Dictionary) -> void:
	_reward.visible = false
	_game.visible = false
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	AudioManager.music(&"hub", self)
	_hub.visible = true
	summary["servers_cleared"] = engine.job.levels_cleared
	if pilot:
		summary["server_count"] = 2
	if bool(summary.get("job_lost", false)):
		if engine.job.rig and engine.job.trace >= RigRules.LIMIT:
			summary["lose_reason"] = "trace"
		else:
			summary["lose_reason"] = "runs"
		summary["payout_lost"] = true
	_hub.show_result(summary)
	_recap.text = "%d RUNS     /     %d BREACHES     /     %d INTERRUPTS     /     PEAK %d     /     SEED %d" % [
		_runs, _breaches, _interrupts, _peak, engine.job.seed_value]
	_recap.show()
	var routing := engine.job.phase == JobState.Phase.ROUTE
	_at_market = routing or engine.job.phase == JobState.Phase.SHOP
	_haul = Extraction.payout(engine.job)
	if _at_market:
		var next := LevelTable.level(engine.job.level_number + 1)
		_hub.get_node("%NextTarget").text = "NEXT   /   %s    ·    %d    /    ICE ENCRYPTED" % [next.name, LevelTable.target_for(engine.job, engine.job.level_number + 1)]
		var deeper := routing and NetworkRoutes.deep_dive(engine.job)
		_hub.get_node("%NewJob").text = "GO DEEPER" if deeper else ("PLOT ROUTE" if routing else "VISIT MARKET")
		_hub.get_node("%Tagline").text = "Entering the market commits you to the next server. Failure wipes your Payout."
		if deeper:
			var next_market := engine.job.level_number == NetworkRoutes.MARKET_AFTER_LEVEL
			_hub.get_node("%Tagline").text = "Trace %d / 100    ·    Next Server +%d per Run before ICE and Security. Your Payout stays at risk.%s" % [
				engine.job.trace, RigRules.base_trace(engine.job, engine.job.level_number + 1),
				" The Market is open before Secure Archives." if next_market else ""]
		elif routing:
			_hub.get_node("%Tagline").text = "Trace %d / 100    ·    Next Server +%d per Run before ICE and Security. Your Payout is at risk." % [engine.job.trace,
				RigRules.base_trace(engine.job, engine.job.level_number + 1)]
		_extract.text = "JACK OUT    /    PAYOUT %d" % _haul
		_extract.show()
		_seed_entry.hide()
		var stakes := routing and Extraction.active(engine.job)
		_hub.get_node("%Tagline").visible = not stakes
		_hub.get_node("%NextTarget").visible = not stakes
		_stakes.hide()
		if stakes:
			_stakes.open(engine.job)
	else:
		if summary.job_won:
			_bank()
		else:
			_haul = 0
		_reset_hub()
		if engine.job.rig and engine.job.trace >= RigRules.LIMIT:
			_hub.get_node("%Tagline").text = "Traced at 100. Interrupt ICE or cool Trace at a relay."


func _enter() -> void:
	if _at_market:
		_hub.hide()
		_notice.hide()
		if engine.job.phase == JobState.Phase.ROUTE and NetworkRoutes.deep_dive(engine.job):
			_go_deeper()
		elif engine.job.phase == JobState.Phase.ROUTE:
			_map.open(engine.job, _haul)
		else:
			_market()
	else:
		start_job(int(_seed_entry.text) if _seed_entry.text.is_valid_int() else -1)


func _go_deeper() -> void:
	var events := engine.apply(Commands.go_deeper())
	if GameEvents.is_rejected(events):
		return
	AudioManager.sfx(&"ui_press")
	_at_market = engine.job.phase == JobState.Phase.SHOP
	if engine.job.phase == JobState.Phase.SHOP:
		_market()
	elif engine.job.phase == JobState.Phase.LEVEL:
		_open_level()


func _show_database_discovery(label: String) -> void:
	_notice.text = ("COMPILER ONLINE\nRewrite one chip" if pilot and label == "First Script executed" else "DATABASE ONLINE\n%s" % label)
	_notice.show()
	_notice_timer.start(3.0)
	AudioManager.sfx(&"probe_reveal")


func _back_from_map() -> void:
	_map.hide()
	_hub.show()
	_hub.get_node("%NewJob").grab_focus()


func _choose_route(id: String) -> void:
	if not _map.visible:
		return
	var events := engine.apply(Commands.choose_route(id))
	if GameEvents.is_rejected(events):
		return
	for event in events:
		if event.type == &"RouteChosen":
			if id == NetworkRoutes.MARKET:
				_route_receipt = "+%d %s" % [event.data.creds, "Cred" if event.data.creds == 1 else "Creds"]
			elif event.data.trace_delta == 0:
				_route_receipt = "Trace already at zero"
			else:
				_route_receipt = "%+d Trace" % event.data.trace_delta
			break
	_map.hide()
	AudioManager.sfx(&"ui_press")
	if engine.job.phase == JobState.Phase.AWAITING_DATA:
		_reward.show()
		_reward.show_pending(engine.job.pending_data, "", engine.job)
	else:
		_market()


func _market() -> void:
	for id in engine.job.shop.daemon_slots:
		if id != &"":
			profile.remember("daemons", str(id))
	if engine.job.rig:
		for id in ShopGenerator.hardware_offers(engine.job):
			profile.remember("hardware", str(id))
	_relay.market(engine.job, _route_receipt)
	_market_deck.show()


func _trade(command: Command) -> void:
	var events := engine.apply(command)
	if GameEvents.is_rejected(events):
		return
	AudioManager.sfx(&"ui_press")
	if engine.job.phase == JobState.Phase.LEVEL:
		_at_market = false
		_open_level()
	else:
		_notice.hide()
		_market()


func _contact(node: TargetNode) -> void:
	_notice.hide()
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	_game.hide()
	for ice in node.ice:
		profile.remember("ice", str(ice.ice_id))
	_relay.contact(engine.job, node, profile, _fired_ice)
	AudioManager.sfx(&"probe_reveal")


func _open_history(from_hub: bool) -> void:
	_history_from_hub = from_hub
	_notice.hide()
	_hub.hide()
	_game.hide()
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	_relay.history(_history, _history.size() - 1)


func _resume() -> void:
	_relay.hide()
	if _history_from_hub:
		_history_from_hub = false
		_hub.show()
		_hub_history.grab_focus()
		return
	_game.process_mode = Node.PROCESS_MODE_INHERIT
	_game.show()
	_game.resume_after_data()
	_game.restore_board_focus()


func _bank() -> void:
	var record := _haul > _best
	_best = maxi(_haul, _best)
	profile.record_payout(_best)
	_hub.get_node("%Status").text = "Payout secured   +%d    /    %s   %d" % [_haul, "New best" if record else "Best", _best]


func _cash_out() -> void:
	var servers := engine.job.levels_cleared if engine != null else 0
	_bank()
	_hub.get_node("%Verdict").text = "EXTRACTED"
	_hub.get_node("%Status").text += "\nServers breached  %d / %d" % [servers, 2 if pilot else 4]
	_reset_hub()
	engine = null
	_hub.get_node("%NewJob").grab_focus()


func _reset_hub() -> void:
	_at_market = false
	_extract.hide()
	_stakes.hide()
	_hub.get_node("%Tagline").show()
	_hub.get_node("%NextTarget").show()
	_seed_entry.clear()
	_seed_entry.show()
	_hub.get_node("%NewJob").text = _hub.copy.hub_cta
	_hub.get_node("%Tagline").text = "Match ranks or build a sequence. Reach the target in six Runs."
	_hub.get_node("%NextTarget").text = "01 / 04     Public Gateway     ·     Target %d     ·     Best Payout %d" % [LevelTable.DEMO_TARGETS[0], _best]


	if pilot:
		_hub.get_node("%Tagline").text = "Two layers  /  Try pairing different tens, then breach the Compiler."
		_hub.get_node("%NextTarget").text = "01 / 02     Public Gateway     ·     Target 450     ·     Best Payout %d" % _best


func _setup_seed_entry(box: Node) -> void:
	_seed_entry.placeholder_text = "Seed (optional)"
	_seed_entry.tooltip_text = "Enter a seed from a Job recap to play the same Job. Leave it empty for a new one."
	var plate := StyleBoxFlat.new()
	plate.bg_color = DemoPalette.NAVY_1
	plate.border_color = DemoPalette.BORDER
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(4)
	_seed_entry.add_theme_stylebox_override("normal", plate)
	_seed_entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seed_entry.custom_minimum_size = Vector2(322, 40)
	_seed_entry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_seed_entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_seed_entry.text_changed.connect(func(text: String) -> void:
		var digits := ""
		for c in text:
			if c >= "0" and c <= "9":
				digits += c
		digits = digits.left(SEED_DIGITS)
		if digits != text:
			_seed_entry.text = digits
			_seed_entry.caret_column = digits.length())
	_seed_entry.text_submitted.connect(func(_text: String) -> void: _enter())
	box.add_child(_seed_entry)


func _show_hub() -> void:
	_reset_hub()
	_reward.visible = false
	_game.visible = false
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	_hub.visible = true
	AudioManager.music(&"hub", self)




func _track(events: Array) -> void:
	var entry := ScorePlayback.summarize(events)
	entry[0] = "%s    /    %s" % [engine.job.level.level_name, entry[0]]
	_history.append(entry)
	_remember_routines(events)
	_hub_history.show()
	_game.history_button.disabled = false
	var script_id := -1
	for ev in events:
		match ev.type:
			&"RunCommitted":
				script_id = ev.data.combo
			&"HandScored":
				if script_id >= 0 and profile.record(script_id, ev.data.hand_score):
					_show_discovery(script_id)
				_runs += 1
				_peak = maxi(_peak, int(ev.data.hand_score))
			&"DatabaseBreached":
				_breaches += 1
			&"SubroutineFired":
				_fired_ice[ev.data.ice_uid] = true
				if ev.data.broken:
					_interrupts += 1

## ICE that has fired stays known: Inspect ICE lists its subroutines from then on.
func _remember_routines(events: Array) -> void:
	var seen: Array = []
	for ev in events:
		if ev.type == &"RunCommitted":
			var node := engine.job.level.target(ev.data.target)
			if node != null:
				seen = node.ice.map(func(i: IceInstance) -> StringName: return i.ice_id)
		# A breached Database is already closed here, so its ICE is only in the events.
		elif ev.type in [&"IceDestroyed", &"SubroutineFired"]:
			seen.append(ev.data.ice_id)
	for id in seen:
		profile.remember("ice_sub", str(id))


func _setup_notice() -> void:
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.add_theme_color_override("font_color", DemoPalette.CREAM)
	_notice.add_theme_font_size_override("font_size", 15)
	var plate := StyleBoxFlat.new()
	plate.bg_color = DemoPalette.NAVY_2
	plate.border_width_left = 4
	plate.border_color = DemoPalette.TEAL
	_notice.add_theme_stylebox_override("normal", plate)
	_notice.position = Vector2(878, 66) if pilot else Vector2(684, 650)
	_notice.size = Vector2(370, 66)
	_notice.hide()
	add_child(_notice)
	add_child(_notice_timer)
	_notice_timer.one_shot = true
	_notice_timer.timeout.connect(_notice.hide)


func _show_discovery(id: int) -> void:
	_notice.text = "NEW SCRIPT    /    %s\n%s\n%s" % [Protocols.SCRIPTS[id].to_upper(),
		DiscoveryProfile.PATTERNS[id], DiscoveryProfile.effect(id)]
	_notice.show()
	_notice_timer.start(3.0)
	AudioManager.sfx(&"probe_reveal")


func _warn_trace(gain: int, discard: bool, unread: bool) -> void:
	_notice.hide()
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	_game.hide()
	_relay.warn_trace(engine.job.trace, gain, discard, _confirm_trace.bind(discard),
		not discard and not unread and _game.trace_depends_on_ice(), unread)


func _confirm_trace(discard: bool) -> void:
	_resume()
	_game.commit_after_warning(discard)
