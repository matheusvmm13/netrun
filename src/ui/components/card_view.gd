@tool
class_name CardView
extends Control
## Flat cream card face with Space Grotesk rank marks and SVG suit glyphs (flat demo).
## Regular and special cards share one Control; mini uses the half-size cell. Activating a card (click or accept on its
## TipSource) only emits `activated`; the HandBoard decides which row the card belongs to.

enum Kind { REGULAR, SPECIAL, BACK }

const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const CELL := Vector2(96, 136)
const MINI_CELL := Vector2(64, 90)
const RARE_SPECIALS: Array[int] = [8, 9]
const SPECIAL_SHEET_CELL := Vector2(48, 68)
const SPECIAL_SHEET_MINI_CELL := Vector2(32, 45)
const EMBLEM_SIZE := Vector2(36, 36)
const EMBLEM_MINI_SIZE := Vector2(24, 24)
const SUIT_SIZE := Vector2(40, 40)
const SUIT_MINI_SIZE := Vector2(28, 28)
const SHEET_SPECIAL := preload("res://assets/cards/cards_special_48x68.png")
const SHEET_SPECIAL_MINI := preload("res://assets/cards/cards_special_mini_32x45.png")
const STYLE_FACE := preload("res://src/ui/theme/styles/flat_card_face.tres")
const STYLE_SELECTED := preload("res://src/ui/theme/styles/flat_card_selected.tres")
const STYLE_BACK := preload("res://src/ui/theme/styles/flat_card_back.tres")
const FONT_RANK := preload("res://assets/fonts/space_grotesk_bold.ttf")
const SUIT_TEXTURES: Array[Texture2D] = [
	preload("res://assets/ui/flat/suit_spade.svg"),
	preload("res://assets/ui/flat/suit_heart.svg"),
	preload("res://assets/ui/flat/suit_diamond.svg"),
	preload("res://assets/ui/flat/suit_club.svg"),
]

@export var kind: Kind = Kind.REGULAR:
	set(value):
		kind = value
		_refresh()
## Rank order: A, 2 to 10, J, Q, K.
@export_range(0, 12) var rank_index := 0:
	set(value):
		rank_index = value
		_refresh()
## Suit order: spades, hearts, diamonds, clubs.
@export_range(0, 3) var suit_index := 0:
	set(value):
		suit_index = value
		_refresh()
## Column in the special sheet (catalogue order of the GDD 4.4); used only for the centre emblem.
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
		if is_node_ready():
			_apply_face_style()

signal activated(card: CardView)
## Emitted when hover or keyboard focus starts or ends on the card (the TipSource drives it).
signal peek_changed(card: CardView, peeking: bool)

var peeking := false

@onready var _face: Panel = $Face
@onready var _suit: TextureRect = $SuitGlyph
@onready var _emblem: TextureRect = $Emblem
@onready var _top: Label = $TopRank
@onready var _bottom: Label = $BottomRank


func _ready() -> void:
	_refresh()


func is_rare() -> bool:
	return kind == Kind.SPECIAL and special_index in RARE_SPECIALS


func _refresh() -> void:
	if not is_node_ready():
		return
	var cell := MINI_CELL if mini and kind != Kind.BACK else CELL
	custom_minimum_size = cell
	size = cell
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_face_style()
	_refresh_marks(cell)


func _apply_face_style() -> void:
	if not is_node_ready():
		return
	if kind == Kind.BACK:
		_face.add_theme_stylebox_override(&"panel", STYLE_BACK)
	elif selected and not mini:
		_face.add_theme_stylebox_override(&"panel", STYLE_SELECTED)
	else:
		_face.add_theme_stylebox_override(&"panel", STYLE_FACE)


func _refresh_marks(cell: Vector2) -> void:
	var show_face := kind != Kind.BACK
	_top.visible = show_face
	_bottom.visible = show_face
	_suit.visible = show_face and kind == Kind.REGULAR
	_emblem.visible = show_face and kind == Kind.SPECIAL
	if not show_face:
		return

	var rank := rank_index
	var suit := suit_index
	if kind == Kind.SPECIAL:
		var entry: Dictionary = CardCatalogue.SPECIALS[special_index]
		rank = (int(entry["rank"]) - 1) % 13
		suit = entry["suit"]

	var ink: Color = TooltipContent.SUIT_INK[suit]
	var font_size := 14 if mini else 18
	var mark_size := Vector2(22, 20) if mini else Vector2(28, 24)
	for mark: Label in [_top, _bottom]:
		mark.text = RANKS[rank]
		mark.add_theme_font_override(&"font", FONT_RANK)
		mark.add_theme_color_override(&"font_color", ink)
		mark.add_theme_font_size_override(&"font_size", font_size)
		mark.size = mark_size

	var inset := Vector2(6, 4) if mini else Vector2(8, 6)
	_top.position = inset
	_bottom.size = mark_size
	_bottom.position = cell - inset - _bottom.size
	_bottom.pivot_offset = _bottom.size / 2.0
	_bottom.rotation = PI

	if kind == Kind.REGULAR:
		var suit_sz := SUIT_MINI_SIZE if mini else SUIT_SIZE
		_suit.texture = SUIT_TEXTURES[suit]
		_suit.size = suit_sz
		_suit.position = (cell - suit_sz) * 0.5
	else:
		var sheet: Texture2D = SHEET_SPECIAL_MINI if mini else SHEET_SPECIAL
		var sheet_cell := SPECIAL_SHEET_MINI_CELL if mini else SPECIAL_SHEET_CELL
		var atlas := _emblem.texture as AtlasTexture
		if atlas == null:
			atlas = AtlasTexture.new()
			atlas.resource_local_to_scene = true
			_emblem.texture = atlas
		atlas.atlas = sheet
		atlas.region = Rect2(Vector2(special_index * sheet_cell.x, 0), sheet_cell)
		var emblem_sz := EMBLEM_MINI_SIZE if mini else EMBLEM_SIZE
		_emblem.size = emblem_sz
		_emblem.position = (cell - emblem_sz) * 0.5


func set_peek(on: bool) -> void:
	if on != peeking:
		peeking = on
		peek_changed.emit(self, on)


func activate() -> void:
	activated.emit(self)


## The engine card this view stands for (specials carry their fixed rank, suit and effect).
func to_instance(uid: int) -> CardInstance:
	if kind == Kind.SPECIAL:
		var def: Dictionary = CardCatalogue.SPECIALS[special_index]
		return CardInstance.make(uid, int(def["rank"]), int(def["suit"]), def["effect"], def["id"])
	return CardInstance.make(uid, 14 if rank_index == 0 else rank_index + 1, suit_index)


## Applies an engine card to this view (regular face or special emblem column).
func apply_instance(card: CardInstance) -> void:
	if card.has_effect():
		kind = Kind.SPECIAL
		special_index = maxi(0, CardCatalogue.special_ids().find(card.entry_id))
	else:
		kind = Kind.REGULAR
		rank_index = 0 if card.rank == 14 else card.rank - 1
		suit_index = card.suit
