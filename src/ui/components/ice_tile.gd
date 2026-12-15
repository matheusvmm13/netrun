@tool
class_name IceTile
extends Control
## 60x33 ICE tile: 32x32 sprite on the left, Scrape Cost chip, up to two subroutine icons, Salvage hint crate.

@export var sprite_frames: SpriteFrames:
	set(value):
		sprite_frames = value
		_refresh()
@export var cost := 40:
	set(value):
		cost = value
		_refresh()
@export var sub_a: Texture2D:
	set(value):
		sub_a = value
		_refresh()
@export var sub_b: Texture2D:
	set(value):
		sub_b = value
		_refresh()
@export var salvage_hint := false:
	set(value):
		salvage_hint = value
		_refresh()

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _cost: Label = $CostChip/Cost
@onready var _a: TextureRect = $SubA
@onready var _b: TextureRect = $SubB
@onready var _crate: TextureRect = $Crate


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_sprite.sprite_frames = sprite_frames
	if sprite_frames and not Engine.is_editor_hint():
		_sprite.play(&"idle")
	_cost.text = str(cost)
	_a.texture = sub_a
	_b.texture = sub_b
	_a.visible = sub_a != null
	_b.visible = sub_b != null
	_crate.visible = salvage_hint
