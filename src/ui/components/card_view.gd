@tool
class_name CardView
extends Control
## Live Protocol faces and the flat sample share rank marks and interaction states.

enum Kind { REGULAR, SPECIAL, BACK }

const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const CELL := Vector2(96, 136)
const MINI_CELL := Vector2(64, 90)
const RARE_SPECIALS: Array[int] = [8, 9]
const EMBLEM_SIZE := Vector2(28, 28)
const EMBLEM_MINI_SIZE := Vector2(20, 20)
const SUIT_SIZE := Vector2(36, 36)
const SUIT_MINI_SIZE := Vector2(24, 24)
const STYLE_FACE := preload("res://src/ui/theme/styles/flat_card_face.tres")
const STYLE_SELECTED := preload("res://src/ui/theme/styles/flat_card_selected.tres")
const STYLE_BACK := preload("res://src/ui/theme/styles/flat_card_back.tres")
const FONT_RANK := preload("res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf")
const SUIT_TEXTURES: Array[Texture2D] = [
	preload("res://assets/ui/flat/suit_spade.svg"),
	preload("res://assets/ui/flat/suit_heart.svg"),
	preload("res://assets/ui/flat/suit_diamond.svg"),
	preload("res://assets/ui/flat/suit_club.svg"),
]
const EMBLEM_TEXTURES: Array[Texture2D] = [
	preload("res://assets/ui/flat/emblem_mod_0.svg"),
	preload("res://assets/ui/flat/emblem_mod_1.svg"),
	preload("res://assets/ui/flat/emblem_mod_2.svg"),
	preload("res://assets/ui/flat/emblem_mod_3.svg"),
	preload("res://assets/ui/flat/emblem_mod_4.svg"),
	preload("res://assets/ui/flat/emblem_mod_5.svg"),
	preload("res://assets/ui/flat/emblem_mod_6.svg"),
	preload("res://assets/ui/flat/emblem_mod_7.svg"),
	preload("res://assets/ui/flat/emblem_mod_8.svg"),
	preload("res://assets/ui/flat/emblem_mod_9.svg"),
]

@export var kind: Kind = Kind.REGULAR:
	set(value):
		kind = value
		_refresh()
@export_range(0, 12) var rank_index := 0:
	set(value):
		rank_index = value
		_refresh()
@export_range(0, 3) var suit_index := 0:
	set(value):
		suit_index = value
		_refresh()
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
	var indexed := has_node("Protocol") and kind != Kind.BACK
	_face.visible = not indexed
	if has_node("Protocol"):
		$Protocol.visible = indexed
	if kind == Kind.BACK:
		_face.add_theme_stylebox_override(&"panel", STYLE_BACK)
	elif indexed:
		$Protocol.queue_redraw()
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

	if has_node("Protocol"):
		_top.hide()
		_bottom.hide()
		_suit.hide()
		_emblem.hide()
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
		# Modifier emblem: bottom-centre, distinct from pink selection border.
		var emblem_sz := EMBLEM_MINI_SIZE if mini else EMBLEM_SIZE
		_emblem.texture = EMBLEM_TEXTURES[clampi(special_index, 0, EMBLEM_TEXTURES.size() - 1)]
		_emblem.size = emblem_sz
		_emblem.position = Vector2((cell.x - emblem_sz.x) * 0.5, cell.y - emblem_sz.y - (8.0 if mini else 12.0))


func set_peek(on: bool) -> void:
	if on != peeking:
		peeking = on
		peek_changed.emit(self, on)


func activate() -> void:
	activated.emit(self)


func to_instance(uid: int) -> CardInstance:
	if kind == Kind.SPECIAL:
		var def: Dictionary = CardCatalogue.SPECIALS[special_index]
		return CardInstance.make(uid, int(def["rank"]), int(def["suit"]), def["effect"], def["id"])
	return CardInstance.make(uid, 14 if rank_index == 0 else rank_index + 1, suit_index)


func apply_instance(card: CardInstance) -> void:
	if card.has_effect():
		kind = Kind.SPECIAL
		special_index = maxi(0, CardCatalogue.special_ids().find(card.entry_id))
	else:
		kind = Kind.REGULAR
		rank_index = 0 if card.rank == 14 else card.rank - 1
		suit_index = card.suit


func show_protocol(card: CardInstance) -> void:
	if has_node("Protocol"):
		$Protocol.card = card
		$Protocol.queue_redraw()
		return
	var face := preload("res://src/ui/protocol_face.gd").new()
	face.name = "Protocol"
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.card = card
	add_child(face)
	face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_refresh()
