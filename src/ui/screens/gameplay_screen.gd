@tool
class_name GameplayScreen
extends Control
## Combat HUD wireframe (Phase 2): Environment / HUD / OverlayLayer nesting around the Japan Ramen layout.
## EncounterBar, TerminalWindow stack, targets, Daemon slots, ExecutionBuffer + hand, compact Run/Discard,
## and InteractionWindow for Pay Scrape. Preview uses the engine; banking fills the bar.

const RunnerTerminal = preload("res://src/ui/components/runner_terminal.gd")

## Indices of the hand cards that start in the selected row.
@export var initial_selection: Array[int] = [1, 2, 4, 5, 6]
## The NightMarket sample. The slice sets this false and calls bind_live with a JobEngine.
@export var use_sample := true

var _live: JobEngine
@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

signal contact_requested(node: TargetNode)
var _seen: Dictionary = {}
## Best Power of this Job, for the "new best hand" stamp.
var _best_hand := 0
@onready var _field := NetworkField.new()
@onready var _shell := RunnerTerminal.new()
@onready var _hardware_dock := Control.new()

var _revealed_ice: Dictionary = {}
var _ice_decoded: Dictionary = {}
var _breakdown_offered := false
@onready var _encounter := preload("res://src/ui/components/ice_encounter.gd").new()
@onready var _security := preload("res://src/ui/components/security_overlay.gd").new()
@onready var _brief := RichTextLabel.new()
## What the selected cards' protocols do, right under the cards.
@onready var _protocol_line := RichTextLabel.new()
@onready var _guide := Button.new()
signal trace_warning(gain: int, discard: bool, unread: bool)
var profile := DiscoveryProfile.new()
var _hint_key := ""
var _sort_buttons: Array[Button] = []
var _next_sort_by_protocol := false
@onready var _hint := Label.new()
signal history_requested
var _playing_score := false
var _fast_forward: bool:
	get:
		return _sequence.skipped
	set(value):
		_sequence.skipped = value
@onready var _sequence := ScoreSequence.new()
@onready var _marker := TimingMarker.new()
## The timing of the next Run once Run was pressed. A warning or a pop-up does not give a second try.
var _timing := &""
var _pacing_remaining := 1
@onready var history_button := Button.new()
@onready var deck_button := Button.new()
signal guide_requested
signal resolved(events: Array)
@onready var _inspect := Button.new()
signal data_offered
signal deck_requested
signal job_ended(summary: Dictionary)
signal database_discovered(label: String)

@onready var _board: HandBoard = %Board
@onready var _main_hud: MainServerHUD = %MainServerHUD
@onready var _hand_name: HandNameBanner = %HandName
@onready var _pad: ActionPad = %Actions
@onready var _draw: DrawDock = %DrawDock
@onready var _system: SystemDock = %SystemDock
@onready var _terminal: TerminalTarget = %TerminalTarget
@onready var _archive: DatabaseNode = %NodeZone.get_node("Database1")
@onready var _vault: DatabaseNode = %NodeZone.get_node("Database2")
@onready var _cache: DatabaseNode = %NodeZone.get_node("Database3")
@onready var _deep: DatabaseNode = %NodeZone.get_node("Database4")
@onready var _target_ring: Control = %NodeZone.get_node("TargetRing")
@onready var _window: InteractionWindow = %InteractionWindow
@onready var _pay_prompt: PayScrapePrompt = %PayScrapePrompt
@onready var _cascade: ScoreCascade = %ScoreCascade
@onready var _overlay: Control = $OverlayLayer

## Pause after a breach so the hit reads before the reward opens; skipped with reduced motion.
const BREACH_BEAT := 0.32
## Pause after spent cards leave and before the hand refills. Reduced motion skips it.
const REFILL_BEAT := 0.32
## Very low screen shake when ICE fires.
const ICE_SHAKE_PX := 3.0
## How long the stopped marker shows before the hand scores.
const TIMING_BEAT := 0.3

var sample: Dictionary
var _net_log := GameplayNetLog.new()
var _run_fx := GameplayRunFx.new()
var _db_views := GameplayDatabaseViews.new()
var _chain: Array[Control] = []
var _pay_scrape_open := false
var _busy := false
## Live scrape prompt: row index → ICE uid, cleared when the player confirms.
var _scrape_uids: Array[int] = []
var _scrape_waiting := false
var _scrape_choice: Array[int] = []
## Frozen at selection / Pay Scrape commit so the prompt cannot settle a different hand.
var _preview: HandPreview
## Cards committed when Pay Scrape opened (spent on confirm even if the board later changes).
var _committed: Array[CardView] = []
var _home := Vector2.ZERO


## The summary of the last cleared Server, held while its reward offer is open.
var last_summary: Dictionary = {}
var last_breach_name: String:
	get:
		return _net_log.last_breach_name


