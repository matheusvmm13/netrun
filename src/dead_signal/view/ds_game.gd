class_name DsGame
extends Control
## Dead Signal entry point: screens, input and animation. Rules live in DsRun; drawing never changes them.

const VIEW := Vector2(640, 360)
const SETTINGS := "user://dead_signal.cfg"
const STEP_TIME := 0.13
const SCORE_BEAT := 0.28

var ui := DsUi.new()
var run: DsRun
var screen := &"title" # title, net, breach, end
var overlay := &"" # help, deck, debug, pick_card, pick_suit, pick_slot
var seed_value := 1
var crt := true
var reduced_motion := false
var tips := true
var debug_daemon := 0
var time := 0.0

# Map interaction
var selected := -1
var mode := &"" # link_a, link_b, cut, backdoor
var link_from := -1
var queue: Array[int] = []
var step_clock := 0.0
var anim_points := PackedVector2Array()
var anim_t := 1.0
var hunter_points := PackedVector2Array()
var hunter_t := 1.0
var pan := Vector2.ZERO
var drag_from := Vector2.INF
var dragged := false
var toasts: Array = []
var effects: Array = []
var alert := 0.0
var banner := 0.0

# Offer panel
var pick_index := -1
var pick_card := -1
var focus_id := "" # keyboard and pad focus inside a panel
var focus_arg: Variant = null
var _window_was: Array = []

# Combat mode. Protocol Combat is the default; the poker prototype stays as the legacy mode.
var legacy := false
var preset: StringName = &"tactical"
var sync_variant: StringName = &"direct"
var taught := false
var keys_used := false
var tutorial_page := 0
var tutorial_off := {}
var lab := DsLab.new()

# Breach
var chosen: Array[int] = []
var cursor := 0
var sort_by_suit := false
var playback: Dictionary = {}
var fast := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_load_settings()
	var w := get_window()
	_window_was = [w.content_scale_mode, w.content_scale_aspect, w.content_scale_size, w.content_scale_stretch]
	_scale_window()
	get_window().size_changed.connect(_scale_window)
	seed_value = fresh_seed()
	if OS.has_feature("web"):
		# A link with ?seed=123 replays that network.
		var wanted := str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('seed') || ''", true))
		if wanted.is_valid_int() and wanted.to_int() > 0:
			seed_value = wanted.to_int()
		var mode_arg := str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('mode') || ''", true))
		legacy = legacy or mode_arg == "poker"
	legacy = legacy or "--legacy" in OS.get_cmdline_user_args()
	grab_focus()


func _scale_window() -> void:
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	w.content_scale_size = Vector2i(VIEW)
	# A phone has no room to spare: fill it, even at an uneven pixel scale.
	var handheld := OS.has_feature("web_ios") or OS.has_feature("web_android")
	var roomy := w.size.x >= 1280 and w.size.y >= 720 and not handheld
	w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if roomy else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	set_deferred("size", VIEW)


func _exit_tree() -> void:
	var w := get_window()
	if w.size_changed.is_connected(_scale_window):
		w.size_changed.disconnect(_scale_window)
	# Put the window back, so whatever runs next is not left at this canvas size.
	w.content_scale_mode = _window_was[0]
	w.content_scale_aspect = _window_was[1]
	w.content_scale_size = _window_was[2]
	w.content_scale_stretch = _window_was[3]


