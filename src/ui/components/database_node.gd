@tool
class_name DatabaseNode
extends Control
## A Database on the back wall (40x30 art) with its name strip. A Database guarded by ICE is the same rack in teal and
## rose, inside an animated protection outline and with a shield seal; one without ICE has none of these. Its defense
## follows the tier and the level target (LevelTable); the tooltip shows the defense and, when guarded, each ICE's
## Scrape Cost on its own line.

const TIERS := [
	preload("res://assets/nodes/node_database_t1_40x30.png"),
	preload("res://assets/nodes/node_database_t2_40x30.png"),
	preload("res://assets/nodes/node_database_t3_40x30.png"),
]
const GUARDED_TIERS := [
	preload("res://assets/nodes/node_database_t1_ice_40x30.png"),
	preload("res://assets/nodes/node_database_t2_ice_40x30.png"),
	preload("res://assets/nodes/node_database_t3_ice_40x30.png"),
]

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


func _refresh() -> void:
	if not is_node_ready():
		return
	_art.texture = (GUARDED_TIERS if is_guarded() else TIERS)[tier - 1]
	_name.text = node_name
	_aura.visible = is_guarded()
	_seal.visible = is_guarded()
	if is_guarded() and not Engine.is_editor_hint():
		_aura.play(&"idle")
