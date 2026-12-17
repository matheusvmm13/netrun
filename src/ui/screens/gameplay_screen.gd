@tool
class_name GameplayScreen
extends Control
## Combat HUD wireframe (Phase 2): Environment / HUD / OverlayLayer nesting around the Japan Ramen layout.
## EncounterBar, TerminalWindow stack, targets, Daemon slots, ExecutionBuffer + hand, compact Run/Discard,
## and InteractionWindow for Pay Scrape. Preview uses the engine; banking fills the bar.

## Indices of the hand cards that start in the selected row.
@export var initial_selection: Array[int] = [1, 2, 4, 5, 6]
## The NightMarket sample. The slice sets this false and calls bind_live with a JobEngine.
@export var use_sample := true

var _live: JobEngine
## Name of the Database the last live run breached (for the data reward title).
var last_breach_name := ""

@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

signal data_offered
signal job_ended(summary: Dictionary)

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
@onready var _target_ring: Control = %NodeZone.get_node("TargetRing")
@onready var _window: InteractionWindow = %InteractionWindow
@onready var _pay_prompt: PayScrapePrompt = %PayScrapePrompt
@onready var _overlay: Control = $OverlayLayer

const POPUP_SCENE := preload("res://src/ui/components/score_popup.tscn")
## Pause after a breach so the hit reads before the reward opens; skipped with reduced motion.
const BREACH_BEAT := 0.32
## Very low screen shake when ICE fires.
const ICE_SHAKE_PX := 3.0

var sample: Dictionary
var _chain: Array[Control] = []
var _pay_scrape_open := false
var _busy := false
## Frozen at selection / Pay Scrape commit so the prompt cannot settle a different hand.
var _preview: HandPreview
## Cards committed when Pay Scrape opened (spent on confirm even if the board later changes).
var _committed: Array[CardView] = []
var _home := Vector2.ZERO
func _ready() -> void:
	if Engine.is_editor_hint():
		_board.set_selection(initial_selection)
		return
	_main_hud.main_selected.connect(_select_target.bind(TargetNode.MAIN_ID))
	_home = position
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
	_system.set_ram(2, 3)
	_seed_piles_from_board()
	_refresh_draw_dock()
	for pair in [[_archive, sample["archive"]], [_vault, sample["vault"]], [_cache, sample["cache"]]]:
		var node: DatabaseNode = pair[0]
		var target: TargetNode = pair[1]
		node.node_name = target.node_name
		node.tier = target.tier
		node.target = level.target_score
		node.target_uid = target.uid
		node.set_guards(target.ice)
		node.selected.connect(_select_target.bind(target.uid))
	_board.set_selection(initial_selection)
	_refresh_target_ring()
	_refresh_main_links()
	_log_jack_in()


## Binds the Open Board to a live job (Level 1 from JobEngine.start). Commands replace the sample's local score edits.
func bind_live(engine: JobEngine) -> void:
	_live = engine
	var job := engine.job
	var level := job.level
	sample = {"job": job, "level": level}
	last_breach_name = ""
	_log_jack_in()
	_board.clear_cards()
	_board.add_cards(level.hand)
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


## After a data pick, the hand is unchanged; piles, Creds and the target ring may have moved.
func resume_after_data() -> void:
	_busy = false
	_ensure_live_target()
	_refresh_databases()
	_refresh_chrome()
	_rebuild_preview()
	preview_scrape()
	_link_focus()


