@tool
class_name CardView
extends Control
## Native rank labels over the suit and special sheets in assets/cards (ui-art-direction.md 3 and 9.5).
## Regular and special cards share one Control; mini uses the 32x45 sheets. Activating a card (click or accept on its
## TipSource) only emits `activated`; the HandBoard decides which row the card belongs to.

enum Kind { REGULAR, SPECIAL, BACK }

const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const CELL := Vector2(48, 68)
const MINI_CELL := Vector2(32, 45)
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
## Rank order: A, 2 to 10, J, Q, K.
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
		if is_node_ready():
			_selection.visible = selected and not mini and kind != Kind.BACK

signal activated(card: CardView)
## Emitted when hover or keyboard focus starts or ends on the card (the TipSource drives it).
signal peek_changed(card: CardView, peeking: bool)

var peeking := false

@onready var _selection: TextureRect = $Selection
@onready var _top: Label = $TopRank
@onready var _bottom: Label = $BottomRank
@onready var _face: TextureRect = $Face
@onready var _shadow: ColorRect = $Shadow
@onready var _cast: TextureRect = $Cast


func _ready() -> void:
	_refresh()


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
			region.position = Vector2(0, suit_index * cell.y)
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
	_selection.visible = selected and not mini and kind != Kind.BACK
	_shadow.visible = is_rare() and not mini
	_cast.visible = not mini
	_refresh_ranks(cell)


func _refresh_ranks(cell: Vector2) -> void:
	_top.visible = kind != Kind.BACK
	_bottom.visible = _top.visible
	if not _top.visible:
		return
	var rank := rank_index
	var suit := suit_index
	if kind == Kind.SPECIAL:
		var entry: Dictionary = CardCatalogue.SPECIALS[special_index]
		rank = (int(entry["rank"]) - 1) % 13
		suit = entry["suit"]
	for mark: Label in [_top, _bottom]:
		mark.text = RANKS[rank]
		mark.add_theme_color_override(&"font_color", TooltipContent.SUIT_INK[suit])
		# m5x7 design size is 16; mini keeps a compact corner that still fits the 32x45 face.
		mark.add_theme_font_size_override(&"font_size", 10 if mini else 16)
		mark.size = Vector2(12, 11) if mini else Vector2(18, 16)

	_top.position = Vector2(3, 1) if mini else Vector2(4, 1)
	_bottom.position = cell - _top.position - _bottom.size
	_bottom.pivot_offset = _bottom.size / 2.0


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


## Applies an engine card to this view (regular face or special sheet column).
func apply_instance(card: CardInstance) -> void:
	if card.has_effect():
		kind = Kind.SPECIAL
		special_index = maxi(0, CardCatalogue.special_ids().find(card.entry_id))
	else:
		kind = Kind.REGULAR
		rank_index = 0 if card.rank == 14 else card.rank - 1
		suit_index = card.suit
