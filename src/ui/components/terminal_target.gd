@tool
class_name TerminalTarget
extends Control
## Compact diegetic terminal: hand evaluation, target analysis, system status.
## Flat 1280×720 demo: Space Grotesk / JetBrains Mono type roles; values from HandPreview / LevelState.
## Combo stamp uses HandWeak/Solid/Strong/Critical tiers (Balatro-style strength) on navy without a plate.

@export var tiers: HandTiers = preload("res://src/ui/theme/hand_tiers.tres")
@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

enum Voice { RUNNER, CORP }

## Newest last. Each entry: [text, Voice].
var _log: Array = []

@onready var _title: Label = $Title
@onready var _status: Label = $Status
@onready var _combo: Label = $Combo
@onready var _base: Label = $BaseChip/BaseValue
@onready var _mult: Label = $MultChip/MultValue
@onready var _output: Label = $OutputValue
@onready var _target: Label = $Target
@onready var _defense: Label = $Defense
@onready var _defense_value: Label = $DefenseValue
@onready var _breach: Label = $Breach
@onready var _scrape: Label = $Scrape
@onready var _draw: Label = $Draw
@onready var _discard: Label = $Discard
@onready var _log_lines: Array[Label] = [$Log1, $Log2, $Log3]
@onready var _base_chip: Control = $BaseChip
@onready var _mult_chip: Control = $MultChip

var _log_x: Array[float] = []
var _output_value := 0


func _ready() -> void:
	_title.text = ">_ %s@netrun" % copy.runner_handle.to_lower()
	for label in _log_lines:
		_log_x.append(label.position.x)
	clear_hand()
	_render_log()


## Net log: Runner lines in teal, Corp / ICE lines in amber; older lines dim.
func push_log(line: String, voice: Voice) -> void:
	_log.append([line, voice])
	while _log.size() > _log_lines.size():
		_log.pop_front()
	if is_node_ready():
		_render_log()
		_slide_in(_log_lines[_log.size() - 1], _log.size() - 1)


func _slide_in(label: Label, row: int) -> void:
	var home := _log_x[row]
	label.position.x = home
	label.modulate.a = 1.0
	var t := Juice.tween(label)
	if t == null:
		return
	label.position.x = home - 14.0
	label.modulate.a = 0.0
	t.set_parallel(true)
	t.tween_property(label, "position:x", home, Juice.MID)
	t.tween_property(label, "modulate:a", 1.0, 0.14)


func clear_log() -> void:
	_log.clear()
	if is_node_ready():
		_render_log()


func log_text() -> PackedStringArray:
	var out: PackedStringArray = []
	for entry in _log:
		out.append(String(entry[0]))
	return out


func _render_log() -> void:
	for i in _log_lines.size():
		var label := _log_lines[i]
		if i >= _log.size():
			label.text = ""
			continue
		var entry: Array = _log[i]
		label.text = String(entry[0])
		var ink := DemoPalette.TEAL if entry[1] == Voice.RUNNER else DemoPalette.AMBER
		if i < _log.size() - 1:
			ink = ink.lerp(DemoPalette.TEXT_DIM, 0.6)
		label.add_theme_color_override(&"font_color", ink)


## Defense < 0 hides the defense row (Main Server has no defense).
func set_target(node_name: String, defense: int, is_main: bool) -> void:
	if is_main:
		_target.text = "MAIN SERVER" if node_name.is_empty() else node_name.to_upper()
		_defense.visible = false
		_defense_value.visible = false
	else:
		_target.text = node_name.to_upper() if not node_name.is_empty() else "DATABASE"
		_defense.visible = true
		_defense_value.visible = true
		_defense.text = "DEFENSE"
		_defense_value.text = str(defense)


## Applies Hand* theme_type_variation to the combo stamp. Strong/Critical use DemoPalette inks
## (theme HandStrong/Critical assume a light plate; terminal has none).
func set_hand_status(combo: String, selected_count: int, main_gain := 0, remaining := 0) -> void:
	if selected_count <= 0 or combo.is_empty() or combo == "No Script":
		_status.text = "NO SCRIPT"
		_combo.text = "—"
		_combo.theme_type_variation = &"LabelCaption"
		_combo.remove_theme_color_override(&"font_color")
		return
	_status.text = "SCRIPT READY"
	_combo.text = combo.to_upper()
	var style := tiers.style_for(main_gain, remaining)
	_combo.theme_type_variation = style
	match style:
		&"HandCritical":
			_combo.add_theme_color_override(&"font_color", DemoPalette.GOLD)
		&"HandStrong":
			_combo.add_theme_color_override(&"font_color", DemoPalette.TEAL)
		_:
			_combo.remove_theme_color_override(&"font_color")


func set_hand_eval(points: int, mult: float, output: int, has_hand: bool) -> void:
	if not has_hand:
		clear_hand_math()
		return
	var base_text := str(points)
	var mult_text := str(int(round(mult))) if is_equal_approx(mult, roundf(mult)) else "%.1f" % mult
	if _base.text != base_text:
		Juice.pulse(_base_chip, 1.14, 0.18)
	if _mult.text != mult_text:
		Juice.pulse(_mult_chip, 1.14, 0.18)
	_base.text = base_text
	_mult.text = mult_text
	_set_output(output)