func _ready() -> void:
	if Engine.is_editor_hint():
		_board.set_selection(initial_selection)
		return
	_field.hide()
	$Environment.add_child(_field)
	$Environment.move_child(_field, %NodeZone.get_index())
	_field.main_requested.connect(_select_target.bind(TargetNode.MAIN_ID))
	_shell.position = %TerminalWell.position
	_shell.size = %TerminalWell.size
	_shell.handle = copy.runner_handle.to_lower() + "@netrun"
	_shell.hide()
	$HUD.add_child(_shell)
	var main := _main_hud.get_node("Main") as Control
	main.focus_entered.connect(_shell.show_focus.bind(true))
	main.focus_exited.connect(_shell.show_focus.bind(false))
	_hardware_dock.position = Vector2(1030, 389)
	_hardware_dock.size = Vector2(230, 54)
	_hardware_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hardware_dock.hide()
	$HUD.add_child(_hardware_dock)
	for i in 2:
		var socket := Control.new()
		socket.name = "HardwareSlot%d" % (i + 1)
		socket.position = Vector2(i * 68, 4)
		socket.size = Vector2(48, 48)
		_hardware_dock.add_child(socket)
	for i in 2:
		var button := Button.new()
		button.text = "Rank   Alt R" if i == 0 else "Protocol   Alt P"
		button.position = Vector2(694 + i * 165, CombatLayout.SORT_Y)
		button.size = Vector2(158, 36)
		var key := InputEventKey.new()
		key.keycode = KEY_R if i == 0 else KEY_P
		key.alt_pressed = true
		button.shortcut = Shortcut.new()
		button.shortcut.events = [key]
		button.pressed.connect(_sort_hand.bind(i == 1))
		$HUD.add_child(button)
		_sort_buttons.append(button)
	var sort_caption := Label.new()
	sort_caption.text = "[S] SORT"
	sort_caption.position = Vector2(616, CombatLayout.SORT_Y + 8)
	sort_caption.add_theme_color_override("font_color", DemoPalette.TEXT_DIM)
	sort_caption.add_theme_font_size_override("font_size", 14)
	$HUD.add_child(sort_caption)
	_guide.position = Vector2(16, 604)
	_guide.size = Vector2(248, 38)
	_guide.text = "SCRIPT LIBRARY"
	_hint.position = Vector2(1030, 460)
	_hint.size = Vector2(230, 90)
	_hint.add_theme_color_override("font_color", DemoPalette.AMBER)
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	$HUD.add_child(_hint)
	_guide.visible = not use_sample
	_guide.pressed.connect(func() -> void:
		if not _busy and not _pay_scrape_open:
			guide_requested.emit())
	$HUD.add_child(_guide)
	history_button.position = Vector2(1060, 664)
	history_button.size = Vector2(200, 36)
	history_button.text = "RUN HISTORY"
	history_button.visible = not use_sample
	history_button.disabled = true
	history_button.pressed.connect(func() -> void:
		if not _busy and not _pay_scrape_open:
			history_requested.emit())
	$HUD.add_child(history_button)
	_brief.position = Vector2(1030, 88)
	_brief.size = Vector2(234, 210)
	_brief.bbcode_enabled = true
	_brief.add_theme_constant_override("line_separation", 0)
	_brief.scroll_active = false
	_brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief.add_theme_font_size_override("normal_font_size", 15)
	_brief.mouse_filter = MOUSE_FILTER_IGNORE
	_brief.hide()
	$HUD.add_child(_brief)
	_protocol_line.name = "ProtocolLine"
	_protocol_line.position = Vector2(258, 524)
	_protocol_line.size = Vector2(764, 34)
	_protocol_line.bbcode_enabled = true
	_protocol_line.scroll_active = false
	_protocol_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_protocol_line.mouse_filter = MOUSE_FILTER_IGNORE
	_protocol_line.texture_filter = TEXTURE_FILTER_NEAREST
	_protocol_line.add_theme_font_override("normal_font", ScoreSequence.PIXEL)
	_protocol_line.add_theme_font_size_override("normal_font_size", 32)
	_protocol_line.add_theme_color_override("default_color", DemoPalette.CREAM)
	_protocol_line.add_theme_color_override("font_outline_color", DemoPalette.TERMINAL_INK)
	_protocol_line.add_theme_constant_override("outline_size", 6)
	$HUD.add_child(_protocol_line)
	$HUD.add_child(_security)
	_sequence.shell = _shell
	_sequence.cascade = _cascade
	_sequence.screen = self
	$OverlayLayer.add_child(_sequence)
	_marker.name = "TimingMarker"
	$Environment.add_child(_marker)
	$Environment.move_child(_marker, %NodeZone.get_index() + 1)
	# The press is the timing, not the release.
	_pad.run_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	$OverlayLayer.add_child(_encounter)
	for button in [_pad.run_button, _inspect]:
		button.mouse_entered.connect(_update_details)
		button.mouse_exited.connect(_update_details)
		button.focus_entered.connect(_update_details)
		button.focus_exited.connect(_update_details)
	_inspect.position = Vector2(16, 652)
	_inspect.size = Vector2(248, 38)
	_inspect.text = "INSPECT ICE"
	_inspect.hide()
	$HUD.add_child(_inspect)
	_inspect.pressed.connect(func() -> void:
		if not _busy and not _pay_scrape_open and target() != null:
			contact_requested.emit(target()))
	# Top right, beside Menu: the bottom corner belongs to Run, Discard and Run History.
	deck_button.position = Vector2(1026, 18)
	deck_button.size = Vector2(124, 36)
	deck_button.text = "VIEW DECK"
	deck_button.visible = not use_sample
	deck_button.pressed.connect(func() -> void:
		if not _busy and not _pay_scrape_open:
			deck_requested.emit())
	$HUD.add_child(deck_button)
	for utility in [_guide, _inspect, history_button, deck_button] + _sort_buttons:
		DemoPalette.secondary(utility)
	_main_hud.main_selected.connect(_select_target.bind(TargetNode.MAIN_ID))
	_home = position
	_sequence.home = _home
	_net_log.copy = copy
	_net_log.terminal = _terminal
	_run_fx.overlay = _overlay
	_run_fx.pad = _pad
	_run_fx.terminal = _terminal
	_run_fx.screen = self
	_run_fx.home = _home
	_run_fx.ice_shake_px = ICE_SHAKE_PX
	_pad.run_pressed.connect(resolve_run)
	_pad.discard_pressed.connect(resolve_discard)
	_board.selection_changed.connect(_on_selection_changed)
	_board.layout_changed.connect(_link_focus)
	_pay_prompt.choice_changed.connect(_on_pay_choice_changed)
	_pay_prompt.pay_confirmed.connect(_on_pay_confirmed)
	_pay_prompt.pay_nothing.connect(_on_pay_confirmed)
	if use_sample:
		_open_sample()


func _open_sample() -> void:
	sample = InPcSample.make()
	var level: LevelState = sample["level"]
	var job: JobState = sample["job"]
	_main_hud.bind_level(level)
	_main_hud.set_run_info(job.seed_value, String(level.rule), job.creds, level.level_name)
	_system.bind_programs([&"overclock", &"cache_line"], 3)
	InPcSample.seed_mid_run_piles(_board, job, level)
	_refresh_draw_dock()
	for pair in [[_archive, sample["archive"]], [_vault, sample["vault"]], [_cache, sample["cache"]]]:
		var node: DatabaseNode = pair[0]
		var target: TargetNode = pair[1]
		node.target_uid = target.uid
		GameplayDatabaseViews.apply(node, target, level.target_score)
		node.selected.connect(_select_target.bind(target.uid))
	_board.set_selection(initial_selection)
	_refresh_target_ring()
	_refresh_main_links()
	_net_log.jack_in()


## Binds the Open Board to a live job (Level 1 from JobEngine.start). Commands replace the sample's local score edits.
func bind_live(engine: JobEngine) -> void:
	if _encounter.visible:
		_pay_scrape_open = false
		_board.interaction_locked = false
		_busy = false
		_encounter.cancel()
	_security.reset()
	_brief.hide()
	if _live != engine:
		_best_hand = 0
	_live = engine
	_timing = &""
	_marker.board = null
	_seen.clear()
	_revealed_ice.clear()
	_ice_decoded.clear()
	_breakdown_offered = false
	if _cascade != null:
		_cascade.hide_cascade()
	var job := engine.job
	var level := job.level
	sample = {"job": job, "level": level}
	_net_log.last_breach_name = ""
	_net_log.jack_in()
	_board.clear_cards()
	_board.add_cards(level.hand)
	_shell.visible = job.protocols
	%TerminalWell.visible = not job.protocols
	_terminal.visible = not job.protocols
	# Keep the menu and the keyboard Main target, with its focus cue on the shell.
	for child in _main_hud.get_children():
		if child is CanvasItem and child.name != "Menu":
			child.modulate.a = 0.0 if job.protocols else 1.0
	var main := _main_hud.get_node("Main") as Control
	main.position = _shell.position + Vector2(7, 41) if job.protocols else Vector2(16, 8)
	main.size = Vector2(234, 123) if job.protocols else Vector2(284, 56)
	_main_hud.get_node("Hit").visible = not job.protocols
	_field.visible = job.protocols
	_main_hud.get_node("NetworkLinks").visible = not job.protocols
	if job.protocols:
		_field.place_nodes(_database_nodes(), level.databases.size())
	_wire_databases()
	_main_hud.bind_level(level)
	_refresh_chrome()
	_rebuild_preview()
	preview_scrape()
	_refresh_main_links()
	_link_focus()


## Snaps the Main Server count-up to the banked score, so a paused screen never shows a half-counted value.
func settle_score() -> void:
	_main_hud.finish_count()
	if _playing_score and _shell.visible:
		_fast_forward = true
		_shell.sync(_live.job, "")


## After a data pick, the hand is unchanged; piles, Creds and the target ring may have moved.
func refresh_compiled_hand() -> void:
	_board.clear_cards()
	_board.add_cards(_live.job.level.hand)
	for view in _board.add_cards(_live.job.level.salvage):
		view.modulate = DemoPalette.TEAL
		view.set_meta("salvage", true)


func resume_after_data() -> void:
	if _live.job.pilot:
		_timing = &""

	_busy = false
	_ensure_live_target()
	_refresh_databases()
	_refresh_chrome()
	_rebuild_preview()
	preview_scrape()
	_link_focus()


func _refresh_draw_dock() -> void:
	var level: LevelState = sample["level"]
	_draw.set_counts(level.draw_pile.size(), level.discard_pile.size())
	_terminal.set_piles(level.draw_pile.size(), level.discard_pile.size())


