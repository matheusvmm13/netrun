@tool
class_name MainServerHUD
extends Control
## The Corp the Runner is breaking into (GDD §6): Corp identity (amber emblem + server name), score / target,
## accurate breach bar, derived status, and level rule when one is active. No invented challenges.

signal main_selected
signal menu_pressed

enum Status { ONLINE, TARGETED, GUARDED, CLEARED, LOCKED }

@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

const TerminalMeter = preload("res://src/ui/components/terminal_meter.gd")
const EMBLEMS := [
	preload("res://assets/ui/corporations/aurum.png"),
	preload("res://assets/ui/corporations/vigil.png"),
	preload("res://assets/ui/corporations/helix.png"),
	preload("res://assets/ui/corporations/eidolon.png"),
]

## Fraction of the target left at which the required score starts to pulse.
const CLOSE_FRACTION := 0.3

const RULE_LABELS := {
	&"rationed_net": "RATIONED NET",
	&"hardened_perimeter": "HARDENED PERIMETER",
	&"aegis_adaptive": "AEGIS ADAPTIVE",
}

@onready var _server: Label = $Main/ServerName
@onready var _emblem_mark: Label = $Main/EmblemMark
@onready var _status: Label = $StatusLine
@onready var _rule: Label = $RuleLine
@onready var _rule_head: Label = $RuleHead
@onready var _target: Label = $Pair/TargetValue
@onready var _score: Label = $Pair/ScoreValue
@onready var _slash: Label = $Pair/Slash
@onready var _bar: ProgressBar = $Pair/Bar
@onready var _main_ring: Panel = $Main/Ring
@onready var _menu: Button = $Menu
@onready var _info: PopupPanel = $RunInfo
@onready var _links: Control = $NetworkLinks

var _meter: TerminalMeter
var _emblem: TextureRect
var _corp_index := 0
var _count: Tween
var _target_score := 520
var _score_value := 240
var _status_kind: Status = Status.ONLINE
var _db_anchors: Array[Vector2] = []
var _close_pulse: Tween


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_meter = TerminalMeter.new()
	_meter.attach(_bar)
	$Pair/BreachHead.hide()
	$Pair.position = Vector2(348, 4)
	_bar.size.x = 456
	_score.position = Vector2(128, 4)
	_slash.position = Vector2(216, 4)
	_target.position = Vector2(240, 2)
	_score.add_theme_font_size_override("font_size", 32)
	_target.add_theme_font_size_override("font_size", 23)
	_score.add_theme_color_override("font_color", DemoPalette.CREAM)
	_target.add_theme_color_override("font_color", DemoPalette.TEXT)
	for label: Control in [_score, _target, _slash, _server, _status, _rule, _rule_head, _menu]:
		label.add_theme_font_override("font", TerminalMeter.FONT)
	_emblem = TextureRect.new()
	_emblem.size = Vector2(48, 48)
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Main.add_child(_emblem)
	$Main.gui_input.connect(_on_main_gui_input)
	if has_node("Hit"):
		$Hit.gui_input.connect(_on_main_gui_input)
	$Main.focus_entered.connect(func(): $Main/FocusRing.visible = true)
	$Main.focus_exited.connect(func(): $Main/FocusRing.visible = false)
	_menu.pressed.connect(func():
		AudioManager.sfx(&"ui_press")
		menu_pressed.emit()
		($RunInfo/Box/Settings as SettingsPanel).sync()
		_info.popup_centered()
	)
	_slash.text = "/"
	_links.draw.connect(_draw_links)
	_links.mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_corporation(index: int, ink: Color) -> void:
	_meter.ink = ink
	_meter.queue_redraw()
	if index == _corp_index or index < 1 or index > EMBLEMS.size():
		return
	_corp_index = index
	$Main/Emblem.hide()
	_emblem_mark.hide()
	_emblem.texture = EMBLEMS[index - 1]
	var wordmark := FontVariation.new()
	wordmark.base_font = TerminalMeter.FONT
	wordmark.spacing_glyph = [2, 0, 1, 4][index - 1]
	if index == 2:
		wordmark.variation_transform = Transform2D(Vector2(0.94, 0), Vector2(-0.2, 1), Vector2.ZERO)
	$Main/Role.add_theme_font_override("font", wordmark)
	$Main/Role.add_theme_font_size_override("font_size", 15)
	$Main/Role.position.y = -4
	_server.add_theme_font_size_override("font_size", 16)


## Identity + objective from LevelState / Main TargetNode. Emblem mark is a placeholder from the name.
func set_level(server_name: String, target: int, score: int) -> void:
	if _count:
		_count.kill()
	_server.text = server_name
	_emblem_mark.text = _initials(server_name)
	_target_score = target
	_score_value = score
	_target.text = str(target)
	_score.text = str(score)
	_set_bar(score, false)
	_refresh_close_pulse(score)


## Updates score/target without killing an in-flight count-up tween when values match the tween end.
func set_score(score: int, target: int = -1) -> void:
	if target >= 0:
		_target_score = target
		_target.text = str(target)
	if _count and _count.is_running() and score == _score_value:
		return
	if _count:
		_count.kill()
	_score_value = score
	_score.text = str(score)
	_set_bar(score, false)
	_refresh_close_pulse(score)


## Binds the live level: score, rule (only when present), ICE-derived status, selection.
func bind_level(level: LevelState) -> void:
	var server_name := level.level_name
	if level.main != null and not level.main.node_name.is_empty():
		server_name = level.main.node_name
	set_level(server_name, level.target_score, level.score)
	refresh_presence(level)


