class_name TimingMarker
extends Control
## The moving marker on the selected target. Pressing Run stops it, and the zone it stands on is the timing of the Run.
## It sits on the target itself, so the node's own position is the middle of the drawing.

const PIXEL := preload("res://assets/fonts/m5x7.ttf")
## Everything is made of blocks on this grid.
const DOT := 4.0
const RING := 70.0
## Half the lane the packets cross, and how many pixels one pass is.
const LANE := 76.0
const STREAM := 330.0
## The closing diamond, half as tall as it is wide so it stays off the Defense line.
const PULSE_FAR := 84.0
const PULSE_NEAR := 12.0
const FADE_RADIUS := 58.0
## Seconds between two moments where the weak signal is bright.
const FADE_BEAT := 0.9
const WORDS := {TimingRules.GOLD: "GOLD", TimingRules.GREEN: "GREEN", TimingRules.RED: "RED", TimingRules.NONE: "NO BONUS"}

var board: TimingBoard
var pace := 1.0
## Logic is running in the selected cards.
var slow := false
## Ghost is running in the selected cards, so a red zone adds no Trace.
var safe := false
var coach := false
## Passes made so far.
var passes := 0.0
var locked := false
var result := TimingRules.NONE
var _key := 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	hide()


static func wanted(job: JobState) -> bool:
	return GameSettings.timing_games and Juice.on() and TimingRules.active(job) and job.phase == JobState.Phase.LEVEL


## Puts the marker on a target. The zones stay the same until a Run is spent, so changing targets does not reroll them.
func aim(job: JobState, target: TargetNode, at: Vector2) -> void:
	global_position = at.round()
	show()
	var key := hash([job.seed_value, job.level.index, target.uid, job.level.runs_left, target.ice.size()])
	if board != null and key == _key and not locked:
		return
	_key = key
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	board = TimingBoard.new(TimingRules.game_for(target), 0 if job.pilot else TimingRules.reds(target), rng)
	pace = TimingRules.pace(job.level, target)
	locked = false
	queue_redraw()


## Stops the marker and returns what it stands on.
func lock() -> StringName:
	locked = true
	result = board.press(passes)
	match result:
		TimingRules.GOLD:
			AudioManager.sfx(&"access_granted")
		TimingRules.GREEN:
			AudioManager.sfx(&"probe_reveal")
		TimingRules.RED:
			AudioManager.sfx(&"ice_fire")
	queue_redraw()
	return result


func _process(delta: float) -> void:
	if locked or board == null or not is_visible_in_tree():
		return
	passes = fmod(passes + delta * board.rate(pace, slow), 1000.0)
	queue_redraw()


static func _ink(kind: StringName) -> Color:
	match kind:
		TimingRules.GOLD:
			return DemoPalette.TERMINAL_GOLD
		TimingRules.GREEN:
			return DemoPalette.TERMINAL_GREEN
		TimingRules.RED:
			return DemoPalette.TERMINAL_ALERT
	return DemoPalette.CREAM


func _marker_ink() -> Color:
	return _ink(result) if locked else DemoPalette.CREAM


func _draw() -> void:
	if board == null:
		return
	var spot := board.position_at(passes)
	var top := -LANE
	match board.game:
		TimingRules.RING:
			top = -RING - 8.0
			_draw_arc(spot, -PI / 2.0, TAU, RING, 1.0)
		TimingRules.FADE:
			top = -FADE_RADIUS - 8.0
			_draw_arc(spot, -PI, PI, FADE_RADIUS, 1.0 if locked else _glow())
		TimingRules.PACKETS:
			top = -40.0
			_draw_packets(spot)
		TimingRules.PULSE:
			top = -PULSE_FAR / 2.0 - 8.0
			_draw_pulse(spot)
	if locked:
		var word: String = WORDS[result]
		if result == TimingRules.RED:
			word += "  SAFE" if safe else "  +%d TRACE" % TimingRules.RED_TRACE
		_word(word, minf(top, -64.0), _marker_ink())
	elif coach:
		# The Encrypted condition can hang above Main, so its cue stands beside the ring.
		if board.game == TimingRules.RING:
			_word("RUN ON", -4, DemoPalette.TERMINAL_GOLD, 128)
			_word("GOLD", 20, DemoPalette.TERMINAL_GOLD, 128)
		else:
			_word("RUN ON GOLD", minf(top, -64.0), DemoPalette.TERMINAL_GOLD)


