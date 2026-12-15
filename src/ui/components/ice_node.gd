@tool
class_name IceNode
extends Control
## One ICE of a target: the sprite wrapped in a hexagonal protection aura (a silhouette no Database has), the Scrape Cost
## on a shield chip and a Salvage crate when it may drop a card. Subroutines and the rest live in the tooltip.

@export var ice_id: StringName = &"tripwire":
	set(value):
		ice_id = value
		_refresh()
## The level target the Scrape Cost is a percentage of.
@export var target := 520:
	set(value):
		target = value
		_refresh()
@export var sprite_frames: SpriteFrames:
	set(value):
		sprite_frames = value
		_refresh()

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _cost: Label = $CostChip/Cost
@onready var _crate: TextureRect = $Crate


func _ready() -> void:
	_refresh()


func scrape_cost() -> int:
	return IceCatalogue.scrape_cost(ice_id, target)


func _refresh() -> void:
	if not is_node_ready() or not IceCatalogue.DEFS.has(ice_id):
		return
	if sprite_frames != null:
		_sprite.sprite_frames = sprite_frames
	if not Engine.is_editor_hint():
		_sprite.play(&"idle")
	_cost.text = str(scrape_cost())
	_crate.visible = IceCatalogue.may_drop(ice_id)