## Moves spent cards into the discard pile, removes their views, draws `draw_count` cards (or up to hand size when
## `draw_count` is negative), and refreshes the Draw dock. Reshuffles discard into draw when the draw pile runs dry.
func _spend_and_refill(spent: Array[CardView], draw_count: int = -1, exit := HandBoard.Exit.NONE) -> void:
	var level: LevelState = sample["level"]
	var job: JobState = sample["job"]
	for card in spent:
		var inst: CardInstance = level.find_play_card(_board.uid_of(card))
		if inst == null:
			continue
		level.hand.erase(inst)
		level.discard_pile.append(inst)
	await _board.remove_cards(spent, exit, _target_anchor(level.selected_target))
	var n := draw_count if draw_count >= 0 else maxi(0, level.hand_size - level.hand.size())
	if n > 0:
		await _pause_before_refill()
	var drawn: Array[CardInstance] = CardPiles.draw(job, level, n)
	if not drawn.is_empty():
		_board.add_cards(drawn)
	_refresh_draw_dock()


func _input(event: InputEvent) -> void:
	if _playing_score and event is InputEventKey and event.keycode == KEY_SPACE:
		if event.pressed and not event.echo:
			_sequence.hurry()
		get_viewport().set_input_as_handled()
		return
	if _playing_score and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_sequence.hurry()
		get_viewport().set_input_as_handled()
		return
	if _pay_scrape_open or _window.is_open():
		return
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_S and event.get_modifiers_mask() == 0:
		_sort_hand(_next_sort_by_protocol)
		get_viewport().set_input_as_handled()
		return
	if _chain.is_empty() or get_viewport().gui_get_focus_owner() != null:
		return
	if event.is_action_pressed(&"ui_focus_next"):
		_chain[0].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_focus_prev"):
		_chain[_chain.size() - 1].grab_focus()
		get_viewport().set_input_as_handled()


func target() -> TargetNode:
	var level: LevelState = sample["level"]
	return level.target(level.selected_target)


func selected_instances() -> Array:
	var out: Array = []
	var level: LevelState = sample["level"]
	for card in _board.selected_cards():
		var uid := _board.uid_of(card)
		if _live != null:
			var live := level.find_play_card(uid)
			if live != null:
				out.append(live)
				continue
		out.append(card.to_instance(uid))
	return out


func _rebuild_preview() -> void:
	var node := target()
	var cards: Array = []
	if node != null:
		cards = selected_instances()
	else:
		# A consumed Database leaves no target. Previewing that with a hand crashes the resolver.
		node = (sample["level"] as LevelState).main
	_preview = HandPreview.new(sample["job"], node, cards, _live != null and _ice_unread(node))


func _on_selection_changed(uids: Array[int]) -> void:
	if not _pay_scrape_open:
		_rebuild_preview()
		preview_scrape()
	_refresh_pad(uids.size())
	_link_focus()


func _refresh_pad(selected_count: int) -> void:
	var level: LevelState = sample["level"]
	var run_only := false
	if _live != null:
		for card in _board.selected_cards():
			var inst := level.find_play_card(_board.uid_of(card))
			if inst != null and inst.salvage:
				run_only = true
				break
	_pad.set_state(
		selected_count,
		level.runs_left,
		level.discards_left,
		_pay_scrape_open or _busy,
		level.runs_total,
		level.discards_total,
		run_only
	)


## Runs and discards left, read from the level the moment an action lands — before the refill beat.
func _refresh_action_counters() -> void:
	_refresh_pad(_board.selected_cards().size())


func preview_scrape(paid_rows: Array[int] = []) -> Settlement:
	var level: LevelState = sample["level"]
	if _preview == null:
		_rebuild_preview()
	var outcome := _preview.settlement(paid_rows)
	var gain := outcome.main_gain if outcome != null else 0
	var breach := outcome != null and outcome.breach
	var combo := _preview.combo if _preview != null else ""
	var selected_n := _board.selected_cards().size()
	var has_hand := selected_n > 0 and not combo.is_empty() and combo != "No Script"
	var remaining := level.target_score - level.score
	var t := target()
	var protocols := _live != null and _live.job.protocols
	var database := t != null and not t.is_main
	var signal_comp := _preview.computation
	if protocols:
		if database:
			remaining = ScrapeRules.defense_of(_live.job, t)
		# The rig reads the hand before ICE. Keep the actual preview for settlement and lethal Trace warnings.
		if signal_comp != null and t != null and not t.ice.is_empty() and not _ice_decoded.has(t.uid):
			signal_comp = ScrapeRules.budget(_live.job, t, signal_comp.cards)
		gain = signal_comp.hand_score if signal_comp != null else 0
	_board.light_rail(selected_n)
	_hand_name.show_preview(_preview.title if _preview != null else "", gain, remaining)
	_terminal.set_hand_status(combo, selected_n, gain, remaining)
	if protocols:
		_shell.sync(_live.job, combo if has_hand else "", preview_id() if has_hand else -1)
		_shell.show_base(signal_comp.base_points if has_hand and signal_comp != null else 0,
			float(signal_comp.base_mult) if has_hand and signal_comp != null else 0.0)
		_terminal.show_signal(signal_comp, maxi(remaining, 1), breach, database)
		_show_forecast(level, t, signal_comp)
	else:
		_terminal.set_hand_eval(_preview.points, _preview.mult, _preview.hand_score, has_hand)
		_terminal.set_breach_forecast(gain, breach)
	var costs: Array[int] = []
	var prompt := false
	if t != null:
		var job: JobState = sample["job"]
		for ice: IceInstance in t.ice:
			costs.append(ScrapeRules.ice_cost(job, ice))
		# Same rule as the engine offer: Crowbar changes the cost, Lockpick can make one ICE payable.
		if _preview != null and _preview.computation != null:
			prompt = not ScrapeRules.payable_ice(job, _preview.computation, t).is_empty()
	_inspect.visible = _live != null and not costs.is_empty()
	_refresh_marker()
	_terminal.set_scrape_costs(costs, prompt)
	return outcome


func _select_target(uid: int) -> void:
	if _pay_scrape_open or _busy:
		return
	var level: LevelState = sample["level"]
	if _live != null:
		if _command_rejected(_live.apply(Commands.select_target(uid))):
			return
	else:
		level.selected_target = uid
	_refresh_target_ring()
	_rebuild_preview()
	preview_scrape()
	_link_focus()
	if _live != null and target() != null and not target().ice.is_empty():
		_revealed_ice[uid] = true
	if _live != null and uid != TargetNode.MAIN_ID and not _seen.has(uid) and not target().ice.is_empty():
		_seen[uid] = true
		contact_requested.emit(target())


func _refresh_target_ring() -> void:
	var level: LevelState = sample["level"]
	_main_hud.refresh_presence(level)
	var db: DatabaseNode = null
	for node in _database_nodes():
		if _ring_on(node, level.selected_target):
			db = node
			break
	_target_ring.visible = db != null
	if db != null:
		_target_ring.position = db.position + DatabaseNode.TARGET_RECT.position
		_target_ring.size = DatabaseNode.TARGET_RECT.size
		_target_ring.queue_redraw()
	var t := target()
	if t != null:
		if t.is_main:
			_terminal.set_target(t.node_name, -1, true)
		else:
			var defense := ScrapeRules.defense_of(sample["job"], t)
			_terminal.set_target("Database", defense, false)
	_refresh_main_links()


func _refresh_main_links() -> void:
	var points: Array[Vector2] = []
	for node in _database_nodes():
		if node.visible and not node.is_offline() and not node.is_locked():
			var rect := node.get_global_rect()
			# Top-centre, above the icon — connectors must never cross DB art or labels.
			points.append(Vector2(rect.get_center().x, rect.position.y - 8.0))
	_main_hud.set_database_anchors(points)


