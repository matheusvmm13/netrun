@tool
class_name DatabaseNode
extends Control
## A Database node (40x30 art) with its name strip: the name in the caption font and the defense number in gold. The defense follows the tier and the level target (LevelTable).
## The gold target ring is drawn by the screen around the whole column (node plus ICE stack).

const TIERS := [
	preload("res://assets/nodes/node_database_t1_40x30.png"),
	preload("res://assets/nodes/node_database_t2_40x30.png"),
	preload("res://assets/nodes/node_database_t3_40x30.png"),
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

@onready var _art: TextureRect = $Art
@onready var _name: Label = $Strip/Name
@onready var _def: Label = $DefChip/Value


func _ready() -> void:
	_refresh()


func defense() -> int:
	return LevelTable.defense_of(tier, target)


func _refresh() -> void:
	if not is_node_ready():
		return
	_art.texture = TIERS[tier - 1]
	_name.text = node_name
	_def.text = str(defense())
