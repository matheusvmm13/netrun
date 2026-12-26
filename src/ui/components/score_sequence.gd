class_name ScoreSequence
extends Control
## Plays one committed hand: the terminal charges up, the numbers crash into Power, and the Power fires at the target.
## Presentation only. The job is settled before this starts, so any step can be cut short.

const RunnerTerminal = preload("res://src/ui/components/runner_terminal.gd")
const PIXEL := preload("res://assets/fonts/m5x7.ttf")
const TAP_SPEED := 3.0
const CARD_JUMP := 18.0
const DIMMED := 0.35

var shell: RunnerTerminal
var cascade: ScoreCascade
## Moves the whole screen, for shakes.
var screen: Control
var home := Vector2.ZERO
## 1 is normal. A first tap plays the rest faster and a second one finishes it.
var speed := 1.0
var skipped := false

## Time a step ran over by, so the length does not depend on the frame rate.
var _over := 0.0
var _chip := ""
var _chip_at := Vector2.ZERO
var _chip_ink := DemoPalette.CREAM
var _shot := -1.0
var _shot_from := Vector2.ZERO
var _shot_to := Vector2.ZERO
var _shot_size := 4.0
var _burst := -1.0
var _burst_at := Vector2.ZERO
var _burst_count := 0
var _dimmed: Array[Control] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST


func start() -> void:
	speed = 1.0
	_over = 0.0
	skipped = not Juice.on()


func hurry() -> void:
	if speed > 1.0:
		skipped = true
	speed = TAP_SPEED


## Runs step(0..1) over some seconds. Always ends on step(1.0), also when the player skips.
func during(seconds: float, step := Callable()) -> void:
	var elapsed := _over
	while elapsed < seconds and not skipped:
		if step.is_valid():
			step.call(clampf(elapsed / seconds, 0.0, 1.0))
		await get_tree().process_frame
		elapsed += get_process_delta_time() * speed
	_over = clampf(elapsed - seconds, 0.0, 0.05)
	if step.is_valid():
		step.call(1.0)


func dim(controls: Array) -> void:
	_dimmed.assign(controls)
	_fade_controls(DIMMED)


func undim() -> void:
	_fade_controls(1.0)
	_dimmed.clear()


func _fade_controls(alpha: float) -> void:
	for control in _dimmed:
		control.modulate.a = alpha


## "No turning back": the cards slam into their slots and the Points and Mult boxes flash.
func commit(cards: Array) -> void:
	for card: Control in cards:
		Juice.pulse(card, 1.14, 0.18)
	AudioManager.duck(-9.0)
	await during(ScorePlayback.COMMIT, shell.commit)


## origin_of(beat) is the node a beat comes from, or null for the Script itself.
func charge(beats: Array, plan: Array[float], origin_of: Callable) -> void:
	for i in beats.size():
		if skipped:
			break
		var beat: Dictionary = beats[i]
		if beat.hush:
			await _hush()
			if skipped:
				break
		await _beat(beat, plan[i], i + 1, origin_of.call(beat))
	if not beats.is_empty():
		shell.charge(beats.back().points, beats.back().mult)
		shell.settle(0.0)
	_chip = ""
	queue_redraw()
	AudioManager.duck(-9.0)


## The short silence where the player leans in.
func _hush() -> void:
	cascade.hide_cascade()
	AudioManager.duck(-40.0, 0.04)
	await during(ScorePlayback.HUSH)


func _beat(beat: Dictionary, seconds: float, step: int, origin: Control) -> void:
	cascade.show_beat(beat)
	var ice: bool = beat.kind == &"ice"
	var loud: bool = beat.loud
	if ice:
		AudioManager.sfx(&"ice_fire")
	var rest := origin.position if origin != null else Vector2.ZERO
	var from := origin.get_global_rect().get_center() if origin != null else Vector2.ZERO
	var to := shell.global_position + (RunnerTerminal.MULT_AT if beat.kind in [&"add_mult", &"multiply", &"ice"] else RunnerTerminal.POINTS_AT)
	var card := origin is CardView
	if origin != null:
		_chip = str(beat.operator).get_slice(" ", 0)
		_chip_ink = _ink_of(beat.kind)
		if origin is TimingMarker:
			_chip = "%s %s" % [str(beat.source).get_slice(" ", 0).to_upper(), _chip]
			_chip_ink = DemoPalette.TERMINAL_GOLD if origin.result == TimingRules.GOLD else DemoPalette.TERMINAL_GREEN
		if card:
			Juice.flash(origin, Juice.bright())
		else:
			Juice.pulse(origin, 1.6 if loud else 1.3)
	# The number flies over first, so the total changes when it lands.
	await during(seconds * 0.5, func(amount: float) -> void:
		if card:
			origin.position.y = rest.y - sin(amount * PI) * CARD_JUMP
		_chip_at = from.lerp(to, amount * amount)
		queue_redraw())
	if card:
		origin.position = rest
	_chip = ""
	queue_redraw()
	shell.charge(beat.points, beat.mult, ice)
	if not ice:
		AudioManager.note(step + (2 if loud else 0))
	if loud:
		AudioManager.sfx(&"breach_hit")
		Juice.shake(screen, home, 4.0 if beat.hush else 2.0, 0.16)
	await during(seconds * 0.5, func(amount: float) -> void: shell.settle(1.0 - amount))