func _database_nodes() -> Array[DatabaseNode]:
	return [_archive, _vault, _cache, _deep]


func _ring_on(node: DatabaseNode, uid: int) -> bool:
	return node.visible and not node.is_offline() and node.target_uid != 0 and node.target_uid == uid


## The base mockup resolves pay-nothing. The post-commit prompt supplies the paid rows instead.
func resolve_run(paid_rows: Array[int] = []) -> void:
	if _live != null:
		await _resolve_live_run()
		return
	var level: LevelState = sample["level"]
	if _busy or (level.runs_left == 0 and not _pay_scrape_open):
		return
	var spent: Array[CardView] = []
	if _pay_scrape_open and not _committed.is_empty():
		spent.assign(_committed)
	else:
		spent.assign(_board.selected_cards())
	if spent.is_empty():
		# Clearing the hand under a prompt must not leave a spent run locked.
		end_pay_scrape()
		return
	var outcome := preview_scrape(paid_rows)
	if outcome == null:
		end_pay_scrape()
		return
	_busy = true
	if not _pay_scrape_open:
		level.runs_left -= 1
	_refresh_pad(spent.size())
	AudioManager.sfx(&"run")
	AudioManager.sfx(&"card_play")
	level.score += outcome.main_gain
	_main_hud.count_to(level.score)
	if outcome.main_gain > 0:
		_run_fx.popup(_target_anchor(level.selected_target), "+%d" % outcome.main_gain, DemoPalette.GREEN)
	await _spend_and_refill(spent, -1, HandBoard.Exit.PLAY)
	_busy = false
	end_pay_scrape()


func resolve_discard() -> void:
	if _live != null:
		await _resolve_live_discard()
		return
	var level: LevelState = sample["level"]
	if _busy or _pay_scrape_open or level.discards_left == 0:
		return
	var spent: Array[CardView] = []
	spent.assign(_board.selected_cards())
	if spent.is_empty():
		return
	_busy = true
	level.discards_left -= 1
	_refresh_pad(spent.size())
	var extra := 0
	for card in spent:
		var inst: CardInstance = level.find_play_card(_board.uid_of(card))
		if inst != null and inst.has_effect():
			var fx: Dictionary = CardCatalogue.EFFECTS[inst.effect_id]
			if fx["hook"] == &"recycle":
				extra += int(fx["n"])
	AudioManager.sfx(&"discard")
	await _spend_and_refill(spent, spent.size() + extra, HandBoard.Exit.DISCARD)
	_busy = false
	_refresh_pad(0)
	_rebuild_preview()
	preview_scrape()


## Mockup of the moment the Pay Scrape prompt opens: the run is already committed, so one run is spent and Run and Discard are
## locked until the prompt closes. Returns the runs left to show in the prompt, so both read the same number.
func begin_pay_scrape() -> int:
	var level: LevelState = sample["level"]
	if not _pay_scrape_open:
		_pay_scrape_open = true
		_committed.assign(_board.selected_cards())
		if _preview == null:
			_rebuild_preview()
		_board.interaction_locked = true
		level.runs_left -= 1
		_refresh_pad(_board.selected_cards().size())
		_pay_prompt.set_runs_left(level.runs_left)
		_pay_prompt.show_option(preview_scrape(_pay_prompt.paid_rows()))
		if not _window.present_hosted(_pay_prompt, true):
			level.runs_left += 1
			_committed.clear()
			_pay_scrape_open = false
			_board.interaction_locked = false
			_refresh_pad(_board.selected_cards().size())
			return level.runs_left
		_pay_prompt.open()
		# Do not rebuild the board focus chain while the modal owns focus.
	return level.runs_left


func end_pay_scrape() -> void:
	_pay_scrape_open = false
	_committed.clear()
	_board.interaction_locked = false
	if _window.is_open():
		_window.dismiss()
	_rebuild_preview()
	preview_scrape()
	_refresh_pad(_board.selected_cards().size())
	_link_focus()
	_focus_after_modal()


func _on_pay_choice_changed() -> void:
	if _scrape_waiting:
		_pay_prompt.show_option(_settlement_for_rows(_pay_prompt.paid_rows()))
		return
	if not _pay_scrape_open:
		return
	_pay_prompt.show_option(preview_scrape(_pay_prompt.paid_rows()))


func _on_pay_confirmed(rows: Array[int] = []) -> void:
	if _scrape_waiting:
		_scrape_choice = rows.duplicate()
		_scrape_waiting = false
		if _window.is_open():
			_window.dismiss()
		return
	if not _pay_scrape_open:
		return
	# Hide the modal immediately; resolve_run awaits refill before end_pay_scrape clears state.
	if _window.is_open():
		_window.dismiss()
	resolve_run(rows)


func scrape_is_open() -> bool:
	return _encounter.visible or (_scrape_waiting and _window.is_open())


## Keeps the marker on the selected target. It stays where it stopped until the Run is over.
func _refresh_marker() -> void:
	if _busy or not _timing.is_empty():
		return
	if _live == null or target() == null or not TimingMarker.wanted(_live.job) \
			or (_live.job.pilot and (not target().sync_ready or _board.selected_cards().is_empty())):
		_marker.hide()
		return
	var comp := _preview.computation if _preview != null else null
	_marker.slow = comp != null and TimingRules.running(_live.job, comp, CardInstance.DIAMONDS)
	_marker.safe = comp != null and TimingRules.running(_live.job, comp, CardInstance.HEARTS)
	_marker.coach = _live.job.pilot or (_live.job.level.index == 1 and not _board.selected_cards().is_empty())
	_marker.aim(_live.job, target(), _marker_anchor(target().uid))


func _marker_anchor(uid: int) -> Vector2:
	var node := _database_view(uid)
	return _target_anchor(uid) if node != null and uid != TargetNode.MAIN_ID \
		else _field.global_position + NetworkField.SPRITE_ORIGIN + Vector2(80, 64)


func action_busy() -> bool:
	return _busy or _scrape_waiting


## Starts a live run without the caller awaiting it, so a test can answer the scrape prompt mid-run.
func begin_live_run() -> void:
	resolve_run()


func begin_live_discard() -> void:
	resolve_discard()


## Tests and the prompt buttons both land here. `rows` indexes the payable ICE shown in the prompt.
func confirm_scrape(rows: Array[int]) -> void:
	if _encounter.visible:
		_encounter.confirm_rows(rows)
	elif _scrape_waiting:
		_on_pay_confirmed(rows)


## Skip hidden slots so forward and reverse Tab visit every available control.
func _link_focus() -> void:
	if not is_node_ready() or _pay_scrape_open or _window.is_open():
		return
	var chain: Array[Control] = []
	chain.append_array(_board.focus_chain())
	for button in [_pad.run_button, _pad.discard_button]:
		if not button.disabled:
			chain.append(button)
	chain.append(_main_hud.get_node("Main") as Control)
	for tip in find_children("Tip", "TipSource", true, false):
		if _board.is_ancestor_of(tip) or not tip.is_visible_in_tree():
			continue
		chain.append(tip)
	var menu := _main_hud.get_node("Menu") as Control
	if _guide.visible:
		chain.append(_guide)
	if _inspect.visible:
		chain.append(_inspect)
	if deck_button.visible:
		chain.append(deck_button)
	if history_button.visible and not history_button.disabled:
		chain.append(history_button)
	chain.append_array(_sort_buttons)
	chain.append(menu)
	_chain = chain
	for i in chain.size():
		chain[i].focus_next = chain[i].get_path_to(chain[(i + 1) % chain.size()])
		chain[i].focus_previous = chain[i].get_path_to(chain[(i - 1 + chain.size()) % chain.size()])
	var picked := _board.selected_cards()
	if not picked.is_empty() and not _pad.run_button.disabled:
		var last := _board.tip_of(picked[picked.size() - 1])
		# Board sits left of the pad: tip → Run via right. Keep Run↔Discard as vertical neighbors.
		last.focus_neighbor_right = last.get_path_to(_pad.run_button)
		_pad.run_button.focus_neighbor_left = _pad.run_button.get_path_to(last)