## Mid-run mock piles: the staged hand becomes level.hand; draw starts at 27 and discard at 5.
func _seed_piles_from_board() -> void:
	var level: LevelState = sample["level"]
	var job: JobState = sample["job"]
	level.hand_size = LevelTable.HAND_SIZE
	level.hand.clear()
	level.draw_pile.clear()
	level.discard_pile.clear()
	var used: Dictionary = {}
	var next_uid := 1
	for card in _board.cards():
		var uid := _board.uid_of(card)
		next_uid = maxi(next_uid, uid + 1)
		var inst: CardInstance = card.to_instance(uid)
		level.hand.append(inst)
		used[inst.entry_id] = true
	for spec in ["2S", "3H", "4D", "5C", "6S"]:
		var discarded := CardInstance.parse(spec, next_uid)
		next_uid += 1
		level.discard_pile.append(discarded)
		used[discarded.entry_id] = true
	for id in CardCatalogue.regular_ids():
		if used.has(id):
			continue
		level.draw_pile.append(CardCatalogue.make_card(id, next_uid))
		next_uid += 1
		if level.draw_pile.size() >= 27:
			break
	var pile: Array = []
	for c in level.draw_pile:
		pile.append(c)
	job.rng.shuffle(&"shuffle", pile)
	level.draw_pile.clear()
	for c in pile:
		level.draw_pile.append(c)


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
	var drawn: Array[CardInstance] = CardPiles.draw(job, level, n)
	if not drawn.is_empty():
		_board.add_cards(drawn)
	_refresh_draw_dock()


func _input(event: InputEvent) -> void:
	if _pay_scrape_open or _window.is_open():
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
	_preview = HandPreview.new(sample["job"], node, cards)


func _on_selection_changed(uids: Array[int]) -> void:
	if not _pay_scrape_open:
		_rebuild_preview()
		preview_scrape()
	_refresh_pad(uids.size())
	_link_focus()


func _refresh_pad(selected_count: int) -> void:
	var level: LevelState = sample["level"]
	_pad.set_state(
		selected_count,
		level.runs_left,
		level.discards_left,
		_pay_scrape_open or _busy,
		level.runs_total,
		level.discards_total
	)


func preview_scrape(paid_rows: Array[int] = []) -> Settlement:
	var level: LevelState = sample["level"]
	if _preview == null:
		_rebuild_preview()
	var outcome := _preview.settlement(paid_rows)
	var gain := outcome.main_gain if outcome != null else 0
	var breach := outcome != null and outcome.breach
	var combo := _preview.combo if _preview != null else ""
	var selected_n := _board.selected_cards().size()
	var has_hand := selected_n > 0 and not combo.is_empty() and combo != "No hand"
	var remaining := level.target_score - level.score
	_hand_name.show_preview(combo, gain, remaining)
	_terminal.set_hand_status(combo, selected_n, gain, remaining)
	_terminal.set_hand_eval(_preview.points, _preview.mult, _preview.hand_score, has_hand)
	_terminal.set_breach_forecast(gain, breach)
	var t := target()
	if t != null and not t.is_main:
		var costs: Array[int] = []
		for ice: IceInstance in t.ice:
			costs.append(ice.scrape_cost)
		_terminal.set_scrape_costs(costs)
	else:
		_terminal.set_scrape_costs([])
	return outcome


func _select_target(uid: int) -> void:
	if _pay_scrape_open:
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
		_target_ring.position = db.position - Vector2(4, 4)
		_target_ring.size = db.size + Vector2(8, 8)
		_target_ring.queue_redraw()
	var t := target()
	if t != null:
		if t.is_main:
			_terminal.set_target(t.node_name, -1, true)
		else:
			var defense := ScrapeRules.defense_of(sample["job"], t)
			_terminal.set_target(t.node_name, defense, false)
	_refresh_main_links()


func _refresh_main_links() -> void:
	var points: Array[Vector2] = []
	for node in _database_nodes():
		if node.visible and not node.is_offline():
			var rect := node.get_global_rect()
			# Top-centre, above the icon — connectors must never cross DB art or labels.
			points.append(Vector2(rect.get_center().x, rect.position.y - 8.0))
	_main_hud.set_database_anchors(points)


func _database_nodes() -> Array[DatabaseNode]:
	return [_archive, _vault, _cache]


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
		_popup(level.selected_target, "+%d" % outcome.main_gain, DemoPalette.GREEN)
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
	if not _pay_scrape_open:
		return
	_pay_prompt.show_option(preview_scrape(_pay_prompt.paid_rows()))


