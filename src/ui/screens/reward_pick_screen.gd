class_name RewardPickScreen
extends Control
## Database data reward: pick 1 of the offered cards, or skip (GDD 7). Cards are real CardView scenes.

signal picked(index: int)

const CARD_SCENE := preload("res://src/ui/components/card_view.tscn")
const TIP_SCENE := preload("res://src/ui/components/tip_source.tscn")

@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

var _open := false

@onready var _row: HBoxContainer = %Row
@onready var _skip: Button = %Skip


func _ready() -> void:
	# Opaque enough that the HUD behind does not read through the title and Skip. Root z_index 60 sits above
	# the combat HUD (max 30) and below its tooltip layer (150), which also serves these cards.
	%Dim.color = DemoPalette.NAVY_0
	%Dim.modulate.a = 0.95
	%Title.text = copy.reward_head
	_skip.pressed.connect(func() -> void: _choose(-1))


## source: the breached Database's name (empty for non-Database offers).
func show_offer(cards: Array, source := "", cache := false) -> void:
	_open = true
	%Title.text = "ENCRYPTED CACHE" if cache else copy.reward_head
	if cache:
		%Sub.text = "Add one card to your deck, or skip. The Trace cost is already paid."
	else:
		%Sub.text = copy.reward_sub % (source if not source.is_empty() else "DATA")
	for child in _row.get_children():
		_row.remove_child(child)
		child.free()
	var scale := 2.0 if cards.size() <= 3 else 1.5
	for i in cards.size():
		var card := cards[i] as CardInstance
		_row.add_child(_slot(card, i, scale))
	if _row.get_child_count() > 0:
		var tip := _row.get_child(0).find_child("Tip", true, false) as Control
		if tip != null:
			tip.grab_focus()
	else:
		_skip.grab_focus()


func _slot(card: CardInstance, index: int, card_scale: float) -> Control:
	var slot := VBoxContainer.new()
	slot.custom_minimum_size = Vector2(108, 0)
	slot.alignment = BoxContainer.ALIGNMENT_CENTER
	slot.add_theme_constant_override(&"separation", 2)
	var holder := Control.new()
	holder.custom_minimum_size = CardView.CELL * card_scale
	var view := CARD_SCENE.instantiate() as CardView
	var tip := TIP_SCENE.instantiate() as Control
	tip.name = "Tip"
	view.add_child(tip)
	holder.add_child(view)
	view.apply_instance(card)
	view.ready.connect(view.show_protocol.bind(card), CONNECT_ONE_SHOT)
	view.scale = Vector2(card_scale, card_scale)
	slot.add_child(holder)
	var name_label := Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(108, 0)
	name_label.text = TooltipContent.command_title(card)
	var detail := Label.new()
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(108, 36)
	detail.text = TooltipContent.command_effect(card)
	slot.add_child(name_label)
	slot.add_child(detail)
	view.activated.connect(func(_card: CardView) -> void: _choose(index))
	return slot


func _choose(index: int) -> void:
	if not _open:
		return
	_open = false
	AudioManager.sfx(&"ui_press")
	picked.emit(index)


func _name_of(card: CardInstance) -> String:
	if card.has_effect():
		return String(CardCatalogue.entry(card.entry_id)["name"])
	return TooltipContent.card_title(card.rank, card.suit)


func _detail_of(card: CardInstance) -> String:
	if card.has_effect():
		return String(CardCatalogue.EFFECTS[card.effect_id]["text"])
	return "+%d points" % card.points()
