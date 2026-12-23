@tool
class_name GameTooltip
extends Control
## Balatro-style tooltip: a dark plate with a title, an optional caption line, an optional inner well with the exact
## effect (key terms accented with palette colors) and a rarity badge only when the payload carries one (Daemons).
## It sits next to the source Control, inside the CombatLayout canvas, and never covers the source.

signal placed(rect: Rect2)
signal dismissed

const VIEW := Rect2(Vector2.ZERO, Vector2(CombatLayout.CANVAS))
const EDGE := 2.0
const GAP := 3.0
const BADGE_NAMES: Array[String] = ["Common", "Uncommon", "Rare"]
const BADGE_STYLES: Array[StringName] = [&"PanelChipSage", &"PanelChipTeal", &"PanelChipCrimson"]
const BADGE_LABELS: Array[StringName] = [&"LabelDisplaySoot", &"LabelDisplaySoot", &"LabelDisplay"]

@onready var _frame: PanelContainer = $Frame
@onready var _name: Label = $Frame/Margin/Column/Name
@onready var _caption: RichTextLabel = $Frame/Margin/Column/Caption
@onready var _well: PanelContainer = $Frame/Margin/Column/Well
@onready var _text: RichTextLabel = $Frame/Margin/Column/Well/Pad/Text
@onready var _badge_row: CenterContainer = $Frame/Margin/Column/BadgeRow
@onready var _badge: PanelContainer = $Frame/Margin/Column/BadgeRow/Badge
@onready var _badge_label: Label = $Frame/Margin/Column/BadgeRow/Badge/Label

var source: Control
var _suppressed: Control
var _serial := 0


func _ready() -> void:
	if not Engine.is_editor_hint():
		hide_tip()


func is_showing() -> bool:
	return _frame.visible


func tip_rect() -> Rect2:
	return Rect2(_frame.global_position, _frame.size)


## Shows the payload next to `from`. Ignored while the player has dismissed the tooltip for that same source.
func present(from: Control, content: Dictionary) -> void:
	if from == _suppressed or content.is_empty() or String(content.get("name", "")) == "":
		return
	source = from
	_serial += 1
	var serial := _serial
	_name.text = content["name"]
	var caption: String = content.get("caption", "")
	_caption.text = "[center]%s[/center]" % caption
	_caption.visible = caption != ""
	var body: String = content.get("body", "")
	_text.text = body
	_well.visible = body != ""
	var rarity: int = content.get("rarity", -1)
	_badge_row.visible = rarity >= 0
	if rarity >= 0:
		_badge.theme_type_variation = BADGE_STYLES[rarity]
		_badge_label.theme_type_variation = BADGE_LABELS[rarity]
		_badge_label.text = BADGE_NAMES[rarity]
	_frame.modulate.a = 0.0
	_frame.visible = true
	_frame.reset_size()
	await get_tree().process_frame
	await get_tree().process_frame
	if serial != _serial or source != from or not is_instance_valid(from):
		return
	_frame.reset_size()
	var target := from.get_global_rect()
	# Reserve the sorting row while the cartridge rises out of the rack.
	var card := from.get_parent() as CardView
	if card != null and not card.selected and card.get_parent().get_parent() is HandBoard:
		target = target.expand(Vector2(target.position.x, CombatLayout.SORT_Y - CombatLayout.S))
	_frame.position = place(target, _frame.get_combined_minimum_size())
	_frame.modulate.a = 1.0
	placed.emit(tip_rect())


## Hides the tooltip when it belongs to `from` (hover and focus both ended).
func release(from: Control) -> void:
	if from == _suppressed:
		_suppressed = null
	if from == source:
		hide_tip()


func hide_tip() -> void:
	_serial += 1
	source = null
	if is_node_ready():
		_frame.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _frame.visible and event.is_action_pressed(&"ui_cancel"):
		_suppressed = source
		hide_tip()
		dismissed.emit()
		get_viewport().set_input_as_handled()


## Picks the first of above, below, right, left that fits inside the canvas without touching the source;
## otherwise the clamped candidate with the least overlap.
static func place(target: Rect2, size: Vector2) -> Vector2:
	var inner := VIEW.grow(-EDGE)
	var center := target.get_center()
	var candidates: Array[Vector2] = [
		Vector2(center.x - size.x / 2.0, target.position.y - GAP - size.y),
		Vector2(center.x - size.x / 2.0, target.end.y + GAP),
		Vector2(target.end.x + GAP, center.y - size.y / 2.0),
		Vector2(target.position.x - GAP - size.x, center.y - size.y / 2.0),
	]
	var best := Vector2.ZERO
	var best_overlap := INF
	for candidate in candidates:
		var pos := candidate
		pos.x = clampf(pos.x, inner.position.x, inner.end.x - size.x)
		pos.y = clampf(pos.y, inner.position.y, inner.end.y - size.y)
		pos = pos.round()
		var rect := Rect2(pos, size)
		var overlap := rect.intersection(target).get_area() if rect.intersects(target) else 0.0
		if overlap == 0.0 and inner.encloses(rect):
			return pos
		if overlap < best_overlap:
			best_overlap = overlap
			best = pos
	return best