func _on_pay_confirmed(rows: Array[int] = []) -> void:
	if not _pay_scrape_open:
		return
	# Hide the modal immediately; resolve_run awaits refill before end_pay_scrape clears state.
	if _window.is_open():
		_window.dismiss()
	resolve_run(rows)


## Tab order: hand, selected row, Run, Discard, Main, Databases, Daemons, Menu.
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
		if _board.is_ancestor_of(tip):
			continue
		if _live != null:
			var host := tip.get_parent() as CanvasItem
			if host != null and not host.is_visible_in_tree():
				continue
		chain.append(tip)
	var menu := _main_hud.get_node("Menu") as Control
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


func _resolve_live_run() -> void:
	var level: LevelState = sample["level"]
	if _busy or _live.job.phase != JobState.Phase.LEVEL or level.runs_left == 0:
		return
	var uids := _selected_uids()
	if uids.is_empty():
		return
	_busy = true
	_refresh_pad(uids.size())
	var target_uid := level.selected_target
	var events := _live.apply(Commands.run(target_uid, uids))
	if _command_rejected(events):
		_busy = false
		_refresh_pad(_board.selected_cards().size())
		return
	# Live Pay Scrape InteractionWindow is deferred: auto-pay nothing (same as main).
	# Art-preview / begin_pay_scrape still exercises the modal for layout shots.
	if _has_event(events, &"PaymentOffered"):
		var paid := _live.apply(Commands.pay_scrape([]))
		if _command_rejected(paid):
			_busy = false
			_refresh_pad(_board.selected_cards().size())
			return
		events.append_array(paid)
	_main_hud.count_to(level.score)
	_log_run(events)
	AudioManager.sfx(&"run")
	AudioManager.sfx(&"card_play")
	var breached := _play_run_feedback(events, target_uid)
	await _sync_hand_views(HandBoard.Exit.PLAY, _target_anchor(target_uid))
	if breached and Juice.on() and is_inside_tree():
		await get_tree().create_timer(BREACH_BEAT).timeout
	var discovered_uids: Array = []
	for event in events:
		var ev := event as GameEvent
		if ev.type == &"DatabaseDiscovered":
			discovered_uids.append(int(ev.data.get("target", 0)))
	_refresh_databases(discovered_uids)
	_ensure_live_target()
	_busy = false
	_refresh_chrome(false)
	_rebuild_preview()
	preview_scrape()
	_link_focus()
	if _has_event(events, &"DataOffered"):
		data_offered.emit()
		return
	if _has_event(events, &"LevelCleared") or _has_event(events, &"JobLost"):
		job_ended.emit(_job_summary(events))


func _resolve_live_discard() -> void:
	var level: LevelState = sample["level"]
	if _busy or _live.job.phase != JobState.Phase.LEVEL or level.discards_left == 0:
		return
	var uids := _selected_uids()
	if uids.is_empty():
		return
	_busy = true
	_refresh_pad(uids.size())
	var events := _live.apply(Commands.discard(uids))
	if _command_rejected(events):
		_busy = false
		_refresh_pad(_board.selected_cards().size())
		return
	AudioManager.sfx(&"discard")
	await _sync_hand_views(HandBoard.Exit.DISCARD)
	_busy = false
	_refresh_chrome(false)
	_rebuild_preview()
	preview_scrape()
	_link_focus()


func _log_jack_in() -> void:
	_terminal.clear_log()
	_terminal.push_log(copy.runner_says(copy.log_jack_in), TerminalTarget.Voice.RUNNER)
	_terminal.push_log(FictionCopy.corp_says(copy.log_session), TerminalTarget.Voice.CORP)


