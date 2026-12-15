@tool
class_name DatabaseNode
extends Control
## A Database node (40x30 art) with its name strip: name in the body font and the defense number in gold (the 60 px strip has no room for the word).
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
@export var defense := 180:
	set(value):
		defense = value
		_refresh()

@onready var _art: TextureRect = $Art
@onready var _name: Label = $Strip/Name
@onready var _def: Label = $Strip/Defense


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_art.texture = TIERS[tier - 1]
	_name.text = node_name
	_def.text = str(defense)
