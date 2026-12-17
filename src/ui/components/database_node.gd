@tool
class_name DatabaseNode
extends Control
## A Database on the back wall (32x31 art) with its name strip. A Database guarded by ICE is the same cylinder in teal and
## rose, inside an animated protection outline and with a shield seal; one without ICE has none of these. Its defense
## follows the tier and the level target (LevelTable); the tooltip shows the defense and, when guarded, each ICE's
## Scrape Cost on its own line. Activating the tip selects this Database as the run target.

signal selected

const OPEN := preload("res://assets/nodes/node_database_32x31.png")
const GUARDED := preload("res://assets/nodes/node_database_ice_32x31.png")

## Engine target uid once the sample wires the node (0 until then).
var target_uid := 0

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
@onready var _name: Label = $Strip/Name
@onready var _defense: Label = $Defense
@onready var _ice: Label = $Ice
@onready var _ice_costs: Label = $IceCosts
@onready var _aura: AnimatedSprite2D = $Aura
@onready var _seal: TextureRect = $Seal


func _ready() -> void:
	_refresh()


func defense() -> int:
	return LevelTable.defense_of(tier, target)


func is_guarded() -> bool:
	return not scrape_costs.is_empty()


## Guard a Database from the engine's own ICE list.
func set_guards(ice: Array) -> void:
	var costs: Array[int] = []
	for i: IceInstance in ice:
		costs.append(i.scrape_cost)
	scrape_costs = costs


func request_select() -> void:
	selected.emit()


func _refresh() -> void:
	if not is_node_ready():
		return
	_art.texture = GUARDED if is_guarded() else OPEN
	_name.text = node_name
	_defense.text = "DEF %d" % defense()
	_defense.visible = true
	var ice_n := scrape_costs.size()
	_ice.text = "ICE×%d" % ice_n
	_ice.visible = true
	if ice_n == 0:
		_ice_costs.text = ""
	else:
		var parts: PackedStringArray = []
		for cost in scrape_costs:
			parts.append(str(cost))
		_ice_costs.text = " / ".join(parts)
	_ice_costs.visible = true
	_aura.visible = is_guarded()
	_seal.visible = is_guarded()
	if is_guarded() and not Engine.is_editor_hint():
		_aura.play(&"idle")