## One net log line per beat the player should notice: ICE firing (Corp), breach / hold, Main gain, Probe (Runner).
func _log_run(events: Array) -> void:
	var level: LevelState = sample["level"]
	for event in events:
		var ev := event as GameEvent
		match ev.type:
			&"SubroutineFired":
				if bool(ev.data.get("broken", false)):
					continue
				var ice_name := String(IceCatalogue.def(ev.data["ice_id"])["name"])
				_terminal.push_log(FictionCopy.ice_says(copy.log_ice_fired % [ice_name, String(ev.data["sub"])]), TerminalTarget.Voice.CORP)
			&"RunCancelled":
				_terminal.push_log(FictionCopy.ice_says(copy.log_run_cut), TerminalTarget.Voice.CORP)
			&"DatabaseBreached":
				last_breach_name = _target_name(level, int(ev.data["target"]))
				_terminal.push_log(copy.runner_says(copy.log_breach % last_breach_name), TerminalTarget.Voice.RUNNER)
			&"BreachFailed":
				_terminal.push_log(FictionCopy.corp_says(copy.log_breach_held % _target_name(level, int(ev.data["target"]))), TerminalTarget.Voice.CORP)
			&"ScoreApplied":
				var gain := int(ev.data.get("main_gain", 0))
				if gain > 0 and int(ev.data.get("target", -1)) == TargetNode.MAIN_ID:
					_terminal.push_log(copy.runner_says(copy.log_main_gain % gain), TerminalTarget.Voice.RUNNER)
			&"DatabaseDiscovered":
				_terminal.push_log(FictionCopy.probe_says(copy.log_probe % String(ev.data["name"])), TerminalTarget.Voice.RUNNER)


func _target_name(level: LevelState, uid: int) -> String:
	for d in level.databases:
		if d.uid == uid:
			return d.node_name
	return "Database"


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
	for inst in level.hand:
		keep[inst.uid] = inst
	var remove: Array[CardView] = []
	for uid in have:
		if not keep.has(uid):
			remove.append(have[uid])
	if not remove.is_empty():
		await _board.remove_cards(remove, exit, toward)
	var drawn: Array[CardInstance] = []
	for inst in level.hand:
		if not have.has(inst.uid):
			drawn.append(inst)
	if not drawn.is_empty():
		_board.add_cards(drawn)


func _wire_databases() -> void:
	var level: LevelState = sample["level"]
	var nodes := _database_nodes()
	for node in nodes:
		for conn in node.selected.get_connections():
			node.selected.disconnect(conn["callable"])
		node.visible = false
		node.target_uid = 0
		node.set_probe_state(DatabaseNode.ProbeState.ONLINE)
	for i in mini(level.databases.size(), nodes.size()):
		var node := nodes[i]
		var target: TargetNode = level.databases[i]
		node.target_uid = target.uid
		node.selected.connect(_select_target.bind(target.uid))
		_apply_database_view(node, target)
	_refresh_target_ring()


func _refresh_databases(discovered_uids: Array = []) -> void:
	var level: LevelState = sample["level"]
	for node in _database_nodes():
		if node.target_uid == 0:
			node.visible = false
			continue
		var target: TargetNode = null
		for d in level.databases:
			if d.uid == node.target_uid:
				target = d
				break
		if target == null or target.consumed:
			node.visible = false
			continue
		var was_offline := node.is_offline()
		_apply_database_view(node, target)
		if was_offline and target.discovered and discovered_uids.has(target.uid):
			node.play_discovered()
	_refresh_target_ring()


func _apply_database_view(node: DatabaseNode, target: TargetNode) -> void:
	node.visible = true
	node.node_name = target.node_name
	node.tier = target.tier
	node.target = sample["level"].target_score
	if not target.discovered:
		node.set_guards([])
		node.set_probe_state(DatabaseNode.ProbeState.OFFLINE)
		return
	node.set_probe_state(DatabaseNode.ProbeState.ONLINE)
	node.set_guards(target.ice)


func _ensure_live_target() -> void:
	var level: LevelState = sample["level"]
	if level.target(level.selected_target) != null:
		_refresh_target_ring()
		return
	if _live.job.phase != JobState.Phase.LEVEL:
		return
	_live.apply(Commands.select_target(TargetNode.MAIN_ID))
	_refresh_target_ring()


