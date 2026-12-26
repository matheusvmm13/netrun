extends Control
## Only committed events can reveal subroutines. Forecast accepts no hand or ICE data.

const PIXEL := preload("res://assets/fonts/m5x7.ttf")
const AMBER := DemoPalette.ICE_GOLD
const PINK := DemoPalette.ICE_PINK
const MINT := DemoPalette.ICE_MINT
const TEXT := DemoPalette.ICE_IVORY
const PAGE_SIZE := 4

var _timer := Timer.new()
var _last_preview := ""
var _strips: Array = []
var _queue: Array = []
var _resolving := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	size = Vector2(1280, 108)
	_timer.one_shot = true
	_timer.timeout.connect(_advance)
	add_child(_timer)
	hide()


func reset() -> void:
	_timer.stop()
	_last_preview = ""
	_strips.clear()
	_queue.clear()
	_resolving = false
	hide()


func forecast(level: LevelState) -> void:
	var spent := level.runs_total - level.runs_left
	var key := str([level.index, spent, level.security_cancelled, _locked(level) != null,
		level.next_undiscovered() != null])
	if key == _last_preview:
		return
	_last_preview = key
	var notice := []
	var counter := []
	if level.security_cancelled and spent <= 2:
		notice = ["SECURITY", "CANCELLED", "No penalty here", MINT]
	elif level.index > 1 and spent <= 2:
		var soon := Protocols.pulse(level)
		notice = ["SECURITY", "NEXT RUN" if soon else "RUN 3",
			Protocols.ALERTS[level.index - 1], PINK if soon else AMBER]
		if Protocols.security_node(level) != null:
			counter = ["COUNTER", "LAST RUN" if spent == 1 else "2 RUNS LEFT", "Breach Switch" if Protocols.security_node(level).kind == PilotRules.SWITCH else "Breach marked DB", MINT]
	elif level.index == 1 and _locked(level) != null:
		notice = ["ENCRYPTED", "LOCKED", "Key: " + DiscoveryRules.partial(_locked(level).discover_when), AMBER]
	elif level.index == 1 and level.next_undiscovered() != null:
		var hidden := level.next_undiscovered()
		# A Hidden Database stays concealed. Older Jobs keep their notices.
		if hidden.category == TargetNode.HIDDEN:
			pass
		elif hidden.discover_when != "":
			notice = ["HIDDEN", "DATABASE", DiscoveryRules.label(hidden.discover_when), AMBER]
		else:
			notice = ["PROBE", "MAIN", "Score to reveal a DB", AMBER]
	if _resolving:
		# Do not replace the reveal with the next turn's forecast during a fast refill.
		if not notice.is_empty():
			_queue.append([notice, counter].filter(func(strip: Array) -> bool: return not strip.is_empty()))
		return
	_show_page([notice, counter].filter(func(strip: Array) -> bool: return not strip.is_empty()))


static func _locked(level: LevelState) -> TargetNode:
	for db in level.databases:
		if db.locked and db.discovered and not db.consumed:
			return db
	return null


func resolve(events: Array) -> void:
	_queue.clear()
	var page := []
	for event in events:
		match event.type:
			&"SubroutineFired":
				var data: Dictionary = event.data
				var broken := bool(data.broken)
				var title := "ICE"
				var body := TooltipContent.routine(data.effect, data.target_score) if broken else ScorePlayback.routine_label(data)
				if data.effect.id == &"QUARANTINE":
					body = "Last scoring card out until next Server."
				page.append([title, "BLOCKED" if broken else "FIRED", body, MINT if broken else PINK])
			&"SecurityCancelled":
				page.append(["SECURITY", "CANCELLED", str(event.data.alert), MINT])
			&"SecurityPulse":
				page.append(["SECURITY", "TRIGGERED", str(event.data.report).trim_prefix("Security / "), PINK])
		if page.size() == PAGE_SIZE:
			_queue.append(page)
			page = []
	if not page.is_empty():
		_queue.append(page)
	_resolving = not _queue.is_empty()
	_advance()


func _advance() -> void:
	if _queue.is_empty():
		_resolving = false
		_show_page([])
	else:
		_show_page(_queue.pop_front())


func _show_page(rows: Array) -> void:
	_strips = rows
	_timer.stop()
	visible = not rows.is_empty()
	if visible:
		_timer.start(3.0 if rows.size() <= 2 else 4.5)
		queue_redraw()


func _draw() -> void:
	# Two columns fit above the highest targeting brackets without covering VIEW DECK or the menu.
	var cols := mini(2, _strips.size())
	var width := (370 if cols == 2 else 410) if _resolving else 268
	var start := 272 if cols == 2 else 640 - width / 2
	for i in _strips.size():
		var strip: Array = _strips[i]
		var x := start + (i % 2) * (width + 12)
		var y := (4 if _strips.size() > 2 else 42) + (i / 2) * 54
		var ink: Color = strip[3]
		var bg := DemoPalette.ICE_BLOCKED if ink == MINT else DemoPalette.ICE_FIRED
		draw_rect(Rect2(x + 6, y, width - 12, 50), bg)
		draw_rect(Rect2(x + 2, y + 2, width - 4, 46), bg)
		draw_rect(Rect2(x, y + 6, width, 38), bg)
		draw_rect(Rect2(x, y + 6, 4, 38), ink)
		draw_string(PIXEL, Vector2(x + 14, y + 18), strip[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
		draw_string(PIXEL, Vector2(x + 14, y + 18), strip[1], HORIZONTAL_ALIGNMENT_RIGHT, width - 28, 24, ink)
		var px := 32 if PIXEL.get_string_size(strip[2], 0, -1, 32).x <= width - 28 else 24
		draw_string(PIXEL, Vector2(x + 14, y + 40), strip[2], HORIZONTAL_ALIGNMENT_LEFT, -1, px, TEXT)