static func fresh_seed() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0) % 900000 + 100000


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		crt = cfg.get_value("view", "crt", true)
		reduced_motion = cfg.get_value("view", "reduced_motion", false)
		tips = cfg.get_value("view", "tips", true)
		taught = cfg.get_value("view", "taught", false)
		legacy = cfg.get_value("combat", "legacy", false)
		preset = StringName(cfg.get_value("combat", "preset", "tactical"))
		sync_variant = StringName(cfg.get_value("combat", "sync", "direct"))
	elif OS.has_feature("web"):
		reduced_motion = bool(JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches", true))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("view", "crt", crt)
	cfg.set_value("view", "reduced_motion", reduced_motion)
	cfg.set_value("view", "tips", tips)
	cfg.set_value("view", "taught", taught)
	cfg.set_value("combat", "legacy", legacy)
	cfg.set_value("combat", "preset", String(preset))
	cfg.set_value("combat", "sync", String(sync_variant))
	cfg.save(SETTINGS)


## True while the run fights with Protocol Combat.
func proto() -> bool:
	return run is DsProtocolRun


func start_run(p_seed: int) -> void:
	seed_value = p_seed
	lab.active = false
	run = DsRun.new(p_seed) if legacy else DsProtocolRun.new(p_seed, DsRules.preset(preset, sync_variant))
	reset_view()
	screen = &"net"
	_consume()
	AudioManager.sfx(&"access_granted")


func reset_view() -> void:
	overlay = &""
	selected = -1
	mode = &""
	queue.clear()
	toasts.clear()
	effects.clear()
	chosen.clear()
	playback = {}
	pan = Vector2.ZERO
	anim_t = 1.0
	hunter_t = 1.0
	banner = 0.0
	alert = 0.0
	keys_used = false


func animating() -> bool:
	return anim_t < 1.0 or hunter_t < 1.0 or banner > 0.0


func _process(delta: float) -> void:
	time += delta
	anim_t = minf(1.0, anim_t + delta / STEP_TIME)
	hunter_t = minf(1.0, hunter_t + delta / (STEP_TIME * 2.0))
	alert = maxf(0.0, alert - delta)
	banner = maxf(0.0, banner - delta)
	for t in toasts:
		t.left -= delta
	toasts = toasts.filter(func(t): return t.left > 0.0)
	for e in effects:
		e.t += delta
	effects = effects.filter(func(e): return e.t < 0.9)
	if not playback.is_empty():
		_advance_playback(delta)
	elif not queue.is_empty() and not animating():
		_walk_queue(delta)
	queue_redraw()


# ---------------------------------------------------------------- run plumbing

## Turn queued run events into toasts, effects and screen changes.
func _consume() -> void:
	for e in run.drain():
		toasts.append({"text": e.text, "tone": e.tone, "left": 4.5})
		var fx: StringName = e.get("fx", &"")
		match fx:
			&"link", &"cut", &"scan", &"win", &"jump":
				effects.append({"fx": fx, "t": 0.0, "a": e.get("a", e.get("node", -1)), "b": e.get("b", -1)})
				AudioManager.sfx(&"probe_reveal" if fx == &"scan" else &"card_play")
			&"alert":
				alert = 1.0
				queue.clear()
				AudioManager.sfx(&"ice_fire")
			&"hunter":
				alert = 1.5
				banner = 3.0
				queue.clear()
				AudioManager.sfx(&"connection_lost")
			&"install":
				AudioManager.sfx(&"access_granted")
			&"fail":
				AudioManager.sfx(&"connection_lost")
			&"breach":
				AudioManager.sfx(&"card_deal")
	while toasts.size() > 4:
		toasts.pop_front()
	_sync_screen()


func _sync_screen() -> void:
	if not playback.is_empty():
		return
	if lab.active and run.enc == null:
		lab.finish(self)
		return
	if run.over:
		screen = &"end"
		overlay = &""
	elif run.enc != null:
		if screen != &"breach":
			chosen.clear()
			cursor = 0
			overlay = &""
			mode = &""
			queue.clear()
			selected = -1
			# The first breach of all opens the tutorial once.
			if proto() and tips and not taught and not lab.active:
				overlay = &"tutorial"
				tutorial_page = 0
		screen = &"breach"
	else:
		screen = &"net"


## Run one run action, report a refusal, then animate what changed.
func act(action: Callable) -> bool:
	var was := run.player
	var hunter_was := run.hunter_at
	var why: Variant = action.call()
	if why is String and why != "":
		toast(why, &"warn")
		return false
	if run.player != was:
		anim_points = run.map.route_points(was, run.player) if run.map.edges.has(DsMap.key(was, run.player)) \
			else PackedVector2Array([Vector2(run.map.nodes[run.player].pos)])
		anim_t = 1.0 if reduced_motion or anim_points.size() < 2 else 0.0
		pan = Vector2.ZERO
	if hunter_was >= 0 and run.hunter_at != hunter_was:
		hunter_points = PackedVector2Array([Vector2(run.map.nodes[hunter_was].pos), Vector2(run.map.nodes[run.hunter_at].pos)])
		hunter_t = 1.0 if reduced_motion else 0.0
	_consume()
	return true


func toast(text: String, tone: StringName = &"info") -> void:
	toasts.append({"text": text, "tone": tone, "left": 3.0})


func travel(to: int) -> void:
	var route := run.route_to(to)
	if not route.ok:
		toast(route.reason, &"warn")
		return
	queue.assign(route.path)
	step_clock = STEP_TIME
	selected = -1


func _walk_queue(delta: float) -> void:
	step_clock += delta
	if step_clock < STEP_TIME:
		return
	step_clock = 0.0
	if run.busy():
		queue.clear()
		return
	var next: int = queue.pop_front()
	if run.map.blocks(next) or next == run.hunter_at:
		queue.clear()
		selected = next
		toast("Travel stopped before a breach.", &"warn")
		return
	var known := {}
	for i in run.map.nodes.size():
		if run.map.nodes[i].seen:
			known[i] = true
	var close := _hunter_close()
	if not act(func(): return run.step(next)):
		queue.clear()
		return
	# Stop when something worth a decision shows up.
	for i in run.map.nodes.size():
		var n: Dictionary = run.map.nodes[i]
		if n.seen and not known.has(i) and n.type != &"relay" and n.type != &"firewall" and not queue.is_empty():
			queue.clear()
			toast("Travel stopped: new signal found.")
	if _hunter_close() and not close:
		queue.clear()
		toast("Travel stopped: THE JUDGE is near.", &"warn")


func _hunter_close() -> bool:
	if not run.deployed():
		return false
	var d := run.map.distances(run.hunter_at)
	return d.get(run.player, 99) <= 2


# ---------------------------------------------------------------- breach

func hand_sorted() -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	if run.enc == null:
		return out
	out.assign(run.enc.hand)
	var by_value := proto() and not sort_by_suit
	out.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
		if sort_by_suit and not by_value and a.suit != b.suit:
			return a.suit < b.suit
		if a.rank != b.rank:
			return a.rank > b.rank
		return a.suit < b.suit)
	return out


