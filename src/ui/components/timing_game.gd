class_name TimingGame
extends Control
## Draws one TimingBoard over the target and waits for a tap. Doing nothing lets the Run go on as it is.
## The four games share the clock and the zones, and only differ in how the marker looks.

signal finished(result: StringName)

const PIXEL := preload("res://assets/fonts/m5x7.ttf")
const BOX := Rect2(-150, -122, 300, 244)
## Everything is made of blocks on this grid.
const DOT := 4.0
const RADIUS := 76.0
## Pixels a packet travels in one pass, and where it is caught.
const LANE := 420.0
const CATCH_Y := -52.0
const READY := 0.35
const HOLD := 0.34
const TITLES := {TimingRules.SWEEP: "SWING", TimingRules.RING: "LOCK", TimingRules.PACKETS: "CATCH", TimingRules.PULSE: "TUNE"}

var board: TimingBoard
var center := Vector2.ZERO
var note := ""
var result := &""
var result_text := ""
## Seconds since the marker started. Negative while the player gets ready.
var clock := 0.0
var _after := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	set_process(false)
	hide()


static func wanted(job: JobState) -> bool:
	return GameSettings.timing_games and Juice.on() and TimingRules.active(job)


## Plays the game for a computed Run and returns TimingRules.NONE, GREEN, GOLD or MISS.
func play(job: JobState, comp: RunComputation, at: Vector2) -> StringName:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	center = at
	board = TimingBoard.new(TimingRules.game_for(comp.combo), comp.scoring.size(),
		TimingRules.running(job, comp, CardInstance.DIAMONDS), rng)
	note = _protocol_note(job, comp)
	result = &""
	result_text = ""
	clock = -READY
	_after = 0.0
	show()
	set_process(true)
	var hit: StringName = await finished
	hide()
	return hit


func waiting() -> bool:
	return visible and result.is_empty()


func tap(job: JobState, comp: RunComputation) -> void:
	if not waiting() or clock < 0.0:
		return
	_end(board.tap(clock))
	match result:
		TimingRules.MISS:
			result_text = "MISS" if TimingRules.running(job, comp, CardInstance.HEARTS) else "MISS  +%d TRACE" % TimingRules.MISS_TRACE
			AudioManager.sfx(&"ice_fire")
		_:
			result_text = "%s  +%d%%" % [str(TimingRules.NAMES[result]).to_upper(), TimingRules.bonus_pct(job, comp, result)]
			AudioManager.sfx(&"access_granted" if result == TimingRules.GOLD else &"probe_reveal")


func _end(value: StringName) -> void:
	result = value
	result_text = ""
	_after = 0.0 if value != TimingRules.NONE else HOLD
	queue_redraw()


func _process(delta: float) -> void:
	if result.is_empty():
		clock += delta
		if clock >= board.seconds():
			clock = board.seconds()
			_end(TimingRules.NONE)
	else:
		_after += delta
		if _after >= HOLD:
			set_process(false)
			finished.emit(result)
			return
	queue_redraw()


static func _protocol_note(job: JobState, comp: RunComputation) -> String:
	var notes := PackedStringArray()
	if TimingRules.running(job, comp, CardInstance.SPADES):
		notes.append("FORCE: GOLD +%d%%" % TimingRules.FORCE_GOLD_PCT)
	if TimingRules.running(job, comp, CardInstance.DIAMONDS):
		notes.append("LOGIC: SLOWER")
	if TimingRules.running(job, comp, CardInstance.CLUBS):
		notes.append("CACHE: GOLD +1 CRED")
	if TimingRules.running(job, comp, CardInstance.HEARTS):
		notes.append("GHOST: SAFE MISS")
	return "   ".join(notes)


func _ink(zone: Dictionary) -> Color:
	return DemoPalette.TERMINAL_GOLD if zone.gold else DemoPalette.TERMINAL_GREEN


func _marker_ink() -> Color:
	match result:
		TimingRules.GOLD:
			return DemoPalette.TERMINAL_GOLD
		TimingRules.GREEN:
			return DemoPalette.TERMINAL_GREEN
		TimingRules.MISS:
			return DemoPalette.TERMINAL_ALERT
	return DemoPalette.CREAM