func _set_output(value: int) -> void:
	var from := _output_value
	_output_value = value
	if value <= from:
		Juice.count_label(_output, value, value)
		return
	if Juice.on():
		AudioManager.sfx(&"score_tick", 0.05)
	Juice.count_label(_output, from, value, 0.22)


## Counts the defense readout down (a breach takes it to 0). Presentation only.
func tick_defense(to: int) -> void:
	if not _defense_value.visible:
		return
	Juice.count_label(_defense_value, int(_defense_value.text), to, 0.3)


## Brief flicker on a readout an ICE subroutine just hit: "output", "draw" or "defense".
func flicker(which: StringName) -> void:
	var target: Label = {&"output": _output, &"draw": _draw, &"defense": _defense_value}.get(which, _output)
	Juice.flicker(target)


func set_breach_forecast(main_gain: int, breach: bool) -> void:
	if breach:
		_breach.text = "BREACH +%d" % main_gain
		_breach.theme_type_variation = &"LabelDisplayLime"
	elif main_gain > 0:
		_breach.text = "GAIN +%d" % main_gain
		_breach.theme_type_variation = &"LabelDisplay"
	else:
		_breach.text = "NO BREACH"
		_breach.theme_type_variation = &"LabelCaption"


func set_scrape_costs(costs: Array[int], prompt := false) -> void:
	if costs.is_empty():
		_scrape.text = "SCRAPE —"
		return
	var parts: PackedStringArray = []
	for c in costs:
		parts.append(str(c))
	_scrape.text = "SCRAPE " + " / ".join(parts)
	if prompt:
		_scrape.text += " · PAY?"


func set_piles(draw_n: int, discard_n: int) -> void:
	_draw.text = "DRAW %d" % draw_n
	_discard.text = "DISC %d" % discard_n


func set_feedback(message: String) -> void:
	if message.is_empty():
		return
	_status.text = message


func clear_hand() -> void:
	_status.text = "NO SCRIPT"
	_combo.text = "—"
	_combo.theme_type_variation = &"LabelCaption"
	_combo.remove_theme_color_override(&"font_color")
	clear_hand_math()
	_breach.text = "NO BREACH"
	_breach.theme_type_variation = &"LabelCaption"


func clear_hand_math() -> void:
	_base.text = "0"
	_mult.text = "1"
	_set_output(0)


var _segments: Array[ColorRect] = []
var _power := -1


func show_signal(comp: RunComputation, goal: int, breach: bool, database: bool) -> void:
	if _segments.is_empty():
		for item in [_base_chip, _mult_chip, $Times, _output, $OutputLabel]:
			item.hide()
		$HandHead.text = "SCRIPT SIGNAL"
		for i in 12:
			var bar := ColorRect.new()
			bar.mouse_filter = MOUSE_FILTER_IGNORE
			bar.size = Vector2(15, 8 + i * 2)
			bar.position = Vector2(i * 19, 140 - bar.size.y)
			add_child(bar)
			_segments.append(bar)
		_output = Label.new()
		_output.position = Vector2(0, 148)
		_output.add_theme_font_size_override("font_size", 15)
		add_child(_output)
	var strength := signal_tier(comp, goal)
	var blocked := 0
	if comp != null:
		for routine in comp.fired:
			if routine.broken:
				blocked += 1
	_status.text = "SELECT 1–5 CARDS" if comp == null else "SCRIPT READY"
	var ink: Color = [DemoPalette.TEXT_DIM, DemoPalette.TEXT_DIM, DemoPalette.TEAL, DemoPalette.GREEN, DemoPalette.GOLD, DemoPalette.CREAM][strength]
	_output.text = ["Awaiting input", "Weak", "Stable", "Strong", "Critical", "Overkill"][strength]
	_output.add_theme_color_override("font_color", ink)
	_breach.text = "READY" if comp == null else ("BREACH" if breach else "DEFENDED") if database else ("CLEAR" if strength >= 4 else "LINK ACTIVE")
	if comp != null and comp.severed:
		_breach.text = "RUN ENDED"
	if blocked > 0:
		_output.text += "  /  %d INTERRUPTED" % blocked
	var lit := lit_segments(strength, _segments.size())
	for i in _segments.size():
		var segment := _segments[i]
		segment.color = ink if i < lit else DemoPalette.BORDER
		if strength > _power and i < lit:
			Juice.pulse(segment, 1.14, 0.15)
	if strength > _power and strength > 0:
		AudioManager.note(strength)
		Juice.pulse(_combo, 1.0 + strength * 0.03, 0.18)
	_power = strength


static func signal_tier(comp: RunComputation, goal: int) -> int:
	if comp == null:
		return 0
	var score := 0 if comp.severed else comp.hand_score
	var tier := 1
	for percent in [25, 60, 100, 150]:
		if score * 100 >= maxi(goal, 1) * percent:
			tier += 1
	return tier


static func lit_segments(tier: int, count: int) -> int:
	var steps: int = [0, 2, 5, 8, 10, 12][clampi(tier, 0, 5)]
	return roundi(count * steps / 12.0)