func toggle_card(uid: int) -> void:
	if chosen.has(uid):
		chosen.erase(uid)
	elif chosen.size() < select_limit():
		chosen.append(uid)
	else:
		toast("At most %d cards." % select_limit(), &"warn")
		return
	AudioManager.sfx(&"card_select", 0.05)


func select_limit() -> int:
	return run.enc.registers if proto() and run.enc != null else DsBalance.MAX_SELECT


## The hand card under the pointer, or -1.
func hovered_card() -> int:
	if ui.mouse.x < 0:
		return -1
	var hit := ui.hit_at(ui.mouse)
	return hit.arg if hit.get("id", "") == "card" else -1


func execute() -> void:
	if not playback.is_empty():
		return
	var why := run.play_block(chosen)
	if why != "":
		toast(why, &"warn")
		return
	var enc := run.enc
	var snapshot: Dictionary = DsTerminal.snapshot(enc) if proto() else {
		"label": enc.label, "target": enc.target, "before": enc.score, "vuln": enc.vuln,
		"hands": enc.hands - 1, "discards": enc.discards,
	}
	if proto():
		snapshot.bandwidth -= chosen.size()
	var result := run.play(chosen)
	chosen.clear()
	playback = {"result": result, "snap": snapshot, "beat": 0, "clock": 0.0, "hold": 0.0}
	if reduced_motion:
		playback.beat = result.steps.size()
	AudioManager.sfx(&"card_play")