## After a modal, land on the first enabled pad button or the first hand tip — never a disabled Run.
func _focus_after_modal() -> void:
	if not _pad.run_button.disabled:
		_pad.run_button.grab_focus()
		return
	if not _pad.discard_button.disabled:
		_pad.discard_button.grab_focus()
		return
	var tips := _board.focus_chain()
	if not tips.is_empty():
		tips[0].grab_focus()


func _ice_unread(node: TargetNode) -> bool:
	return node != null and not node.ice.is_empty() and not _ice_decoded.has(node.uid)


## The Run as the player can know it. Unread ICE is left out, so nothing built on it can reveal an effect.
func _known_computation() -> RunComputation:
	var comp := _preview.computation if _preview != null else null
	if comp == null or not _ice_unread(target()):
		return comp
	return ScrapeRules.budget(_live.job, target(), comp.cards)


## True when this Run could reach the Trace limit only through ICE the player has not read.
func _unread_ice_could_trace(known: RunComputation) -> bool:
	return _ice_unread(target()) and _live.job.trace + known.trace_gain \
		+ target().ice.size() * RigRules.worst_ice_trace() >= RigRules.LIMIT


func trace_depends_on_ice() -> bool:
	var job := _live.job
	var node := target()
	if not job.protocols or node == null or node.ice.is_empty():
		return false
	var cards := selected_instances()
	var budget := ScrapeRules.budget(job, node, cards)
	if job.trace + budget.trace_gain >= RigRules.LIMIT:
		return false
	# One affordable guard may still leave lethal ICE. Reassign interrupts
	# against the remaining guards without touching the live target.
	var remaining := TargetNode.new()
	remaining.uid = node.uid
	remaining.is_main = node.is_main
	for paid in ScrapeRules.all_subsets(node.ice):
		if paid.is_empty() or ScrapeRules.total_cost(job, budget, paid) > budget.hand_score:
			continue
		remaining.ice.assign(node.ice)
		for guard in paid:
			remaining.ice.erase(guard)
		var result := RunResolver.compute(job, job.level, remaining, cards, false, true)
		if job.trace + result.trace_gain < RigRules.LIMIT:
			return true
	return false


func _resolve_live_run(confirmed := false) -> void:
	var level: LevelState = sample["level"]
	if _busy or _live.job.phase != JobState.Phase.LEVEL or level.runs_left == 0:
		return
	var uids := _selected_uids()
	if uids.is_empty():
		return
	if _preview.computation == null:
		return
	if _timing.is_empty() and _marker.visible:
		_timing = _marker.lock()
	elif _live.job.pilot and _timing.is_empty() and target().sync_ready:
		_timing = PilotRules.AUTO
	if not confirmed and _live.job.rig:
		var known := _known_computation()
		var lethal := _live.job.trace + known.trace_gain >= RigRules.LIMIT
		if lethal or _unread_ice_could_trace(known):
			trace_warning.emit(known.trace_gain, false, not lethal)
			return
	_hint.hide()
	var committed_preview := _preview.computation
	# After the commit the ICE has fired, so the playback names the Script that really scores.
	var script_name: String = Protocols.SCRIPTS[committed_preview.combo] if _live.job.protocols else _preview.combo
	var previous_score := level.score
	_busy = true
	_refresh_pad(uids.size())
	var target_uid := level.selected_target
	var command := Commands.run(target_uid, uids)
	var guarded := level.target(target_uid)
	var remaining_before := remaining_before_hit(guarded, previous_score)
	if _live.job.protocols and guarded != null and not guarded.ice.is_empty():
		_pay_scrape_open = true
		_board.interaction_locked = true
		_brief.hide()
		_security.reset()
		var purchases := await _encounter.choose(_live.job, guarded, committed_preview.cards)
		if not _pay_scrape_open:
			return
		_pay_scrape_open = false
		_board.interaction_locked = false
		command = Commands.run_with_scrape(target_uid, uids, purchases)
	if not _timing.is_empty():
		_board.interaction_locked = true
		# A moment to read the timing before the hand scores. Its bonus lands last.
		if _timing != PilotRules.AUTO:
			await get_tree().create_timer(TIMING_BEAT).timeout
		_board.interaction_locked = false
		Commands.with_timing(command, _timing)
		_timing = &""
	var events := _live.apply(command)
	if _command_rejected(events):
		_busy = false
		_refresh_action_counters()
		return
	# Older jobs without protocols still use the post-run payment offer.
	_net_log.log_run(events, level)
	AudioManager.sfx(&"run")
	AudioManager.sfx(&"card_play")
	if _live.job.protocols:
		_board.interaction_locked = true
		await _play_script(events, remaining_before, _target_anchor(target_uid))
		_board.interaction_locked = false
	var breached := _run_fx.play_run_feedback(events, target_uid, _target_anchor, _database_view)
	if GameEvents.has(events, &"PaymentOffered"):
		var paid_uids := await _prompt_scrape(events, level)
		var paid := _live.apply(Commands.pay_scrape(paid_uids))
		if _command_rejected(paid):
			_busy = false
			_scrape_waiting = false
			end_pay_scrape()
			return
		events.append_array(paid)
		_net_log.log_run(paid, level)
		if _run_fx.play_run_feedback(paid, target_uid, _target_anchor, _database_view):
			breached = true
		if _window.is_open():
			_window.dismiss()
		_pay_scrape_open = false
		_board.interaction_locked = false
	if _live.job.protocols:
		_board.interaction_locked = true
		await _transfer_damage(script_name, previous_score)
		if level.index == 4 and GameEvents.has(events, &"JobWon"):
			await _break_mirror()
		_board.interaction_locked = false
	for event in events:
		if event.type == &"HandScored":
			profile.observe_protocols(event.data)
			break
	_retire_hint()
	resolved.emit(events)
	_refresh_action_counters()
	_main_hud.count_to(level.score)
	await _sync_hand_views(HandBoard.Exit.PLAY, _target_anchor(target_uid))
	if breached and Juice.on() and is_inside_tree():
		await get_tree().create_timer(BREACH_BEAT).timeout
	var discovered_uids: Array = []
	for event in events:
		var ev := event as GameEvent
		if ev.type == &"DatabaseDiscovered":
			discovered_uids.append(int(ev.data.get("target", 0)))
			database_discovered.emit(str(ev.data.get("label", "Database discovered")))
	_refresh_databases(discovered_uids)
	_ensure_live_target()
	_busy = false
	_committed.clear()
	_refresh_chrome(false)
	_rebuild_preview()
	preview_scrape()
	_offer_breakdown()
	_link_focus()
	if command.args.has("pre_scrape") and is_visible_in_tree():
		_focus_after_modal()
	if GameEvents.level_ended(events):
		last_summary = GameEvents.level_summary(events, level)
	if GameEvents.has(events, &"DataOffered"):
		data_offered.emit()
		return
	if GameEvents.level_ended(events):
		job_ended.emit(GameEvents.level_summary(events, level))


