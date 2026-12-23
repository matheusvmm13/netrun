class_name RewardPickScreen
extends Control
## Database data reward: pick 1 of the offered cards, or skip (GDD 7). Cards are real CardView scenes.

signal picked(index: int)

const CARD_SCENE := preload("res://src/ui/components/card_view.tscn")
const TIP_SCENE := preload("res://src/ui/components/tip_source.tscn")

@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

var _open := false

@onready var _row: HBoxContainer = %Row
@onready var _trait := Label.new()
@onready var _skip: Button = %Skip
@onready var _take: Button = %Take
@onready var _body: Label = %Body


func _ready() -> void:
	_trait.position = Vector2(100, 550)
	_trait.size = Vector2(1080, 34)
	_trait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trait.add_theme_color_override("font_color", DemoPalette.TEAL)
	_trait.add_theme_font_size_override("font_size", 17)
	add_child(_trait)
	_skip.position.y = 610
	_skip.focus_entered.connect(func() -> void: _trait.text = "Skip without adding a card.")
	%Dim.color = DemoPalette.NAVY_0
	%Dim.modulate.a = 1.0
	%Title.text = copy.reward_head
	DemoPalette.secondary(_skip)
	_skip.pressed.connect(func() -> void: _choose(-1))
	DemoPalette.secondary(_take)
	_take.pressed.connect(func() -> void: _choose(0))
	_take.hide()
	_body.hide()


## source: the breached Database's name (empty for non-Database offers).
func show_offer(cards: Array, source := "", cache := false) -> void:
	show_pending({"kind": "specials" if not cards.is_empty() and (cards[0] as CardInstance).has_effect() else "cards",
		"cards": cards}, source, cache)


func show_pending(pending: Dictionary, source := "", cache := false) -> void:
	_open = true
	var kind := str(pending.get("kind", "cards"))
	var cards: Array = pending.get("cards", [])
	%Title.text = "ENCRYPTED CACHE" if cache else copy.reward_head
	if cache:
		%Sub.text = "Add one card to your deck, or skip. The Trace cost is already paid."
	elif kind == "specials":
		%Sub.text = "%s // Pick 1 special card for your deck" % (source if not source.is_empty() else "DATA")
	elif kind == "daemon":
		%Sub.text = "%s // Install the recovered Daemon, or skip" % (source if not source.is_empty() else "DATA")
	elif kind == "creds":
		%Sub.text = "%s // Take the Creds, or skip" % (source if not source.is_empty() else "DATA")
	elif kind == "trace":
		%Sub.text = "%s // Recover Trace, or skip" % (source if not source.is_empty() else "DATA")
	else:
		%Sub.text = copy.reward_sub % (source if not source.is_empty() else "DATA")
	for child in _row.get_children():
		_row.remove_child(child)
		child.free()
	_body.hide()
	_take.hide()
	_trait.text = ""
	if kind in ["daemon", "creds", "trace"]:
		_body.show()
		_take.show()
		_take.text = "TAKE"
		if kind == "daemon":
			var daemon_id: StringName = pending.get("daemon", &"")
			var def: Dictionary = DaemonCatalogue.def(daemon_id)
			_body.text = "%s\n%s" % [def["name"], def["text"]]
		elif kind == "creds":
			_body.text = "+%d Creds" % int(pending.get("amount", 0))
		else:
			_body.text = "Recover %d Trace" % int(pending.get("amount", 0))
		_take.grab_focus()
		return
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
	slot.alignment = BoxContainer.ALIGNMENT_BEGIN
	slot.add_theme_constant_override(&"separation", 2)
	var holder := Control.new()
	holder.custom_minimum_size = CardView.CELL * card_scale
	var view := CARD_SCENE.instantiate() as CardView
	var tip := TIP_SCENE.instantiate() as TipSource
	tip.inline_details = true
	tip.focus_entered.connect(_describe.bind(card))
	tip.mouse_entered.connect(_describe.bind(card))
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
	name_label.text = CardCatalogue.entry(card.entry_id).name if card.has_effect() else TooltipContent.command_title(card)
	name_label.add_theme_color_override("font_color", DemoPalette.CREAM)
	name_label.add_theme_font_size_override("font_size", 17)
	var detail := Label.new()
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(108, 36)
	detail.text = TooltipContent.command_effect(card)
	detail.add_theme_color_override("font_color", DemoPalette.TEXT)
	detail.add_theme_font_size_override("font_size", 15)
	slot.add_child(name_label)
	slot.add_child(detail)
	view.activated.connect(func(_card: CardView) -> void: _choose(index))
	return slot


func _describe(card: CardInstance) -> void:
	_trait.text = "%s     /     %s" % [TooltipContent.command_title(card), Protocols.TRAITS[card.suit]] if card.has_effect() else ""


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
