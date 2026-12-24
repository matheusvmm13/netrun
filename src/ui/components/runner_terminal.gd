extends Control
## Protocol HUD. Only settled Main damage feeds the bar. No writes to the job.

const PIXEL = preload("res://assets/fonts/m5x7.ttf")
const TRACE_AREA := Rect2(16, 368, 216, 64)
const END := 103.0
const GLYPHS := {
	"A":"3e43637f436363", "B":"7e63637e63637e", "C":"3f60606060603f",
	"D":"7c66636363667c", "E":"7f60607e60607f", "F":"7f60607e606060",
	"G":"3f60606f63633e", "H":"6363637f636363", "I":"7f08080808087f",
	"K":"63666c786c6663", "L":"6060606060607f", "M":"63777f6b636363",
	"N":"6373736b676763", "O":"3e63636363633e", "P":"7e63637e606060",
	"R":"7e63637e6c6663", "S":"7f60607f03037e", "T":"7f080808080808",
	"U":"6363636363633e", "V":"63636363361c08", "W":"6363636b7f7763",
	"X":"63361c081c3663", "Y":"6363361c080808", " ":"00000000000000",
	"0":"3e63636363633e", "1":"0c1c3c0c0c0c3f", "2":"3e63030e38607f",
	"3":"7e03031e03633e", "4":"060e1e36667f06", "5":"7f60607e03633e",
	"6":"3e60607e63633e", "7":"7f03060c183030", "8":"3e63633e63633e",
	"9":"3e63633f03033e"
}

@export var ivory := DemoPalette.CREAM
@export var gold := DemoPalette.TERMINAL_GOLD
@export var cyan := DemoPalette.RIG_SIGNAL
@export var grey := DemoPalette.TERMINAL_MUTED
@export var low := DemoPalette.RIG_UNLIT
@export var dark := DemoPalette.TERMINAL_INK
@export var red := DemoPalette.TERMINAL_ALERT
@export var title_color := DemoPalette.SOCKET_BG

var handle := ""
var combo := ""
## "LV 2" for an upgraded Script, otherwise empty.
var level_tag := ""
var score := 0
var trace := 0
var trace_forecast := 0
var trace_hint := ""
## Signal meter: how the selected Script reads against its target, 0 (nothing selected) to 5. Never a number.
var signal_tier := 0
## The target has ICE the player has not read, so the meter leaves it out and says so.
var signal_unread := false
var _pop := 0.0
var _job: JobState
var _source: Array[Vector2] = []
var _digits: Array[Vector2] = []
var _damage := 0
var _start := 0
var _clock := 0.0
var _focus := false


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_PASS
	clip_contents = true


func _has_point(point: Vector2) -> bool:
	return TRACE_AREA.has_point(point)


func _get_tooltip(_point: Vector2) -> String:
	return trace_hint


func show_focus(on: bool) -> void:
	_focus = on
	queue_redraw()


## combo_id: the selected Script, so its upgrade level shows beside the name.
func sync(job: JobState, script_name: String, combo_id := -1) -> void:
	_job = job
	level_tag = "LV %d" % (ScriptUpgrades.upgrades(job, combo_id) + 1) if combo_id >= 0 and ScriptUpgrades.upgrades(job, combo_id) > 0 else ""
	score = job.level.score
	trace = job.trace
	_damage = 0
	_clock = 0
	if combo != script_name:
		combo = script_name
		_source = _dots(combo)
	queue_redraw()


func set_signal(tier: int, unread: bool) -> void:
	var rose := tier > signal_tier
	signal_tier = tier
	signal_unread = unread and tier > 0
	accessibility_description = "" if tier == 0 else "Signal: %s. %s%s" % [ScorePlayback.strength_word(tier),
		ScorePlayback.STRENGTH_NOTES[tier], " ICE unread." if signal_unread else ""]
	if rose:
		_pop = 1.0
		var tween := Juice.tween(self)
		if tween == null:
			_pop = 0.0
		else:
			tween.tween_method(_set_pop, 1.0, 0.0, 0.22)
	queue_redraw()


func _set_pop(value: float) -> void:
	_pop = value
	queue_redraw()


func signal_word() -> String:
	return "" if signal_tier == 0 else ScorePlayback.strength_word(signal_tier).to_upper()


func begin_transfer(job: JobState, script_name: String, previous: int) -> void:
	sync(job, script_name)
	_start = previous
	_damage = maxi(0, score - previous)
	_digits = _dots(str(_damage))
	advance(29.0)


func advance(t: float) -> void:
	_clock = t
	score = _start + roundi(_damage * smoothstep(72., 102., t))
	queue_redraw()