func _advance_playback(delta: float) -> void:
	var steps: Array = playback.result.steps
	var speed := 4.0 if fast else 1.0
	# A Protocol execution calls out each activation in turn; poker hands keep their own count.
	var beat_time := SCORE_BEAT
	if proto():
		beat_time = 0.12 if playback.beat < 1 else DsTerminal.step_time(steps[playback.beat - 1])
	if playback.beat < steps.size():
		playback.clock += delta * speed
		if playback.clock >= beat_time:
			playback.clock = 0.0
			playback.beat += 1
			# Multipliers and Daemons get a heavier sound than a card.
			var big: bool = proto() and playback.beat <= steps.size() and steps[playback.beat - 1].kind in [&"power", &"rep", &"sync"]
			AudioManager.sfx(&"score_pop" if big else &"score_tick", 0.02)
	else:
		if playback.hold == 0.0:
			AudioManager.sfx(&"breach_hit" if playback.result.outcome == &"win" else &"score_pop")
		playback.hold += delta * speed
		if playback.hold >= (1.2 if proto() else 1.1):
			finish_playback()


func finish_playback() -> void:
	if playback.is_empty():
		return
	playback = {}
	_consume()


func close_tutorial() -> void:
	overlay = &""
	if not taught:
		taught = true
		save_settings()


func discard() -> void:
	if not playback.is_empty():
		return
	var picked := chosen.duplicate()
	if act(func(): return run.discard(picked)):
		chosen.clear()
		AudioManager.sfx(&"discard")


# ---------------------------------------------------------------- panel focus

const PANEL_HITS: Array[String] = ["choose", "leave", "pick_card", "pick_suit", "pick_slot", "close",
	"pick_hw", "tut", "tut_card", "lab", "lab_card"]
const PANEL_OVERLAYS: Array[StringName] = [&"pick_card", &"pick_suit", &"pick_slot", &"pick_hw", &"tutorial", &"lab_hand"]


## A reward panel or one of its pickers is open and takes the arrows.
func in_panel() -> bool:
	if overlay in PANEL_OVERLAYS or (screen == &"lab" and overlay == &""):
		return true
	return screen == &"net" and overlay == &"" and not run.offer.is_empty()


## The focused target among those drawn last frame, or empty before the first arrow.
func focused() -> Dictionary:
	for h in ui.hits:
		if h.id == focus_id and h.arg == focus_arg:
			return h
	return {}


func move_focus(dir: Vector2) -> void:
	var from := focused()
	var best := {}
	var best_score := INF
	for h in ui.hits:
		if not PANEL_HITS.has(h.id):
			continue
		if from.is_empty():
			if best.is_empty() or best.id in ["leave", "close"]:
				best = h
			continue
		var d: Vector2 = (h.rect as Rect2).get_center() - (from.rect as Rect2).get_center()
		var along := d.dot(dir)
		if along < 1.0:
			continue
		var score := along + absf(d.dot(dir.orthogonal())) * 3.0
		if score < best_score:
			best = h
			best_score = score
	if not best.is_empty():
		focus_id = best.id
		focus_arg = best.arg


func press_focus() -> void:
	var h := focused()
	if h.is_empty():
		move_focus(Vector2.RIGHT)
	else:
		_press(h)


