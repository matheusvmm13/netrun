@tool
class_name DatabaseNode
extends Control
## Pixel database with a shield for active ICE and a muted silhouette before discovery.

signal selected

const OPEN := preload("res://assets/nodes/database_open.png")
const GUARDED := preload("res://assets/nodes/database_guarded.png")
const OFFLINE := preload("res://assets/nodes/database_offline.png")
const PIXEL := preload("res://assets/fonts/m5x7.ttf")
const TARGET_RECT := Rect2(22, 0, 96, 80)

enum ProbeState { ONLINE, OFFLINE, LOCKED }

## Engine target uid once the sample wires the node (0 until then).
var pilot_hint := ""
var pilot_label := ""
var target_uid := 0
var live_defense := -1
var probe_state: ProbeState = ProbeState.ONLINE
## The part of an Encrypted Database's condition the board shows.
var lock_hint := ""
## The Security penalty that breaching this Database still cancels. Empty when unmarked.
var security_alert := "":
	set(value):
		security_alert = value
		queue_redraw()
var _discover_tween: Tween

@export_range(1, 3) var tier := 1:
	set(value):
		tier = value
		_refresh()
@export var node_name := "Archive-7":
	set(value):
		node_name = value
		_refresh()
## The level target the defense is a percentage of.
@export var target := 520:
	set(value):
		target = value
		_refresh()
## The Scrape Cost of each ICE guarding this Database, one entry per ICE (empty when unguarded).
@export var scrape_costs: Array[int] = []:
	set(value):
		scrape_costs = value
		_refresh()

@onready var _art: TextureRect = $Art
@onready var _name: Label = $Name
@onready var _defense: Label = $Defense
@onready var _ice: Label = $Ice
@onready var _ice_costs: Label = $IceCosts
@onready var _scan: ColorRect = $Scan

var _hit_tween: Tween
var _glitch_left := 0.0
var _home := Vector2.ZERO


func _ready() -> void:
	_home = position
	_art.draw.connect(_draw_activity)
	set_process(not Engine.is_editor_hint())
	_refresh()


## A hit must return to the current network layout, including after changing servers.
func place_at(origin: Vector2) -> void:
	if _hit_tween and _hit_tween.is_valid():
		_hit_tween.kill()
	_home = origin
	position = origin


func defense() -> int:
	return live_defense if live_defense >= 0 else LevelTable.defense_of(tier, target)


func is_guarded() -> bool:
	return not scrape_costs.is_empty()


func is_offline() -> bool:
	return probe_state == ProbeState.OFFLINE


func is_locked() -> bool:
	return probe_state == ProbeState.LOCKED


## Guard a Database from the engine's own ICE list.
func set_guards(ice: Array) -> void:
	var costs: Array[int] = []
	for i: IceInstance in ice:
		costs.append(i.scrape_cost)
	scrape_costs = costs


func set_probe_state(state: ProbeState) -> void:
	probe_state = state
	_refresh()


## Probe beat: the offline slot unfolds into the online node (scale + fade) under a short green scan line. No shaders.
func play_discovered() -> void:
	set_probe_state(ProbeState.ONLINE)
	if _discover_tween:
		_discover_tween.kill()
	scale = Vector2.ONE
	modulate = DemoPalette.MOD_ID
	_scan.visible = false
	AudioManager.sfx(&"probe_reveal")
	_glitch_left = 0.28
	_discover_tween = Juice.tween(self)
	if _discover_tween == null:
		return
	pivot_offset = Vector2(size.x / 2.0, 0.0)
	scale = Vector2(1.0, 0.15)
	modulate = DemoPalette.GREEN
	modulate.a = 0.2
	_scan.visible = true
	_scan.position.y = 0.0
	_scan.modulate.a = 1.0
	_discover_tween.set_parallel(true)
	_discover_tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	_discover_tween.tween_property(self, "modulate", DemoPalette.MOD_ID, 0.35)
	_discover_tween.tween_property(_scan, "position:y", size.y - _scan.size.y, 0.3).set_trans(Tween.TRANS_LINEAR)
	_discover_tween.tween_property(_scan, "modulate:a", 0.0, 0.1).set_delay(0.28)
	_discover_tween.chain().tween_callback(func() -> void: _scan.visible = false)