# Seven rows per character. Column order makes the left edge dissolve first.
func _dots(word: String) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var width := mini(6 if word.is_valid_int() else 4, 225 / maxi(1, word.length() * 8 + 3))
	var height := 9 if word.is_valid_int() else 6
	for i in word.length():
		var glyph: String = GLYPHS.get(word[i].to_upper(), GLYPHS[" "])
		for b in 7:
			for j in 7:
				if glyph.substr(j * 2, 2).hex_to_int() & (1 << (6 - b)):
					var x := (8 * i + b - 4 * word.length()) * width
					result.append(Vector2(124 + x + roundi((3 - j) * width * .5), 271 + (j - 3.5) * height))
	return result


func _text(x: int, y: int, value: String, color: Color, limit := 216, right := false) -> void:
	# Two screen pixels per font pixel. Fit longer server names horizontally.
	var width := PIXEL.get_string_size(value, 0, -1, 32).x
	var stretch := minf(1., limit / maxf(width, 1.))
	var left := x - roundi(width * stretch) if right else x
	draw_set_transform(Vector2(left, y), 0, Vector2(stretch, 1))
	draw_string(PIXEL, Vector2.ZERO, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, color)
	draw_set_transform(Vector2.ZERO)


func _box(x, y, w, h, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


# Three tiers of square corners, following the indexed card silhouette.
func _plate(bounds: Rect2, color: Color, step_px := 2) -> void:
	var cut := 3 * step_px
	draw_rect(bounds.grow_individual(-cut, 0, -cut, 0), color)
	draw_rect(bounds.grow(-step_px), color)
	draw_rect(bounds.grow_individual(0, -cut, 0, -cut), color)


func _frame() -> void:
	_plate(Rect2(0, 0, 248, 500), DemoPalette.INK, 4)
	_plate(Rect2(2, 2, 244, 496), DemoPalette.SOCKET_EDGE, 4)
	_plate(Rect2(6, 6, 236, 488), title_color)
	_plate(Rect2(6, 6, 236, 36), ivory)
	_box(10, 36, 228, 4, DemoPalette.CREAM_EDGE)
	_text(18, 30, ">_ " + handle, DemoPalette.INK, 182)
	for x in [206, 214, 222]:
		_box(x, 16, 4, 12, DemoPalette.INK)
	_plate(Rect2(10, 176, 228, 180), DemoPalette.SOCKET_EDGE)
	_plate(Rect2(12, 178, 224, 176), dark)
	for y in range(184, 352, 4):
		_box(16, y, 216, 2, DemoPalette.TERMINAL_TRACK)
	_plate(Rect2(10, 440, 228, 50), dark)
	_box(116, 452, 2, 26, low)


func _meter(y: int, amount: int, total: int, color: Color) -> void:
	_plate(Rect2(16, y - 10, 216, 28), dark)
	var fill := roundi(204. * clampi(amount, 0, total) / total)
	for offset in range(0, 204, 12):
		_box(22 + offset, y - 4, 10, 16, low)
		var lit := clampi(fill - offset, 0, 10)
		if lit > 0:
			_box(22 + offset, y - 4, lit, 16, color)
			_box(22 + offset, y - 4, lit, 2, color.lightened(.42))
			_box(22 + offset, y + 8, lit, 4, color.darkened(.24))


## What the selected Run would add, as a dim lower half after the current fill.
func _projected(y: int, from: int, to: int, total: int, color: Color) -> void:
	var start := roundi(204. * clampi(from, 0, total) / total)
	var stop := roundi(204. * clampi(to, 0, total) / total)
	for offset in range(0, 204, 12):
		var left := maxi(offset, start)
		var right := mini(offset + 10, stop)
		if right > left:
			_box(22 + left, y - 4, right - left, 16, color.darkened(.55))
			_box(22 + left, y + 4, right - left, 4, color.lightened(.2))


func _draw() -> void:
	if not _job:
		return
	var level := _job.level
	var corp := 0 if DiscoveryRules.active(_job) else clampi(level.index - 1, 0, Protocols.CORPS.size() - 1)
	var target := maxi(1, level.target_score)
	_frame()
	draw_texture_rect(MainServerHUD.EMBLEMS[corp], Rect2(14, 50, 48, 48), false)
	_text(68, 70, Protocols.corp_name(_job, level.index).to_upper(), gold, 164)
	if level.level_name.length() > 18 and level.level_name.contains(" "):
		var split := level.level_name.rfind(" ")
		_text(68, 88, level.level_name.left(split), grey, 164)
		_text(68, 106, level.level_name.substr(split + 1), grey, 164)
	else:
		_text(68, 94, level.level_name, grey, 164)
	if _focus:
		_box(8, 52, 4, 106, cyan)
	_text(20, 126, "BREACH", gold)
	_text(228, 126, "%d / %d" % [score, target], gold if _clock >= 72 else ivory, 134, true)
	_meter(144, score, target, gold)
	if _source.is_empty() or _clock >= END:
		_text(22, 208, "> ready", grey)
		_box(22, 222, 10, 18, cyan)
	else:
		_draw_script(target)
	if _job.rig:
		_text(20, 388, "TRACE", red)
		_meter(407, trace, RigRules.LIMIT, red)
		_projected(407, trace, trace_forecast, RigRules.LIMIT, red)
	_text(20, 474, "DECK [%d]" % level.draw_pile.size(), ivory, 90)
	_text(228, 474, "DISCARD [%d]" % level.discard_pile.size(), ivory, 104, true)


func _draw_signal() -> void:
	var ink: Color = [grey, grey, cyan, cyan, gold, red][signal_tier]
	_text(22, 317, "SIGNAL", grey)
	_text(226, 317, signal_word(), ink.lerp(ivory, _pop), 130, true)
	for i in 5:
		var on := i < signal_tier
		var lift := roundi(4 * _pop) if on and i == signal_tier - 1 else 0
		_box(22 + i * 42, 323 - lift, 36, 10 + lift, ink.lerp(ivory, _pop) if on else low)
		if on:
			_box(22 + i * 42, 331, 36, 2, ink.darkened(.3))
	if signal_unread:
		_text(22, 351, "+ ICE UNREAD", red)


func _draw_script(target: int) -> void:
	var t := _clock
	if t == 0 and signal_tier > 0:
		_draw_signal()
	if t < 54:
		_text(22, 208, "> script" if t < 29 else "> run", grey)
		if not level_tag.is_empty():
			_text(226, 208, level_tag, gold, 90, true)
	var morph := smoothstep(29., 41., t)
	var ink := cyan.lerp(gold, morph).lerp(ivory, .65 * maxf(0., 1. - absf(t - 41.) / 5.))
	var width := mini(4, 225 / (combo.length() * 8 + 3))
	var w := roundi(lerpf(width, mini(6, 225 / (str(_damage).length() * 8 + 3)), morph))
	var h := roundi(6 + 3 * morph)
	# Resample both masks to the same point count so short names can become long scores.
	var count := maxi(_source.size(), _digits.size() if t > 0 else 0)
	for layer in [1, 0]:
		for i in count:
			var a := _source[i * _source.size() / count]
			if t > 0:
				var j := i * _digits.size() / count
				var d := _digits[j]
				a = a.lerp(d, morph).round()
				var seed_value := float(j * 157 % 101) / 101.
				var u := clampf((d.x - 50.) / 155. * .74 + seed_value * .26, 0., 1.)
				var arrival := 72. + 30. * u
				var launch := arrival - 17. - 4. * seed_value
				if t >= launch:
					if layer == 0 and t < arrival and (i == 0 or (i - 1) * _digits.size() / count != j):
						_particles(a, j, launch, arrival, target)
					continue
			_box(a.x, a.y + layer * 4, w, h, ink.darkened(.65) if layer else ink)
	if t < 29 and combo.length() <= 6:
		for j in [1, 3, 5]:
			_box(16, 250 + 6 * j, 17 - j * 2, 3, cyan)
	if t >= 72:
		var edge := 22 + roundi(204. * mini(score, target) / target)
		_box(edge - 4, 144, 4, 8, ivory)
		for n in 6:
			var s := fmod(t + 3. * n, 8.) / 8.
			_box(edge - roundi(s * (6 + n * 2)), 153 + roundi(s * 10. * absf(sin(n * 5.))), 2, 2, gold.lerp(dark, s))


func _particles(a: Vector2, j: int, launch: float, arrival: float, target: int) -> void:
	# Aim at the fill edge at arrival, including overkill clamping.
	var amount := _start + _damage * smoothstep(72., 102., arrival)
	var b := Vector2(22 + 204. * minf(amount / target, 1.), 148)
	var sway := sin(j * 3.71) * 24.
	var c := a + Vector2(-39. + sway, -24. - (j * 157 % 101) * .37)
	var e := b + Vector2(22. + sway, 53. + cos(j * 7.) * 15.)
	for k in 3:
		var p := clampf((_clock - launch - k * .45) / (arrival - launch), 0., 1.)
		for z in [3, 2, 1, 0]:
			var q := maxf(0., p - z * .024)
			var pos := (a + Vector2(k * 2, k * 3)).bezier_interpolate(c, e, b, q)
			pos.x += sin(q * PI) * sin(j * 4. + k * 8. + q * 5.) * 9.
			var px := 1 if z else (3 if k == 0 else 2)
			var color := gold.lerp(ivory, .65 if k == 0 else .03)
			_box(roundi(pos.x), roundi(pos.y), px, px, color.lerp(dark, z * .23))