# ---------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		ui.mouse = event.position
		var hit := ui.hit_at(event.position)
		ui.hover_id = hit.get("id", "")
		if drag_from != Vector2.INF and (dragged or event.position.distance_to(drag_from) > 4.0):
			dragged = true
			pan -= event.relative
	elif event is InputEventMouseButton:
		keys_used = false
		ui.mouse = event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				grab_focus()
				dragged = false
				var h := ui.hit_at(event.position)
				if screen == &"net" and overlay == &"" and (h.is_empty() or h.id == "node"):
					drag_from = event.position
				else:
					_press(h)
			else:
				if drag_from != Vector2.INF and not dragged:
					_press(ui.hit_at(event.position))
				drag_from = Vector2.INF
				# A finger leaves nothing hovering. Taps on info-only spots keep their tip open.
				if event.device == InputEvent.DEVICE_ID_EMULATION and ui.hit_at(event.position).get("id", "") != "none":
					ui.mouse = Vector2(-1, -1)
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
		elif event.pressed and screen == &"net" and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			pan.y -= 24
		elif event.pressed and screen == &"net" and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			pan.y += 24


func _press(hit: Dictionary) -> void:
	if banner > 0.0:
		banner = 0.0
		return
	if not playback.is_empty():
		if hit.get("id", "") == "fast":
			fast = not fast
		else:
			finish_playback()
		return
	if hit.is_empty():
		if not queue.is_empty():
			queue.clear()
		return
	if hit.why != "":
		toast(hit.why, &"warn")
		return
	DsActions.press(self, hit.id, hit.arg)


func cancel() -> void:
	if banner > 0.0:
		banner = 0.0
	elif not queue.is_empty():
		queue.clear()
		toast("Travel cancelled.")
	elif overlay != &"":
		if overlay == &"tutorial":
			close_tutorial()
		elif overlay == &"lab_hand":
			overlay = &""
		else:
			overlay = &""
	elif mode != &"":
		mode = &""
	elif screen == &"net" and run and not run.offer.is_empty():
		if run.offer.kind == &"spoils":
			toast("Pick a reward, or choose SKIP REWARD.", &"warn")
		else:
			act(func(): run.close_offer(); return "")
	elif screen == &"breach":
		chosen.clear()
	elif screen == &"lab":
		lab.leave(self)
	else:
		selected = -1


## Keys are read here so Tab and the arrows never turn into Control focus moves.
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			DsActions.key(self, event)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		DsActions.joy(self, event.button_index)
		accept_event()


# ---------------------------------------------------------------- draw

func _draw() -> void:
	ui.begin(self)
	ui.rect(Rect2(Vector2.ZERO, VIEW), DsPalette.BG)
	match screen:
		&"title":
			DsScreens.title(self)
		&"net":
			DsNetView.draw(self)
		&"breach":
			if proto():
				DsTerminal.draw(self)
			else:
				DsBreachView.draw(self)
		&"lab":
			lab.draw(self)
		&"end":
			DsScreens.ending(self)
	match overlay:
		&"help":
			if run != null and screen != &"title":
				if proto():
					DsProtocolScreens.help(self)
				else:
					DsScreens.help(self)
			elif legacy:
				DsScreens.help(self)
			else:
				DsProtocolScreens.help(self)
		&"deck":
			if proto():
				DsProtocolScreens.deck(self)
			else:
				DsScreens.deck(self)
		&"debug":
			DsScreens.debug(self)
		&"pick_card", &"pick_suit":
			DsScreens.picker(self)
		&"pick_slot":
			DsScreens.slot_picker(self)
		&"pick_hw":
			DsProtocolScreens.hardware_picker(self)
		&"tutorial":
			DsProtocolScreens.tutorial(self)
		&"lab_hand":
			lab.draw_hand(self)
	if banner > 0.0:
		DsScreens.hunter_banner(self)
	if in_panel():
		var h := focused()
		if not h.is_empty():
			ui.frame((h.rect as Rect2).grow(2), DsPalette.TEXT)
	ui.draw_tip(VIEW)
	if crt:
		for y in range(0, int(VIEW.y), 3):
			draw_rect(Rect2(0, y, VIEW.x, 1), DsPalette.alpha(DsPalette.BG, 0.10))