func _resolve_live_discard(confirmed := false) -> void:
	var level: LevelState = sample["level"]
	if _busy or _live.job.phase != JobState.Phase.LEVEL or level.discards_left == 0:
		return
	var uids := _selected_uids()
	if uids.is_empty():
		return
	if not confirmed and _live.job.rig and _live.job.trace + 1 >= RigRules.LIMIT:
		trace_warning.emit(1, true, false)
		return
	_hint.hide()
	_busy = true
	_refresh_pad(uids.size())
	var events := _live.apply(Commands.discard(uids))
	if _command_rejected(events):
		_busy = false
		_refresh_action_counters()
		return
	_retire_hint()
	profile.remember("tips", "discard")
	# The discard is spent now. The hand waits REFILL_BEAT before the replacements appear.
	_refresh_action_counters()
	AudioManager.sfx(&"discard")
	await _sync_hand_views(HandBoard.Exit.DISCARD)
	var discovered_uids: Array = []
	for event in events:
		var ev := event as GameEvent
		if ev.type == &"DatabaseDiscovered":
			discovered_uids.append(int(ev.data.get("target", 0)))
			database_discovered.emit(str(ev.data.get("label", "Database discovered")))
	_refresh_databases(discovered_uids)
	_busy = false
	_refresh_chrome(false)
	_rebuild_preview()
	preview_scrape()
	_link_focus()
	if GameEvents.level_ended(events):
		job_ended.emit(GameEvents.level_summary(events, level))


## The committed hand has already encountered ICE. Payment only protects later hands.
func _prompt_scrape(events: Array, level: LevelState) -> Array:
	var rows: Array = []
	_scrape_uids.clear()
	var target := level.target(level.selected_target)
	for event in events:
		var ev := event as GameEvent
		if ev.type != &"PaymentOffered":
			continue
		var costs: Dictionary = ev.data.get("costs", {})
		for uid in ev.data.get("ice", []):
			var ice: IceInstance = target.find_ice(int(uid)) if target != null else null
			if ice == null:
				continue
			_scrape_uids.append(ice.uid)
			var descriptions := PackedStringArray()
			for effect in ice.subs:
				descriptions.append(TooltipContent.routine(effect, level.target_score))
			rows.append({
				"name": ice.ice_name,
				"cost": int(costs.get(ice.uid, costs.get(str(ice.uid), ice.scrape_cost))),
				"sub": "1 effect" if descriptions.size() == 1 else "%d effects" % descriptions.size(),
				"details": "\n".join(descriptions),
				"may_drop": ice.may_drop,
			})
	_pay_prompt.bind_offer(rows)
	# Step 8 spends the run after payment. Until then the prompt shows the engine's runs left.
	_pay_prompt.set_runs_left(level.runs_left)
	_pay_scrape_open = true
	_committed.assign(_board.selected_cards())
	_board.interaction_locked = true
	_refresh_action_counters()
	_scrape_choice.clear()
	_scrape_waiting = true
	if not _window.present_hosted(_pay_prompt, true):
		_scrape_waiting = false
		return []
	_pay_prompt.show_option(_settlement_for_rows([]))
	_pay_prompt.open()
	while _scrape_waiting and is_inside_tree():
		await get_tree().process_frame
	var paid: Array = []
	for row in _scrape_choice:
		var index := int(row)
		if index >= 0 and index < _scrape_uids.size():
			paid.append(_scrape_uids[index])
	return paid


func _settlement_for_rows(rows: Array) -> Settlement:
	var level: LevelState = sample["level"]
	# AEGIS has already recorded this combination. Recomputing now would
	# charge the repeat penalty on its first use.
	var job: JobState = sample["job"]
	var comp: RunComputation = job.pending_run.get("computation")
	if comp == null:
		return null
	var node := level.target(level.selected_target)
	var paid: Array[IceInstance] = []
	for row in rows:
		var index := int(row)
		if index < 0 or index >= _scrape_uids.size():
			return null
		paid.append(node.find_ice(_scrape_uids[index]))
	return ScrapeRules.settle(job, comp, node, paid)


func _selected_uids() -> Array:
	var uids: Array = []
	for card in _board.selected_cards():
		uids.append(_board.uid_of(card))
	return uids


func _sync_hand_views(exit := HandBoard.Exit.NONE, toward := Vector2.ZERO) -> void:
	var level: LevelState = sample["level"]
	var have: Dictionary = {}
	for card in _board.cards():
		have[_board.uid_of(card)] = card
	var keep: Dictionary = {}
	for inst: CardInstance in level.hand + level.salvage:
		keep[inst.uid] = inst
	var remove: Array[CardView] = []
	for uid in have:
		if not keep.has(uid):
			remove.append(have[uid])
	if not remove.is_empty():
		await _board.remove_cards(remove, exit, toward)
	# End of the turn is the spent cards leaving. Refill waits so the two beats read separately.
	if not _needs_refill(level, have):
		_refresh_draw_dock()
		return
	await _pause_before_refill()
	var drawn: Array[CardInstance] = []
	for inst: CardInstance in level.hand + level.salvage:
		if not have.has(inst.uid):
			drawn.append(inst)
	if not drawn.is_empty():
		var views := _board.add_cards(drawn)
		for i in drawn.size():
			if drawn[i].salvage:
				views[i].modulate = DemoPalette.TEAL
				views[i].set_meta("salvage", true)
	_refresh_draw_dock()


func _needs_refill(level: LevelState, have: Dictionary) -> bool:
	for inst: CardInstance in level.hand + level.salvage:
		if not have.has(inst.uid):
			return true
	return false


func _pause_before_refill() -> void:
	if not Juice.on() or not is_inside_tree():
		return
	await get_tree().create_timer(REFILL_BEAT).timeout


func _wire_databases() -> void:
	_db_views.wire(_database_nodes(), sample["level"], _select_target)
	_refresh_target_ring()


func _refresh_databases(discovered_uids: Array = []) -> void:
	_db_views.refresh(_database_nodes(), sample["level"], discovered_uids, _revealed_ice)
	_refresh_target_ring()


func _ensure_live_target() -> void:
	var level: LevelState = sample["level"]
	if level.target(level.selected_target) != null:
		_refresh_target_ring()
		return
	if _live.job.phase != JobState.Phase.LEVEL:
		return
	_live.apply(Commands.select_target(TargetNode.MAIN_ID))
	_refresh_target_ring()


func _bind_hardware(job: JobState) -> void:
	_hardware_dock.visible = job.rig
	$HUD/HardwareTitle.visible = job.rig
	for i in 2:
		var id := StringName(job.hardware[i]) if i < job.hardware.size() else &""
		SystemDock.bind_slot(_hardware_dock.get_child(i) as Control, id, true)


func _refresh_chrome(reset_score := true) -> void:
	var job: JobState = sample["job"]
	var level: LevelState = sample["level"]
	var rule := "none" if level.rule == &"" else String(level.rule)
	if job.protocols:
		var ink: Color = DemoPalette.GOLD if DiscoveryRules.active(job) else ProtocolFace.corp_ink(level.index)
		var role := _main_hud.get_node("Main/Role") as Label
		role.text = Protocols.corp_name(job, level.index).to_upper()
		role.add_theme_color_override("font_color", ink)
		_main_hud.get_node("Main/EmblemMark").add_theme_color_override("font_color", ink)
		_main_hud.get_node("TargetBar").color = ink
		_main_hud.set_corporation(1 if DiscoveryRules.active(job) else level.index, ink)
		for view in _board.cards():
			var inst := level.find_play_card(_board.uid_of(view))
			if inst != null:
				view.show_protocol(inst)
	_bind_hardware(job)
	_system.bind_programs(job.daemons, job.ram)
	for node in _database_nodes():
		var db := level.target(node.target_uid)
		if node.visible and db != null and not db.is_main:
			node.pilot_label = ""
			node.pilot_hint = ""
			if job.pilot:
				node.pilot_label = db.node_name.to_upper()
				match db.kind:
					PilotRules.COMPILER:
						node.pilot_hint = "Rewrite a suit or copy another ordinary chip for this Job."
					PilotRules.SWITCH:
						node.pilot_hint = "Breach before Run 3 to prevent Security and +3 Trace."
					PilotRules.RELAY:
						node.pilot_label = "RELAY + SYNC" if db.sync_ready else "RELAY"
						node.pilot_hint = "Cool 8 Trace after surviving Run costs."
						if db.sync_ready:
							node.pilot_hint += " Optional first attempt: press Run on gold for the strongest hit."
					_:
						node.pilot_hint = "Choose a special chip." if db.category == TargetNode.VISIBLE else "Recover Trace or collect Creds."
			node.live_defense = ScrapeRules.defense_of(job, db)
			var costs: Array[int] = []
			for ice in db.ice:
				costs.append(ScrapeRules.ice_cost(job, ice))
			node.scrape_costs = costs
	if reset_score:
		_main_hud.bind_level(level)
	else:
		_main_hud.refresh_presence(level)
		_main_hud.set_score(level.score, level.target_score)
	_main_hud.set_run_info(job.seed_value, rule, job.creds, level.level_name)
	_refresh_draw_dock()
	_refresh_pad(_board.selected_cards().size())
	_refresh_main_links()


