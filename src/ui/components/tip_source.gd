@tool
class_name TipSource
extends Control
## Makes its parent a tooltip source: hover or keyboard focus shows the GameTooltip (group "game_tooltip"),
## leaving or losing focus hides it. It covers the parent, shows a focus ring and forwards click or accept to the parent.

enum Kind { AUTO, DAEMON, HARDWARE }

## AUTO reads its parent. Equipment tips use the installed entry ID.
@export var kind := Kind.AUTO
@export var entry_id: StringName

@onready var _ring: Control = $FocusRing

## Reward offers show details inline so a floating tip cannot cover another choice.
var inline_details := false
## Set it when the source sits on a layer above the shared tooltip. Otherwise the group's tooltip is used.
var tooltip: GameTooltip
var _hovered := false
var _focused := false


func _ready() -> void:
	_ring.visible = false
	if get_parent() is DatabaseNode:
		# Overlay the target corners exactly; frost means focus, gold means targeted.
		_ring.theme_type_variation = &"BoxRingFocus"
		_ring.z_index = 1
		_ring.offset_left = -4
		_ring.offset_top = -4
		_ring.offset_right = 4
		_ring.offset_bottom = 4
	if Engine.is_editor_hint():
		return
	mouse_entered.connect(func(): _set_state(true, _focused))
	mouse_exited.connect(func(): _set_state(false, _focused))
	focus_entered.connect(func(): _set_state(_hovered, true))
	focus_exited.connect(func(): _set_state(_hovered, false))


## Keep the old pointer target while drawing the focus corners around the raised card.
func set_overhang(height: float) -> void:
	offset_bottom = height
	_ring.offset_bottom = 1.0 - height


func content() -> Dictionary:
	var parent := get_parent()
	match kind:
		Kind.DAEMON:
			return TooltipContent.for_daemon(entry_id)
		Kind.HARDWARE:
			return TooltipContent.for_hardware(entry_id)
	if parent is CardView and parent.has_node("Protocol"):
		var chip: CardInstance = parent.get_node("Protocol").card
		var tip := TooltipContent.command_tip(chip)
		var pilot := get_tree().get_first_node_in_group(&"aurum_pilot") if is_inside_tree() else null
		if pilot != null and pilot.is_ancestor_of(self):
			var identity: String = [
				"Force: one scores +5 Points.",
				"Ghost: one cuts 1 Trace against ICE. Two can interrupt.",
				"Logic: one adds +1 Mult.",
				"Cache: one adds a Point per 3 Creds, up to 5.",
			][chip.suit]
			tip.body = str(tip.body).replace(TooltipContent.protocol_identity(chip.suit), identity)
		return tip
	if parent is CardView and parent.has_meta("salvage"):
		var view := parent as CardView
		var copy := view.to_instance(0)
		var info := TooltipContent.for_special_index(view.special_index) if copy.has_effect() else TooltipContent.for_regular(copy.rank, copy.suit)
		info.name = "RECOVERED / " + str(info.name)
		info.body = "Single use. Cannot discard.\n" + str(info.body)
		return info
	if parent is CardView:
		var card := parent as CardView
		if card.kind == CardView.Kind.SPECIAL:
			return TooltipContent.for_special_index(card.special_index)
		if card.kind == CardView.Kind.REGULAR:
			var rank := 14 if card.rank_index == 0 else card.rank_index + 1
			return TooltipContent.for_regular(rank, card.suit_index)
	elif parent is DatabaseNode:
		var db := parent as DatabaseNode
		if db.is_offline():
			return TooltipContent.for_offline_database()
		if db.is_locked():
			return TooltipContent.for_locked_database(db.lock_hint)
		if not db.pilot_label.is_empty():
			var tip := TooltipContent.for_database(db.defense())
			tip.name = db.pilot_label
			tip.body = "Break in one Run. " + db.pilot_hint
			return tip
		return TooltipContent.for_database(db.defense(), db.scrape_costs, db.security_alert)
	return TooltipContent.empty()


func _set_state(hovered: bool, focused: bool) -> void:
	_hovered = hovered
	_focused = focused
	var card := get_parent() as CardView
	_ring.visible = focused or hovered
	if card != null:
		card.set_peek(hovered or focused)
	if inline_details:
		return
	var tip := tooltip if tooltip != null else get_tree().get_first_node_in_group(&"game_tooltip") as GameTooltip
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
		return
	var db := get_parent() as DatabaseNode
	if db != null:
		db.request_select()