## Status / rule / targeting from LevelState without resetting the score count tween.
func refresh_presence(level: LevelState) -> void:
	set_rule(level.rule)
	var ice_n := level.main.ice.size() if level.main != null else 0
	set_status(_status_for(level, ice_n), ice_n)
	set_main_targeted(level.selected_target == TargetNode.MAIN_ID)


func set_rule(rule: StringName) -> void:
	if rule == &"" or rule == null:
		_rule.visible = false
		_rule_head.visible = false
		_rule.text = ""
		return
	_rule.visible = true
	_rule_head.visible = true
	var label: String = RULE_LABELS.get(rule, String(rule).to_upper().replace("_", " "))
	_rule.text = "RULE // %s" % label


func set_status(kind: Status, ice_count: int = 0) -> void:
	_status_kind = kind
	match kind:
		Status.CLEARED:
			_status.text = "STATUS // CLEARED"
		Status.LOCKED:
			_status.text = "STATUS // LOCKED"
		Status.TARGETED:
			_status.text = "" if ice_count == 0 else "ICE×%d" % ice_count
		Status.GUARDED:
			_status.text = "STATUS // GUARDED · ICE×%d" % maxi(ice_count, 1)
		_:
			_status.text = "STATUS // ONLINE" if ice_count == 0 else "STATUS // ONLINE · ICE×%d" % ice_count


func set_run_info(seed_value: int, rule: String, creds: int, level_name: String) -> void:
	($RunInfo/Box/Body as Label).text = "JOB INFO\nRunner  %s\nCorp  %s\nSeed  %d\nRule  %s\nCreds  %d" % [
		copy.runner_handle, level_name, seed_value, rule, creds]


## Global point under the score readout, where Main Server run feedback lands.
func score_anchor() -> Vector2:
	var rect := _score.get_global_rect()
	return Vector2(rect.get_center().x, rect.end.y + 18.0)


func set_main_targeted(on: bool) -> void:
	_main_ring.visible = on
	if has_node("TargetBar"):
		$TargetBar.visible = on
	if has_node("SelectCue"):
		$SelectCue.hide()


## Database global centers for subtle network stubs from under the HUD chrome.
func set_database_anchors(points: Array[Vector2]) -> void:
	_db_anchors = points.duplicate()
	_links.queue_redraw()


func finish_count() -> void:
	if _count:
		_count.kill()
	_score.text = str(_score_value)
	_set_bar(_score_value, false)


func count_to(total: int) -> void:
	if _count:
		_count.kill()
	var start := _score_value
	_score_value = total
	if total == start:
		_set_bar(total, false)
		return
	if not Juice.on():
		_score.text = str(total)
		_set_bar(total, false)
		_refresh_close_pulse(total)
		return
	_count = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_count.tween_method(_tick_score, start, total, 0.34)
	if total > start:
		Juice.pulse(_score, 1.18, 0.24)
		_count.tween_callback(func() -> void: Juice.flash(_bar, Juice.bright(), Juice.MID))
	_refresh_close_pulse(total)



func _refresh_close_pulse(score: int) -> void:
	var remaining := _target_score - score
	var close := remaining > 0 and remaining <= int(_target_score * CLOSE_FRACTION)
	if _close_pulse and _close_pulse.is_valid():
		if close and Juice.on():
			return
		_close_pulse.kill()
	_close_pulse = null
	_target.scale = Vector2.ONE
	if not close or not Juice.on() or not is_inside_tree() or Engine.is_editor_hint():
		return
	Juice.center_pivot(_target)
	_close_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_close_pulse.tween_property(_target, "scale", Vector2.ONE * 1.08, 0.35)
	_close_pulse.tween_property(_target, "scale", Vector2.ONE, 0.35)


func _status_for(level: LevelState, ice_count: int) -> Status:
	if level.cleared:
		return Status.CLEARED
	if level.runs_left <= 0:
		return Status.LOCKED
	if level.selected_target == TargetNode.MAIN_ID:
		return Status.TARGETED
	if ice_count > 0:
		return Status.GUARDED
	return Status.ONLINE


func _initials(server_name: String) -> String:
	var parts := server_name.split(" ", false)
	if parts.is_empty():
		return "?"
	if parts.size() == 1:
		return parts[0].substr(0, mini(2, parts[0].length())).to_upper()
	return (parts[0].substr(0, 1) + parts[parts.size() - 1].substr(0, 1)).to_upper()


func _tick_score(value: int) -> void:
	_score.text = str(value)
	_set_bar(value, true)


func _set_bar(score: int, animating: bool) -> void:
	_bar.max_value = maxi(_target_score, 1)
	_bar.value = mini(score, _target_score)
	if score >= _target_score:
		_bar.theme_type_variation = &"ProgressBarThinGold"
		if animating:
			_bar.value = _bar.max_value
	else:
		_bar.theme_type_variation = &"ProgressBarThin"


func _draw_links() -> void:
	if _db_anchors.is_empty():
		return
	# Origin under the objective chrome; endpoints are already above each DB icon.
	var origin := Vector2(size.x * 0.5, float(CombatLayout.HUD.size.y))
	var max_y := float(CombatLayout.TARGET_AREA.position.y) - 2.0
	for point in _db_anchors:
		var local := _links.get_global_transform_with_canvas().affine_inverse() * point
		# Clamp above the target band so a bad anchor can never paint over icons/labels.
		var end := Vector2(local.x, mini(local.y, max_y))
		if end.y <= origin.y + 2.0:
			continue
		var link_c := DemoPalette.BORDER
		link_c.a = 0.45
		_links.draw_line(origin, end, link_c, 1.0, false)


func _on_main_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed(&"ui_accept"):
		$Main.grab_focus()
		main_selected.emit()
		accept_event()
