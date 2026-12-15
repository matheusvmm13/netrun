@tool
class_name CardView
extends Control
## One card drawn from the baked sheets in assets/cards (ui-art-direction.md 3 and 9.5).
## Regular and special cards share one Control; mini uses the 32x45 sheets. Selection lift is 8 px.

enum Kind { REGULAR, SPECIAL, BACK }

const CELL := Vector2(48, 68)
const MINI_CELL := Vector2(32, 45)
const LIFT := 8.0
const RARE_SPECIALS: Array[int] = [8, 9]
const SHEET_REGULAR := preload("res://assets/cards/cards_regular_48x68.png")
const SHEET_REGULAR_MINI := preload("res://assets/cards/cards_regular_mini_32x45.png")
const SHEET_SPECIAL := preload("res://assets/cards/cards_special_48x68.png")
const SHEET_SPECIAL_MINI := preload("res://assets/cards/cards_special_mini_32x45.png")
const SHEET_BACK := preload("res://assets/cards/cards_backs_48x68.png")

@export var kind: Kind = Kind.REGULAR:
	set(value):
		kind = value
		_refresh()
## Column in the regular sheets: A, 2 to 10, J, Q, K.
@export_range(0, 12) var rank_index := 0:
	set(value):
		rank_index = value
		_refresh()
## Row in the regular sheets: spades, hearts, diamonds, clubs.
@export_range(0, 3) var suit_index := 0:
	set(value):
		suit_index = value
		_refresh()
## Column in the special sheets (catalogue order of the GDD 4.4).
@export_range(0, 9) var special_index := 0:
	set(value):
		special_index = value
		_refresh()
@export var mini := false:
	set(value):
		mini = value
		_refresh()
@export var selected := false:
	set(value):
		selected = value
		_apply_selected()

@onready var _face: TextureRect = $Face
@onready var _shadow: ColorRect = $Shadow
@onready var _anim: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_refresh()
	_apply_selected(true)


func is_rare() -> bool:
	return kind == Kind.SPECIAL and special_index in RARE_SPECIALS


func _refresh() -> void:
	if not is_node_ready():
		return
	var cell := MINI_CELL if mini and kind != Kind.BACK else CELL
	var sheet: Texture2D
	var region := Rect2(Vector2.ZERO, cell)
	match kind:
		Kind.REGULAR:
			sheet = SHEET_REGULAR_MINI if mini else SHEET_REGULAR
			region.position = Vector2(rank_index * cell.x, suit_index * cell.y)
		Kind.SPECIAL:
			sheet = SHEET_SPECIAL_MINI if mini else SHEET_SPECIAL
			region.position = Vector2(special_index * cell.x, 0)
		_:
			sheet = SHEET_BACK
	var atlas := _face.texture as AtlasTexture
	atlas.atlas = sheet
	atlas.region = region
	custom_minimum_size = cell
	size = cell
	_face.size = cell
	_shadow.size = Vector2(44, 66)
	_shadow.visible = is_rare() and not mini


func _apply_selected(instant := false) -> void:
	if not is_node_ready():
		return
	if instant or Engine.is_editor_hint():
		_face.position.y = -LIFT if selected else 0.0
		return
	_anim.play("select" if selected else "deselect")
