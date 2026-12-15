@tool
class_name TipSource
extends Control
## Makes its parent a tooltip source: hover or keyboard focus shows the GameTooltip (group "game_tooltip"),
## leaving or losing focus hides it. It covers the parent, shows a focus ring and forwards click or accept to the parent.

enum Kind { AUTO, DAEMON, RULE }

## AUTO reads the parent (CardView, IceNode or DatabaseNode); DAEMON and RULE read `entry_id`.
@export var kind := Kind.AUTO
@export var entry_id: StringName

@onready var _ring: Control = $FocusRing

var _hovered := false
var _focused := false


func _ready() -> void:
	_ring.visible = false
	if Engine.is_editor_hint():
		return
	mouse_entered.connect(func(): _set_state(true, _focused))
	mouse_exited.connect(func(): _set_state(false, _focused))
	focus_entered.connect(func(): _set_state(_hovered, true))
	focus_exited.connect(func(): _set_state(_hovered, false))


func content() -> Dictionary:
	var parent := get_parent()
	match kind:
		Kind.DAEMON:
			return TooltipContent.for_daemon(entry_id)
		Kind.RULE:
			return TooltipContent.for_rule(entry_id)
	if parent is CardView:
		var card := parent as CardView
		if card.kind == CardView.Kind.SPECIAL:
			return TooltipContent.for_special_index(card.special_index)
		if card.kind == CardView.Kind.REGULAR:
			var rank := 14 if card.rank_index == 0 else card.rank_index + 1
			return TooltipContent.for_regular(rank, card.suit_index)
	elif parent is IceNode:
		return TooltipContent.for_ice((parent as IceNode).ice_id)
	elif parent is DatabaseNode:
		var db := parent as DatabaseNode
		return TooltipContent.for_database(db.node_name, db.tier, db.defense())
	return TooltipContent.empty()


func _set_state(hovered: bool, focused: bool) -> void:
	_hovered = hovered
	_focused = focused
	_ring.visible = focused
	var card := get_parent() as CardView
	if card != null:
		card.set_peek(hovered or focused)
	var tip := get_tree().get_first_node_in_group(&"game_tooltip") as GameTooltip
	if tip == null:
		return
	if hovered or focused:
		tip.present(self, content())
	else:
		tip.release(self)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var clicked: bool = click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed(&"ui_accept"):
		_activate()
		if clicked:
			release_focus()
		accept_event()


func _activate() -> void:
	var card := get_parent() as CardView
	if card != null:
		card.activate()
