extends Control
## Protocol HUD. Only settled Main damage feeds the bar. No writes to the job.

const FACE = CardView.FONT_RANK
const MONO = preload("res://assets/fonts/jetbrains_mono_bold.ttf")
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

@export var ivory := Color("f7f0dd")
@export var gold := Color("ffbc4c")
@export var cyan := Color("54efd7")
@export var grey := Color("a7a5bf")
@export var low := Color("393451")
@export var dark := Color("100e1e")
@export var red := Color("ff5f74")
@export var title_color := Color("282341")

var handle := ""
var combo := ""
var score := 0
var trace := 0
var trace_forecast := 0
var trace_hint := ""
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


func sync(job: JobState, script_name: String) -> void:
	_job = job
	score = job.level.score
	trace = job.trace
	_damage = 0
	_clock = 0
	if combo != script_name:
		combo = script_name
		_source = _dots(combo)
	queue_redraw()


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


func _text(x: int, y: int, value: String, px: int, color: Color, font: Font = FACE, align := 0, limit := 216) -> void:
	while px > 11 and font.get_string_size(value, 0, -1, px).x > limit:
		px -= 1
	var w := font.get_string_size(value, 0, -1, px).x
	draw_string(font, Vector2(x - roundi(w * align * .5), y), value, HORIZONTAL_ALIGNMENT_LEFT, limit, px, color)


func _box(x, y, w, h, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _meter(y: int, amount: int, total: int, color: Color) -> void:
	_box(22, y, 204, 8, low)
	_box(22, y, roundi(204. * clampi(amount, 0, total) / total), 8, color)
	for x in [16, 230]:
		_box(x, y - 2, 2, 12, grey)
		for dy in [-2, 8]:
			_box(x if x == 16 else x - 2, y + dy, 4, 2, grey)


func _draw() -> void:
	if not _job:
		return
	var level := _job.level
	var corp := clampi(level.index - 1, 0, Protocols.CORPS.size() - 1)
	var target := maxi(1, level.target_score)
	_box(0, 0, 248, 500, dark)
	draw_rect(Rect2(1, 1, 246, 498), low, false, 2)
	_box(1, 1, 246, 34, title_color)
	_text(14, 24, ">_ " + handle, 15, cyan, MONO)
	draw_texture_rect(MainServerHUD.EMBLEMS[corp], Rect2(13, 50, 48, 48), false)
	_text(70, 71, Protocols.CORPS[corp].to_upper(), 20, gold, FACE, 0, 165)
	_text(70, 92, level.level_name, 15, grey, FACE, 0, 165)
	if _focus:
		draw_rect(Rect2(7, 41, 234, 123), cyan, false, 2)
	_text(16, 129, "BREACH", 15, gold)
	_text(232, 130, "%d / %d" % [score, target], 20, gold if _clock >= 72 else ivory, FACE, 2, 145)
	_meter(144, score, target, gold)
	for y in [175, 359, 445]:
		_box(16, y, 216, 1, low)
	if _source.is_empty() or _clock >= END:
		_text(16, 202, "> ready", 15, grey, MONO)
		_box(16, 222, 10, 19, cyan)
	else:
		_draw_script(target)
	if _job.rig:
		_text(16, 391, "TRACE", 16, red)
		_meter(407, trace, RigRules.LIMIT, red)
	_text(16, 479, "DECK [%d]" % level.draw_pile.size(), 15, grey, MONO)
	_text(232, 479, "DISCARD [%d]" % level.discard_pile.size(), 15, grey, MONO, 2)


func _draw_script(target: int) -> void:
	var t := _clock
	if t < 54:
		_text(16, 202, "> script" if t < 29 else "> run", 15, grey, MONO)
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
			_box(12, 250 + 6 * j, 21 - j * 2, 3, cyan)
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