func _command_rejected(events: Array) -> bool:
	if not GameEvents.is_rejected(events):
		return false
	_terminal.set_feedback(GameEvents.rejection_reason(events).to_upper())
	return true


## Target impact point for played cards and power popups.
func _target_anchor(uid: int) -> Vector2:
	for node in _database_nodes():
		if node.visible and node.target_uid == uid and uid != TargetNode.MAIN_ID:
			var rect := node.get_global_rect()
			return Vector2(rect.get_center().x, rect.position.y + 40.0)
	if _field.visible:
		return _field.global_position + NetworkField.CORE
	return _main_hud.score_anchor()


func _database_view(uid: int) -> DatabaseNode:
	for node in _database_nodes():
		if node.visible and node.target_uid == uid:
			return node
	return null




func _break_mirror() -> void:
	_playing_score = true
	var elapsed := 0.0
	while elapsed < 0.75 and not _fast_forward and Juice.on():
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		_field.break_mirror(elapsed / 0.75)
	_field.break_mirror(1.0)
	_playing_score = false


func _transfer_damage(script_name: String, previous_score: int) -> void:
	var job := _live.job
	var trace_before := _shell.trace
	_playing_score = true
	if job.level.score > previous_score and not _fast_forward:
		_brief.text = ""
		_shell.begin_transfer(job, script_name, previous_score)
		_shell.trace = trace_before
		var gain := job.level.score - previous_score
		var remaining := maxi(1, job.level.target_score - previous_score)
		var intensity := ScorePlayback.hit_intensity(gain, remaining)
		await _sequence.during(RunnerTerminal.TRANSFER_TICKS / ScorePlayback.transfer_speed(intensity),
			func(amount: float) -> void: _shell.advance(lerpf(RunnerTerminal.POWER_TICK, RunnerTerminal.END, amount)))
		if gain >= remaining:
			await _sequence.burst(intensity >= 1.5)
		elif intensity >= 0.6 and not _fast_forward:
			Juice.shake(self, _home, 2.0 + intensity * 3.0, 0.16 + intensity * 0.08)
	_shell.sync(job, "")
	# Trace comes last, so the tension returns after the hit.
	if job.rig and job.trace != trace_before and not _fast_forward:
		AudioManager.sfx(&"probe_reveal")
		await _sequence.during(ScorePlayback.TRACE, func(amount: float) -> void:
			_shell.trace = roundi(lerpf(trace_before, job.trace, amount))
			_shell.queue_redraw())
	_shell.trace = job.trace
	_sequence.finish()
	_playing_score = false


func remaining_before_hit(node: TargetNode, previous_score: int) -> int:
	if node != null and not node.is_main:
		return maxi(1, ScrapeRules.defense_of(_live.job, node))
	return maxi(1, _live.job.level.target_score - previous_score)


