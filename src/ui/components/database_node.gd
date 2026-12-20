@tool
class_name DatabaseNode
extends Control
## A Database on the board with a flat SVG icon, name, DEF and ICE captions.
## Guarded Databases swap to the ice icon; Aura/Seal pixel chrome is retired. Defense follows tier and level target
## (LevelTable). Activating the tip selects this Database as the run target.
## Probe offline nodes show as unknown until discovered.

signal selected

const OPEN := preload("res://assets/ui/flat/icon_database.svg")
const GUARDED := preload("res://assets/ui/flat/icon_database_ice.svg")
const NODE_SIZE := Vector2(128, 140)
const ICON_SIZE := Vector2(64, 64)

enum ProbeState { ONLINE, OFFLINE }

## Engine target uid once the sample wires the node (0 until then).
var target_uid := 0
var live_defense := -1
var probe_state: ProbeState = ProbeState.ONLINE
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
var _home := Vector2.ZERO


func _ready() -> void:
	_home = position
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
	if is_offline():
		return
	selected.emit()


func _refresh() -> void:
	if not is_node_ready():
		return
	custom_minimum_size = NODE_SIZE
	if probe_state == ProbeState.OFFLINE:
		_art.texture = OPEN
		_art.modulate = Color(DemoPalette.TEXT_DIM.r, DemoPalette.TEXT_DIM.g, DemoPalette.TEXT_DIM.b, 0.55)
		_name.text = "???"
		_name.add_theme_color_override("font_color", DemoPalette.TEXT_DIM)
		_defense.text = "OFFLINE"
		_defense.visible = true
		_defense.add_theme_color_override("font_color", DemoPalette.TEXT_DIM)
		_ice.text = "UNMAPPED"
		_ice.visible = true
		_ice.add_theme_color_override("font_color", DemoPalette.TEXT_DIM)
		_ice_costs.text = ""
		_ice_costs.visible = false
		modulate = DemoPalette.MOD_SOFT
		return
	_art.modulate = DemoPalette.MOD_ID
	_art.texture = GUARDED if is_guarded() else OPEN
	_art.size = ICON_SIZE
	_art.position = Vector2((NODE_SIZE.x - ICON_SIZE.x) * 0.5, 8.0)
	_name.text = "Database"
	_name.add_theme_color_override("font_color", DemoPalette.TEXT)
	_defense.text = "DEF %d" % defense()
	_defense.visible = true
	_defense.add_theme_color_override("font_color", DemoPalette.AMBER)
	var ice_n := scrape_costs.size()
	_ice.text = "NO ICE" if ice_n == 0 else "ICE×%d" % ice_n
	_ice.visible = true
	_ice.add_theme_color_override("font_color", DemoPalette.TEXT_DIM if ice_n == 0 else DemoPalette.TEAL)
	if ice_n == 0:
		_ice_costs.text = ""
	else:
		var parts: PackedStringArray = []
		for cost in scrape_costs:
			parts.append(str(cost))
		_ice_costs.text = " / ".join(parts)
	_ice_costs.visible = true
	_ice_costs.add_theme_color_override("font_color", DemoPalette.TEXT_DIM)
	if _discover_tween == null or not _discover_tween.is_running():
		modulate = DemoPalette.MOD_ID
