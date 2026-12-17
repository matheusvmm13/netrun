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


func _ready() -> void:
	_title.text = ">_ %s@netrun" % copy.runner_handle.to_lower()
	clear_hand()
	_render_log()


## Net log: Runner lines in teal, Corp / ICE lines in amber; older lines dim.
func push_log(line: String, voice: Voice) -> void:
	_log.append([line, voice])
	while _log.size() > _log_lines.size():
		_log.pop_front()
	if is_node_ready():
		_render_log()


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
	if selected_count <= 0 or combo.is_empty() or combo == "No hand":
		_status.text = "NO HAND"
		_combo.text = "—"
		_combo.theme_type_variation = &"LabelCaption"
		_combo.remove_theme_color_override(&"font_color")
		return
	_status.text = "HAND DETECTED"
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
	_base.text = str(points)
	_mult.text = str(int(round(mult))) if is_equal_approx(mult, roundf(mult)) else "%.1f" % mult
	_output.text = str(output)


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


func set_scrape_costs(costs: Array[int]) -> void:
	if costs.is_empty():
		_scrape.text = "SCRAPE —"
		return
	var parts: PackedStringArray = []
	for c in costs:
		parts.append(str(c))
	_scrape.text = "SCRAPE " + " / ".join(parts)


func set_piles(draw_n: int, discard_n: int) -> void:
	_draw.text = "DRAW %d" % draw_n
	_discard.text = "DISC %d" % discard_n


func set_feedback(message: String) -> void:
	if message.is_empty():
		return
	_status.text = message


func clear_hand() -> void:
	_status.text = "NO HAND"
	_combo.text = "—"
	_combo.theme_type_variation = &"LabelCaption"
	_combo.remove_theme_color_override(&"font_color")
	clear_hand_math()
	_breach.text = "NO BREACH"
	_breach.theme_type_variation = &"LabelCaption"


func clear_hand_math() -> void:
	_base.text = "0"
	_mult.text = "1"
	_output.text = "0"