func _draw() -> void:
	if board == null:
		return
	draw_set_transform((center - global_position).round())
	draw_rect(BOX.grow(DOT), DemoPalette.TERMINAL_CYAN if result.is_empty() else _marker_ink())
	draw_rect(BOX, DemoPalette.TERMINAL_INK)
	var spot := board.position_at(maxf(clock, 0.0))
	match board.game:
		TimingRules.RING:
			_draw_dial(spot, -PI / 2.0, TAU, Vector2(0, -4))
		TimingRules.SWEEP:
			_draw_dial(spot, -PI, PI, Vector2(0, 34))
		TimingRules.PACKETS:
			_draw_packets(spot)
		TimingRules.PULSE:
			_draw_pulse(spot)
	_text(TITLES[board.game], BOX.position.y + 22, DemoPalette.TERMINAL_CYAN)
	if not result_text.is_empty():
		_text(result_text, BOX.end.y - 10, _marker_ink())
	else:
		_text(note if not note.is_empty() else "TAP ON GREEN OR GOLD", BOX.end.y - 10, DemoPalette.TERMINAL_MUTED, 16 if note.length() > 24 else 32)


func _text(value: String, y: float, ink: Color, font_size := 32) -> void:
	draw_string(PIXEL, Vector2(BOX.position.x, y), value, HORIZONTAL_ALIGNMENT_CENTER, BOX.size.x, font_size, ink)


func _dot(at: Vector2, ink: Color, dots := 1.0) -> void:
	draw_rect(Rect2((at / DOT).round() * DOT, Vector2.ONE * DOT * dots), ink)


## Ring and pendulum: a needle passes over arcs.
func _draw_dial(spot: float, from: float, sweep: float, middle: Vector2) -> void:
	var steps := int(absf(sweep) * RADIUS / DOT) * 2
	for i in steps + 1:
		var part := float(i) / steps
		var way := Vector2.from_angle(from + sweep * part)
		var zone := _zone_at(part)
		if zone.is_empty():
			_dot(middle + way * RADIUS, DemoPalette.TERMINAL_TRACK.lightened(0.25))
		else:
			for ring in 4:
				_dot(middle + way * (RADIUS - DOT * 2.0 + ring * DOT), _ink(zone))
	var needle := Vector2.from_angle(from + sweep * spot)
	for i in range(4, int(RADIUS / DOT) + 4):
		_dot(middle + needle * i * DOT, _marker_ink(), 2.0 if i > int(RADIUS / DOT) - 3 else 1.0)


## Packets climb three lanes and are caught on the line.
func _draw_packets(spot: float) -> void:
	for lane in 3:
		draw_rect(Rect2(-74 + lane * 60, -76, 28, 156), DemoPalette.TERMINAL_TRACK)
	for i in board.zones.size():
		var zone := board.zones[i]
		var top: float = CATCH_Y + (zone.from - spot) * LANE
		var high: float = (zone.to - zone.from) * LANE
		var shown := Rect2(-74 + (i * 2 % 3) * 60, top, 28, high).intersection(Rect2(-150, -76, 300, 156))
		if shown.has_area():
			draw_rect(shown, _ink(zone))
	draw_rect(Rect2(-90, CATCH_Y - 2, 180, DOT), _marker_ink())
	for x: float in [-98.0, 90.0]:
		draw_rect(Rect2(x, CATCH_Y - 6, 8, 12), _marker_ink())


## A diamond closes in over bands.
func _draw_pulse(spot: float) -> void:
	for step in range(int(12 / DOT), int(92 / DOT)):
		var reach := step * DOT
		var zone := _zone_at(_pulse_part(reach))
		if not zone.is_empty():
			_diamond(reach, _ink(zone))
	_diamond(8.0, DemoPalette.TERMINAL_CYAN)
	_diamond(_pulse_reach(spot), _marker_ink(), 2.0)


static func _pulse_reach(part: float) -> float:
	return lerpf(92.0, 12.0, part)


static func _pulse_part(reach: float) -> float:
	return inverse_lerp(92.0, 12.0, reach)


func _diamond(reach: float, ink: Color, dots := 1.0) -> void:
	var steps := int(reach / DOT)
	for i in steps + 1:
		var x := i * DOT
		var y := reach - x
		for corner: Vector2 in [Vector2(x, y), Vector2(-x, y), Vector2(x, -y), Vector2(-x, -y)]:
			_dot(corner, ink, dots)


func _zone_at(part: float) -> Dictionary:
	for zone in board.zones:
		if part >= zone.from and part <= zone.to:
			return zone
	return {}