func _refresh_chrome(reset_score := true) -> void:
	var job: JobState = sample["job"]
	var level: LevelState = sample["level"]
	var rule := "none" if level.rule == &"" else String(level.rule)
	_system.set_ram(job.daemons.size(), job.ram)
	if reset_score:
		_main_hud.bind_level(level)
	else:
		_main_hud.refresh_presence(level)
		_main_hud.set_score(level.score, level.target_score)
	_main_hud.set_run_info(job.seed_value, rule, job.creds, level.level_name)
	_refresh_draw_dock()
	_refresh_pad(_board.selected_cards().size())
	_refresh_main_links()


func _job_summary(events: Array) -> Dictionary:
	var level: LevelState = sample["level"]
	var cleared := false
	var reward := 0
	for event in events:
		var ev := event as GameEvent
		if ev.type == &"LevelCleared":
			cleared = true
			reward = int(ev.data.get("reward", 0))
	return {
		"cleared": cleared,
		"reward": reward,
		"score": level.score,
		"target": level.target_score,
		"name": level.level_name,
	}


func _command_rejected(events: Array) -> bool:
	if events.is_empty() or (events[0] as GameEvent).type != &"CommandRejected":
		return false
	var reason := str((events[0] as GameEvent).data.get("reason", "REJECTED"))
	_terminal.set_feedback(reason.to_upper())
	return true


func _has_event(events: Array, kind: StringName) -> bool:
	for event in events:
		if (event as GameEvent).type == kind:
			return true
	return false


## Global point where a run on `uid` lands: the Database's icon, or under the Main Server score.
func _target_anchor(uid: int) -> Vector2:
	for node in _database_nodes():
		if node.visible and node.target_uid == uid and uid != TargetNode.MAIN_ID:
			var rect := node.get_global_rect()
			return Vector2(rect.get_center().x, rect.position.y + 40.0)
	return _main_hud.score_anchor()


func _database_view(uid: int) -> DatabaseNode:
	for node in _database_nodes():
		if node.visible and node.target_uid == uid:
			return node
	return null


func _popup(uid: int, message: String, ink: Color) -> void:
	if not Juice.on():
		return
	var popup := POPUP_SCENE.instantiate() as ScorePopup
	popup.process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay.add_child(popup)
	popup.pop(_target_anchor(uid) + Vector2(0.0, -24.0), message, ink)


## Presentation for one resolved run: score popup, hit on the target, ICE flashes. Returns true on a breach.
func _play_run_feedback(events: Array, target_uid: int) -> bool:
	var view := _database_view(target_uid)
	var breached := false
	var ice_fired := false
	var flicker := &"output"
	for event in events:
		var ev := event as GameEvent
		match ev.type:
			&"SubroutineFired":
				if not bool(ev.data.get("broken", false)):
					ice_fired = true
			&"PenaltiesApplied":
				if int(ev.data.get("draw_penalty", 0)) > 0:
					flicker = &"draw"
				if int(ev.data.get("discards_lost", 0)) > 0:
					Juice.flicker(_pad.discard_button)
			&"RunCancelled":
				flicker = &"output"
				_popup(target_uid, "CUT", DemoPalette.PINK)
			&"ScoreApplied":
				var gain := int(ev.data.get("main_gain", 0))
				if gain > 0:
					_popup(TargetNode.MAIN_ID, "+%d" % gain, DemoPalette.GREEN)
					AudioManager.sfx(&"score_pop")
			&"DatabaseBreached":
				breached = true
				_popup(target_uid, "BREACH", DemoPalette.GREEN)
				_terminal.tick_defense(0)
				if view != null:
					view.play_hit(true)
				AudioManager.sfx(&"breach_hit")
			&"BreachFailed":
				_popup(target_uid, "HELD", DemoPalette.AMBER)
				if view != null:
					view.play_hit(false)
				AudioManager.sfx(&"breach_hit", 0.1)
	if ice_fired:
		AudioManager.sfx(&"ice_fire")
		if view != null:
			view.play_ice()
		_terminal.flicker(flicker)
		Juice.shake(self, _home, ICE_SHAKE_PX, 0.2)
	return breached