## Hit beat on the run target: shake + flash. A breach counts DEF down to 0 and flashes green; a held run flashes amber.
func play_hit(breach: bool) -> void:
	if _hit_tween and _hit_tween.is_valid():
		_hit_tween.kill()
		position = _home
	if breach:
		Juice.count_label(_defense, defense(), 0, 0.3, "DEF %d")
	_hit_tween = Juice.shake(self, _home, 7.0 if breach else 4.0, 0.3)
	Juice.flash(_art, DemoPalette.GREEN if breach else DemoPalette.AMBER, 0.3)


## ICE fired from this node: quick pink-to-amber flash on the icon and the ICE caption flickers.
func play_ice() -> void:
	var t := Juice.tween(_art)
	if t == null:
		return
	_art.modulate = DemoPalette.PINK
	t.tween_property(_art, "modulate", DemoPalette.AMBER, 0.1)
	t.tween_property(_art, "modulate", DemoPalette.MOD_ID, 0.2)
	Juice.flicker(_ice)


func request_select() -> void:
	if is_offline() or is_locked():
		return
	selected.emit()


func play_ice_break() -> void:
	if Juice.on() and not is_offline():
		_glitch_left = 0.16


func _process(delta: float) -> void:
	_glitch_left = maxf(0.0, _glitch_left - delta)
	if is_visible_in_tree() and not is_offline():
		_art.queue_redraw()


## The mark sits above the art, inside the target brackets.
func _draw() -> void:
	if security_alert.is_empty() or is_offline() or is_locked():
		return
	var ink := DemoPalette.ICE_MINT
	# The plate keeps the network cable from running through the word.
	draw_rect(Rect2(32, -20, 76, 18), DemoPalette.ICE_BLOCKED)
	draw_string(PIXEL, Vector2(0, -5), "SECURITY", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, ink)
	for x in [30.0, 106.0]:
		draw_rect(Rect2(x, 24, 4, 32), ink)
		draw_rect(Rect2(x if x < 70 else x - 6, 24, 10, 4), ink)
		draw_rect(Rect2(x if x < 70 else x - 6, 52, 10, 4), ink)


func _draw_activity() -> void:
	if is_offline() or not Juice.on() or Engine.is_editor_hint():
		return
	# Blink over the existing lamp, staggered across the network.
	if (Time.get_ticks_msec() + get_index() * 370) % 1700 < 140:
		_art.draw_rect(Rect2(50, 32, 4, 4), DemoPalette.DATABASE_LIGHT)
	if _glitch_left > 0.0:
		var shift := 6 if int(_glitch_left * 25) % 2 else -6
		for y in [16, 38]:
			_art.draw_texture_rect_region(_art.texture, Rect2(shift, y, 64, 6), Rect2(0, y / 2, 32, 3))
			shift = -shift


func _refresh() -> void:
	if not is_node_ready():
		return
	_name.visible = is_offline()
	_ice.visible = not is_offline()
	_ice_costs.visible = not is_offline() and not is_locked() and is_guarded()
	_art.modulate = DemoPalette.MOD_ID
	if is_offline():
		_glitch_left = 0.0
		_art.texture = OFFLINE
		_defense.text = "OFFLINE"
		_defense.add_theme_color_override("font_color", DemoPalette.DATABASE_OFFLINE)
		_ice.text = ""
		_ice_costs.text = ""
		return
	if is_locked():
		_art.texture = OFFLINE
		_defense.text = "LOCKED"
		_defense.add_theme_color_override("font_color", DemoPalette.AMBER)
		_ice.text = "ENCRYPTED"
		_ice.add_theme_color_override("font_color", DemoPalette.AMBER)
		_ice_costs.text = ""
		return
	_art.texture = GUARDED if is_guarded() else OPEN
	_defense.text = "DEF %d" % defense()
	_defense.add_theme_color_override("font_color", DemoPalette.ICE_GOLD)
	_ice.text = "ICE x%d" % scrape_costs.size() if is_guarded() else "NO ICE"
	_ice.add_theme_color_override("font_color", DemoPalette.DATABASE_GUARDED if is_guarded() else DemoPalette.DATABASE_OPEN)
	if not pilot_label.is_empty():
		_ice.text = pilot_label
		_ice_costs.visible = false
		_ice_costs.text = ""
		return
	var parts: PackedStringArray = []
	for cost in scrape_costs:
		parts.append(str(cost))
	_ice_costs.text = " / ".join(parts)
