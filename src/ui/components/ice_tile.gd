@tool
class_name IceTile
extends Control
## 60x33 ICE tile: 32x32 sprite on the left, Scrape Cost chip, up to two subroutine marks, Salvage hint crate.
## Cost, subroutines and the hint all come from IceCatalogue; the Salvage hint only says that a card may drop, never which.

const SUB_ICONS := {
	&"SHRED": preload("res://assets/ui/icons/ui_icon_sub_shred_11x11.png"),
	&"SEVER": preload("res://assets/ui/icons/ui_icon_sub_sever_11x11.png"),
}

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
@onready var _subs: Array[Control] = [$SubA, $SubB]
@onready var _crate: TextureRect = $Crate


func _ready() -> void:
	_refresh()


func scrape_cost() -> int:
	return IceCatalogue.scrape_cost(ice_id, target)


func _refresh() -> void:
	if not is_node_ready() or not IceCatalogue.DEFS.has(ice_id):
		return
	var def := IceCatalogue.def(ice_id)
	_sprite.sprite_frames = sprite_frames
	if sprite_frames and not Engine.is_editor_hint():
		_sprite.play(&"idle")
	_cost.text = str(scrape_cost())
	var subs: Array = def["subs"]
	for i in _subs.size():
		_subs[i].visible = i < subs.size()
		if i < subs.size():
			var sub_id: StringName = subs[i]["id"]
			var icon := SUB_ICONS.get(sub_id) as Texture2D
			_subs[i].get_node("Icon").texture = icon
			_subs[i].get_node("Icon").visible = icon != null
			_subs[i].get_node("Chip").visible = icon == null
			var code: String = IceCatalogue.SUBROUTINES[sub_id]["code"]
			_subs[i].get_node("Chip/Code").text = code.substr(code.length() - 2)
	_crate.visible = IceCatalogue.may_drop(ice_id)