func _ink_of(kind: StringName) -> Color:
	match kind:
		&"ice":
			return DemoPalette.TERMINAL_ALERT
		&"add_mult", &"multiply":
			return DemoPalette.SERVER_LED_PINK
	return DemoPalette.RIG_SIGNAL


## Points and Mult crash together. From tier 1 the Power counts up before it lands.
## A stamp marks a special hit. Otherwise a note says why the Power is not simply Points times Mult.
func crash(power: int, tier: int, seconds: float, stamp: String, note := {}) -> void:
	cascade.hide_cascade()
	await during(ScorePlayback.CRASH, shell.crash)
	var count := ScorePlayback.count_seconds(tier)
	if count > 0.0 and not skipped:
		await during(count, func(amount: float) -> void: shell.show_power(roundi(power * (1.0 - pow(1.0 - amount, 2.0)))))
	shell.show_power(power)
	if skipped:
		return
	AudioManager.sfx(&"score_pop")
	if tier >= 1:
		AudioManager.sfx(&"breach_hit")
	if tier >= 3:
		AudioManager.sfx(&"access_granted")
	if tier >= 2:
		Juice.shake(screen, home, 2.0 * tier, 0.12 * tier)
	if not stamp.is_empty():
		cascade.show_stamp(stamp, tier)
	elif not note.is_empty():
		cascade.show_beat(note)
	await during(maxf(0.0, seconds - count), func(amount: float) -> void: shell.show_power(power, maxf(0.0, 1.0 - amount * 3.0)))


## The Power leaves the terminal and hits the target.
func fire(target_at: Vector2, tier: int) -> void:
	_shot_from = shell.global_position + Vector2(248, 268)
	_shot_to = target_at
	_shot_size = 4.0 + 2.0 * tier
	if not skipped:
		AudioManager.sfx(&"run")
	await during(ScorePlayback.SHOT, func(amount: float) -> void:
		_shot = amount
		queue_redraw())
	_shot = -1.0
	queue_redraw()


## The bar breaks open. An overload bursts far past the end.
func burst(overload: bool) -> void:
	if skipped:
		return
	_burst_at = shell.global_position + Vector2(RunnerTerminal.BAR.end.x, RunnerTerminal.BAR.get_center().y)
	_burst_count = 36 if overload else 14
	AudioManager.sfx(&"breach_hit")
	cascade.show_stamp("OVERLOAD" if overload else "SERVER BREACHED", 3 if overload else 1)
	if overload:
		Juice.shake(screen, home, 6.0, 0.24)
	await during(0.32 if overload else 0.2, func(amount: float) -> void:
		_burst = amount
		queue_redraw())
	_burst = -1.0
	queue_redraw()


func finish() -> void:
	_chip = ""
	_shot = -1.0
	_burst = -1.0
	cascade.hide_cascade()
	undim()
	AudioManager.duck(0.0, 0.3)
	queue_redraw()


func _draw() -> void:
	var here := global_position
	if not _chip.is_empty():
		var at := (_chip_at - here).round()
		var wide := PIXEL.get_string_size(_chip, 0, -1, 48).x
		for offset: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3), Vector2(3, 3), Vector2.ZERO]:
			draw_string(PIXEL, at + Vector2(-wide / 2.0, 12) + offset, _chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 48,
				DemoPalette.TERMINAL_INK if offset != Vector2.ZERO else _chip_ink)
	if _shot >= 0.0:
		for i in 10:
			var amount := _shot - i * 0.05
			if amount < 0.0:
				break
			var px := maxf(2.0, _shot_size * (1.0 - i * 0.08))
			var spot := (_shot_from.lerp(_shot_to, amount) - here).round()
			draw_rect(Rect2(spot - Vector2.ONE * px, Vector2.ONE * px * 2.0),
				DemoPalette.CREAM if i == 0 else DemoPalette.TERMINAL_GOLD.darkened(i * 0.07))
	if _burst >= 0.0:
		var reach := 180.0 if _burst_count > 20 else 70.0
		for i in _burst_count:
			var angle := (float(i * 157 % 101) / 101.0 - 0.5) * 1.8
			var far := reach * (0.3 + 0.7 * float(i * 61 % 97) / 97.0) * _burst
			var px := roundf(6.0 * (1.0 - _burst)) + 2.0
			draw_rect(Rect2((_burst_at - here + Vector2.from_angle(angle) * far).round(), Vector2.ONE * px),
				DemoPalette.CREAM if i % 3 == 0 else DemoPalette.TERMINAL_GOLD)
