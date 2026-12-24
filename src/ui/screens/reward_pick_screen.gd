class_name RewardPickScreen
extends Control
## Database data reward: pick 1 of the offered cards, or skip (GDD 7). Cards are real CardView scenes.

signal picked(index: int)
signal deck_requested

const CARD_SCENE := preload("res://src/ui/components/card_view.tscn")
const TIP_SCENE := preload("res://src/ui/components/tip_source.tscn")

@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

var _open := false

@onready var _row: HBoxContainer = %Row
@onready var _trait := Label.new()
@onready var _skip: Button = %Skip
@onready var _deck := Button.new()


func _ready() -> void:
	_trait.position = Vector2(100, 550)
	_trait.size = Vector2(1080, 34)
	_trait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trait.add_theme_color_override("font_color", DemoPalette.TEAL)
	_trait.add_theme_font_size_override("font_size", 17)
	add_child(_trait)
	_skip.position.y = 610
	_skip.focus_entered.connect(func() -> void: _trait.text = "Skip without taking anything.")
	%Dim.color = DemoPalette.NAVY_0
	%Dim.modulate.a = 1.0
	%Title.text = copy.reward_head
	DemoPalette.secondary(_skip)
	_skip.pressed.connect(func() -> void: _choose(-1))
	DemoPalette.secondary(_deck)
	_deck.text = "VIEW DECK"
	_deck.position = Vector2(1060, 24)
	_deck.size = Vector2(196, 40)
	_deck.pressed.connect(deck_requested.emit)
	add_child(_deck)


func focus_deck_button() -> void:
	_deck.grab_focus()


## Any reward offer (see Rewards): card, Daemon, Creds and Trace options share this screen.
## source_name: the breached Database's name, for Database offers.
func show_pending(pending: Dictionary, source_name := "") -> void:
	var source: StringName = pending.source
	show_offer([], source_name, source == &"cache", pending.options)
	match source:
		&"jack_in":
			%Title.text = "JACK IN"
			%Sub.text = "Take one boon for this Job, or skip."
		&"clear":
			%Title.text = "SERVER CLEARED"
			%Sub.text = "Add one card to your deck, or skip."


## source: the breached Database's name (empty for non-Database offers).
func show_offer(cards: Array, source := "", cache := false, options: Array = []) -> void:
	if options.is_empty():
		options = cards.map(func(card: CardInstance) -> Dictionary: return {"card": card})
	_open = true
	%Title.text = "ENCRYPTED CACHE" if cache else copy.reward_head
	if cache:
		%Sub.text = "Add one card to your deck, or skip. The Trace cost is already paid."
	else:
		var from := source if not source.is_empty() else "DATA"
		%Sub.text = copy.reward_sub % from
		if not options.is_empty() and not options.all(func(option: Dictionary) -> bool: return option.has("card")):
			%Sub.text = "%s // %s" % [from, "Take it, or skip" if options.size() == 1 else "Take one reward, or skip"]
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free() # A clicked card or button is still emitting when the next offer opens.
	var scale := 2.0 if options.size() <= 3 else 1.5
	for i in options.size():
		var option: Dictionary = options[i]
		if option.has("card"):
			_row.add_child(_slot(option.card, i, scale))
		else:
			_row.add_child(_boon(option, i))
	if _row.get_child_count() == 0:
		_skip.grab_focus()
		return
	var first := _row.get_child(0)
	var tip := first.find_child("Tip", true, false) as Control
	if tip != null:
		tip.grab_focus()
	elif first is Button:
		(first as Button).grab_focus()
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
	name_label.text = CardCatalogue.special_name(card) if card.has_effect() else TooltipContent.command_title(card)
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


## A reward that is not a card: a Daemon, Creds or Trace recovery.
func _boon(option: Dictionary, index: int) -> Button:
	var title := ""
	var body := ""
	if option.has("daemon"):
		var daemon := DaemonCatalogue.def(option.daemon)
		title = daemon.name
		body = "Daemon    ·    uses 1 RAM\n\n" + daemon.text
	elif option.has("creds"):
		title = "+%d Creds" % option.creds
		body = "Spend them at the Market."
	elif option.has("patch"):
		title = "Patch: " + CardCatalogue.effect_name(option.patch)
		body = "%s\n\nAdd this to an ordinary card you choose. Rank and protocol stay." % CardCatalogue.EFFECTS[option.patch].text
	elif option.has("overwrite"):
		var card := CardCatalogue.make_card(option.overwrite, 0)
		title = "Overwrite: " + CardCatalogue.special_name(card)
		body = "%s\n%s\n\nReplaces a card you choose." % [TooltipContent.command_title(card), TooltipContent.command_effect(card)]
	else:
		title = "Cool Trace"
		body = "-%d Trace" % option.trace
	var button := Button.new()
	DemoPalette.secondary(button)
	button.custom_minimum_size = Vector2(216, 272)
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.accessibility_name = title
	button.accessibility_description = body
	var label := Label.new()
	label.text = "%s\n\n%s" % [title, body]
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", DemoPalette.CREAM)
	button.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	button.focus_entered.connect(func() -> void: _trait.text = "")
	button.pressed.connect(func() -> void: _choose(index))
	return button


func _describe(card: CardInstance) -> void:
	_trait.text = "%s     /     %s" % [TooltipContent.command_title(card), Protocols.TRAITS[card.suit]] if card.has_effect() else ""


func _choose(index: int) -> void:
	if not _open:
		return
	_open = false
	AudioManager.sfx(&"ui_press")
	picked.emit(index)


## The player backed out of choosing a card. The same offer stands.
func reopen() -> void:
	_open = true
	_skip.grab_focus()


func _name_of(card: CardInstance) -> String:
	if card.has_effect():
		return String(CardCatalogue.entry(card.entry_id)["name"])
	return TooltipContent.card_title(card.rank, card.suit)


func _detail_of(card: CardInstance) -> String:
	if card.has_effect():
		return String(CardCatalogue.EFFECTS[card.effect_id]["text"])
	return "+%d points" % card.points()