func _acknowledge_security(data: Dictionary) -> void:
	var shade := ColorRect.new()
	shade.color = DemoPalette.ICE_SHADE
	shade.size = Vector2(1280, 720)
	$OverlayLayer.add_child(shade)
	var ack := Button.new()
	ack.name = "AcknowledgeSecurity"
	ack.position = Vector2(300, 30)
	ack.size = Vector2(680, 208)
	ack.add_theme_font_override("font", DatabaseNode.PIXEL)
	ack.add_theme_font_size_override("font_size", 32)
	for state in ["normal", "hover", "pressed", "focus"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = DemoPalette.ICE_BLOCKED
		panel.set_border_width_all(3)
		panel.border_color = DemoPalette.ICE_GOLD if state == "normal" else DemoPalette.ICE_MINT
		ack.add_theme_stylebox_override(state, panel)
	for ink in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		ack.add_theme_color_override(ink, DemoPalette.ICE_GOLD)
	ack.text = "SECURITY  /  RUN 3\n%s   ·   +3 Trace\nBreach the Switch before Run 3 to prevent this.\n\n[ ACKNOWLEDGE ]" % str(data.report).trim_prefix("Security / ")
	shade.add_child(ack)
	ack.focus_next = NodePath(".")
	ack.focus_previous = NodePath(".")
	for side in 4:
		ack.set_focus_neighbor(side, NodePath("."))
	ack.grab_focus()
	await ack.pressed
	shade.hide()
	shade.queue_free()


func _play_script(events: Array, remaining_before: int, target_at: Vector2) -> void:
	if _live.job.pilot:
		for event in events:
			if event.type == &"SecurityPulse":
				await _acknowledge_security(event.data)
	_playing_score = true
	_brief.hide()
	_protocol_line.text = ""
	_board.show_boosts([])
	_security.resolve(events.filter(func(e): return e.type != &"SecurityPulse") if _live.job.pilot else events)
	_sequence.start()
	_sequence.dim([_pad, _guide, _inspect, history_button, deck_button] + _sort_buttons)
	_pacing_remaining = maxi(1, remaining_before)
	_shell.need = remaining_before if _live.job.level.selected_target == TargetNode.MAIN_ID else 0
	await _sequence.commit(_board.selected_cards())
	var cards := {}
	for view in _board.selected_cards():
		cards[_board.uid_of(view)] = view
	var cut := GameEvents.has(events, &"RunCancelled")
	var ice_tax := false
	var scored: Dictionary = {}
	for ev in events:
		match ev.type:
			&"SubroutineFired":
				if not bool(ev.data.get("broken", false)):
					ice_tax = true
				_ice_decoded[_live.job.level.selected_target] = true
				if not _fast_forward and ev.data.broken:
					AudioManager.sfx(&"probe_reveal")
			&"SecurityPulse":
				ice_tax = true
				_terminal.push_log(str(ev.data.report), TerminalTarget.Voice.CORP)
				if not _fast_forward:
					AudioManager.sfx(&"breach_hit")
					_field.show_security_loss(int(ev.data.get("loss", 0)))
					await _sequence.during(0.38)
					_field.show_security_loss(0)
			&"CachePaid":
				_terminal.push_log("CACHE // +%d %s" % [ev.data.amount, "Cred" if ev.data.amount == 1 else "Creds"], TerminalTarget.Voice.RUNNER)
			&"HandScored":
				scored = ev.data
	if not scored.is_empty():
		var power := int(scored.hand_score)
		var tier := ScorePlayback.slam_tier(power)
		var intensity := ScorePlayback.hit_intensity(power, _pacing_remaining)
		var ordinary := ScorePlayback.is_ordinary(scored.steps, ice_tax, power, _pacing_remaining, cut)
		var beats := ScorePlayback.cascade_beats(scored.steps)
		await _sequence.charge(beats, ScorePlayback.beat_plan(beats, tier, ordinary), _beat_origin.bind(cards))
		if not cut:
			var stamp := "NEW BEST HAND" if ScorePlayback.is_new_best(power, _best_hand) else ""
			await _sequence.crash(power, tier, ScorePlayback.slam_seconds(ordinary, intensity, tier), stamp,
				ScorePlayback.power_note(scored))
			await _sequence.fire(target_at, tier)
			_best_hand = maxi(_best_hand, power)
	_cascade.hide_cascade()
	if cut and not _fast_forward:
		_brief.text = "CUT"
		_brief.show()
		await _sequence.during(0.20)
	_brief.hide()


## Where a beat comes from: a card, a protocol's cards, a Daemon, or nothing for the Script and ICE.
func _beat_origin(beat: Dictionary, cards: Dictionary) -> Control:
	if cards.has(beat.card_uid):
		return cards[beat.card_uid]
	if str(beat.source) in TimingRules.NAMES.values():
		return _marker
	if beat.protocol >= 0:
		# Every card that counted lights up, and the number leaves from the last one. Kickers stay dark.
		var last: CardView = null
		for uid: int in cards:
			if beat.lit.has(uid):
				Juice.flash(cards[uid], Juice.bright())
				last = cards[uid]
		return last
	var slot := _live.job.daemons.find(beat.daemon)
	return _system.get_node_or_null("DaemonSlot%d/Mark" % (slot + 1)) if slot >= 0 else null


func _offer_breakdown() -> void:
	if _breakdown_offered or history_button.disabled:
		return
	_breakdown_offered = true
	_hint.text = "Run History holds the scoring and Trace breakdown."
	_hint.visible = true


func _beat(message: String, ink: Color, duration: float) -> void:
	_brief.show()
	_brief.text = message + "\n\nSpace   /   Skip"
	_brief.add_theme_color_override("default_color", ink)
	await get_tree().create_timer(duration).timeout


func _sort_hand(by_protocol: bool) -> void:
	if _busy or _pay_scrape_open or _window.is_open() or _board.interaction_locked:
		return
	_board.sort_hand(by_protocol)
	_next_sort_by_protocol = not by_protocol
	_link_focus()

func preview_id() -> int:
	return _preview.combo_id if _preview != null else -1


func commit_after_warning(discard: bool) -> void:
	if discard:
		_resolve_live_discard(true)
	else:
		_resolve_live_run(true)


func _show_forecast(level: LevelState, node: TargetNode, comp: RunComputation) -> void:
	var job := _live.job
	var known := _known_computation()
	var trace_parts: Array[Dictionary] = []
	if known != null:
		trace_parts = RigRules.trace_parts(job, level, known)
	var trace_note := ScorePlayback.trace_note(trace_parts, known != null and _ice_unread(node))
	_shell.trace_hint = ""
	if job.rig:
		var gain := known.trace_gain if known != null else 0
		_shell.trace_forecast = mini(job.trace + gain, RigRules.LIMIT)
		_shell.trace_hint = "Trace rises on runs. A full bar ends the job."
		if level.discards_left > 0 and (comp == null or not comp.cards.any(func(c: CardInstance) -> bool: return c.salvage)):
			_shell.trace_hint += " Discarding also raises Trace."
		if known != null:
			_shell.trace_hint += "\nThis Run: " + trace_note
		if job.trace + gain >= RigRules.LIMIT:
			_shell.trace_hint = "JOB LOST without Scrape." if trace_depends_on_ice() else "JOB LOST if this run executes."
		elif known != null and _unread_ice_could_trace(known):
			_shell.trace_hint = "Unread ICE could push Trace to the limit."
	_field.sync(job, _database_nodes(), comp.cards.size() if comp != null else 0,
		job.rig and _shell.trace_forecast >= 75, job.trace if job.rig else 0,
		comp.combo if comp != null else -1)
	var ice_decoded := node != null and _ice_decoded.has(node.uid)
	# The Trace breakdown already names every read ICE.
	var listed := null if ice_decoded and not trace_parts.is_empty() else node
	var threats := ScorePlayback.known_threats(listed, ice_decoded, Protocols.forecast(level))
	var signal_comp := comp
	if signal_comp != null and node != null and not node.ice.is_empty() and not ice_decoded:
		signal_comp = ScrapeRules.budget(job, node, signal_comp.cards)
	var preview_comp := _preview.computation if _preview != null else comp
	var uncertain := ScorePlayback.read_uncertain(node, ice_decoded, preview_comp)
	var script_name := _preview.title if _preview != null else ""
	var trace_cost := known.trace_gain if known != null else 0
	var lines := ScorePlayback.precommit_lines(script_name, threats, trace_cost, uncertain, trace_note)
	var boosts: Array[Dictionary] = []
	if comp != null and ProtocolPower.active(job):
		var rest: Array = (level.hand + level.salvage).filter(func(c: CardInstance) -> bool: return not comp.cards.has(c))
		boosts = ProtocolPower.boosts(job, comp.cards, rest)
		var line := ScorePlayback.protocol_line(ProtocolPower.outlook(job, comp.cards, rest))
		if job.pilot:
			var suits := PackedStringArray()
			var counts := ProtocolPower.counts(job, comp.cards, comp.scoring)
			for suit in 4:
				if counts[suit] > 0:
					suits.append("%s · %s" % [Protocols.NAMES[suit], ["Points", "Cover", "Mult", "Wallet"][suit]])
			line = "     ".join(suits)
		var idle := ProtocolPower.idle(job, comp.cards)
		if line.is_empty() and idle >= 0:
			line = ScorePlayback.idle_line(idle)
		_protocol_line.text = "" if line.is_empty() else "[center]%s[/center]" % line
	else:
		_protocol_line.text = ""
	_board.show_boosts(boosts)
	if lines.is_empty():
		lines.append(Protocols.forecast(level))
	_hint_key = profile.hint_key(job, node, signal_comp if signal_comp != null else preview_comp)
	_hint.text = DiscoveryProfile.TIPS.get(_hint_key, "")
	if job.pilot and _hint_key == "counter":
		_hint.text = "Breach the Switch before Run 3 to prevent Security and +3 Trace."
	_hint.visible = not _busy and not _pay_scrape_open
	if signal_comp != null:
		profile.recognized[signal_comp.combo] = true
		var effects := PackedStringArray()
		if signal_comp.ghost_interrupt:
			effects.append("Ghost Interrupt")
		if signal_comp.full_set_interrupt:
			effects.append("Full set Interrupt")
		if signal_comp.breaks_available > 0:
			effects.append("1 Interrupt ready" if signal_comp.breaks_available == 1 else "%d Interrupts ready" % signal_comp.breaks_available)
		if not effects.is_empty():
			lines.append("  ·  ".join(effects))
	_brief.text = "\n".join(lines)
	_brief.add_theme_font_size_override("normal_font_size", 13 if lines.size() >= 5 or _brief.get_parsed_text().length() > 120 else 15)
	_brief.add_theme_color_override("default_color", DemoPalette.PINK if Protocols.pulse(level) else ProtocolFace.corp_ink(level.index))

	_security.forecast(level)
	_update_details()


func _update_details() -> void:
	if _playing_score:
		return
	var selected := _board.selected_cards().size() > 0
	_brief.visible = _live != null and _live.job.protocols and not _busy and (
		selected
		or _pad.run_button.is_hovered() or _pad.run_button.has_focus()
		or (_inspect.visible and (_inspect.is_hovered() or _inspect.has_focus())))


func _retire_hint() -> void:
	if _hint_key.is_empty():
		return
	profile.remember("tips", _hint_key)
	if _hint_key == "first_job":
		profile.remember("tips", "runs")
		profile.remember("tips", "trace_intro")


func restore_board_focus() -> void:
	if not _board.focus_chain().is_empty():
		_board.focus_chain()[0].grab_focus()