## The weak signal is only bright for part of each beat.
func _glow() -> float:
	var beat := fmod(Time.get_ticks_msec() / 1000.0, FADE_BEAT) / FADE_BEAT
	return clampf(1.5 * cos(TAU * beat) + 0.45, 0.0, 1.0)


func _word(value: String, y: float, ink: Color, x := 0.0) -> void:
	for offset: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2(2, 2), Vector2.ZERO]:
		draw_string(PIXEL, Vector2(x - 120, y) + offset, value, HORIZONTAL_ALIGNMENT_CENTER, 240, 32,
			ink if offset == Vector2.ZERO else DemoPalette.TERMINAL_INK)


func _dot(at: Vector2, ink: Color, dots := 1.0) -> void:
	draw_rect(Rect2((at / DOT).round() * DOT - Vector2.ONE * DOT * dots / 2.0, Vector2.ONE * DOT * dots), ink)


## A lock ring, or half of one for the weak signal. The marker runs along it.
func _draw_arc(spot: float, from: float, sweep: float, radius: float, glow: float) -> void:
	var steps := int(absf(sweep) * radius / DOT)
	for i in steps + 1:
		_dot(Vector2.from_angle(from + sweep * i / steps) * radius, DemoPalette.TERMINAL_INK, 4.0)
	for i in steps * 2 + 1:
		var part := i / (steps * 2.0)
		var zone := _zone_at(part)
		_dot(Vector2.from_angle(from + sweep * part) * radius,
			DemoPalette.SOCKET_EDGE if zone.is_empty() else _ink(zone), 1.0 if zone.is_empty() else 3.0)
	var way := Vector2.from_angle(from + sweep * spot)
	for reach in range(-3, 4):
		_dot(way * (radius + reach * DOT), DemoPalette.with_alpha(DemoPalette.TERMINAL_INK, glow), 3.0)
	for reach in range(-3, 4):
		_dot(way * (radius + reach * DOT), DemoPalette.with_alpha(_marker_ink(), glow), 1.5)


## Packets cross the Database and are grabbed at the line in the middle.
func _draw_packets(spot: float) -> void:
	draw_rect(Rect2(-LANE - 4, -16, LANE * 2 + 8, 32), DemoPalette.SOCKET_EDGE)
	draw_rect(Rect2(-LANE, -12, LANE * 2, 24), DemoPalette.TERMINAL_INK)
	for x in range(int(-LANE) + 4, int(LANE) - 4, 12):
		draw_rect(Rect2(x, -2, 4, 4), DemoPalette.TERMINAL_TRACK)
	for zone in board.zones:
		for turn in [-1.0, 0.0, 1.0]:
			# Later zones come from the right.
			var left: float = (zone.from - spot + turn) * STREAM
			var shown := Rect2(left, -8, (zone.to - zone.from) * STREAM, 16).intersection(Rect2(-LANE, -12, LANE * 2, 24))
			if shown.has_area():
				draw_rect(shown, _ink(zone.kind))
	draw_rect(Rect2(-4, -26, 8, 52), DemoPalette.TERMINAL_INK)
	draw_rect(Rect2(-2, -24, 4, 48), _marker_ink())


## A diamond closes over bands.
func _draw_pulse(spot: float) -> void:
	var step := DOT
	while step <= PULSE_FAR:
		var zone := _zone_at(inverse_lerp(PULSE_FAR, PULSE_NEAR, step))
		_diamond(step, DemoPalette.TERMINAL_INK if zone.is_empty() else _ink(zone))
		step += DOT / 2.0
	var reach := lerpf(PULSE_FAR, PULSE_NEAR, spot)
	_diamond(reach, DemoPalette.TERMINAL_INK, 9.0)
	_diamond(reach, _marker_ink(), 4.0)
	for side in [-1.0, 1.0]:
		draw_rect(Rect2(side * reach - 5, -5, 10, 10), _marker_ink())


func _diamond(reach: float, ink: Color, width := 2.5) -> void:
	var points := PackedVector2Array([Vector2(reach, 0), Vector2(0, reach / 2.0), Vector2(-reach, 0), Vector2(0, -reach / 2.0), Vector2(reach, 0)])
	draw_polyline(points, ink, width)


func _zone_at(part: float) -> StringName:
	for zone in board.zones:
		if part >= zone.from and part <= zone.to:
			return zone.kind
	return &""
