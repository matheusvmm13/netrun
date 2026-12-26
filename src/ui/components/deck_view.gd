class_name DeckView
extends Control
## Every card in the Job's deck, grouped by protocol and sorted by rank. It never shows draw order.

signal closed
## The card confirmed after choose().
signal chosen(uid: int)

const CARD_SCENE := preload("res://src/ui/components/card_view.tscn")
const TIP_SCENE := preload("res://src/ui/components/tip_source.tscn")
const TOOLTIP_SCENE := preload("res://src/ui/components/game_tooltip.tscn")
const ORIGIN := Vector2(150, 104)
const ROW_HEIGHT := 144.0
const ROW_WIDTH := 1080.0

var _title := Label.new()
var _counts := Label.new()
var _cards := Control.new()
var _close := Button.new()
var _confirm := Button.new()
var _choice := -1
## uid -> CardView, only while choosing.
var _views := {}
var _shown := {}
## The shared tooltip is drawn under this screen, and hidden with the board.
var _tooltip := TOOLTIP_SCENE.instantiate() as GameTooltip


func _init() -> void:
	z_index = 80
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = DemoPalette.NAVY_0
	dim.size = size
	add_child(dim)
	_heading(_title, 22, 34, DemoPalette.CREAM)
	_heading(_counts, 68, 16, DemoPalette.TEAL)
	add_child(_cards)
	DemoPalette.secondary(_close)
	_close.text = "CLOSE"
	_close.position = Vector2(1060, 24)
	_close.size = Vector2(196, 40)
	_close.pressed.connect(close)
	add_child(_close)
	_confirm.theme_type_variation = &"ButtonLime"
	_confirm.position = Vector2(1060, 72)
	_confirm.size = Vector2(196, 40)
	_confirm.pressed.connect(func() -> void:
		_dismiss()
		chosen.emit(_choice))
	add_child(_confirm)
	_tooltip.remove_from_group(&"game_tooltip")
	add_child(_tooltip)


func _heading(label: Label, y: float, px: int, ink: Color) -> void:
	label.position = Vector2(0, y)
	label.size = Vector2(1280, px + 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	add_child(label)


## Opens the deck to pick one card. describe(card) says what confirming does to it.
func choose(job: JobState, title: String, hint: String, confirm: String, describe: Callable) -> void:
	open(job)
	_title.text = title
	_counts.text = hint
	_close.text = "BACK"
	_confirm.text = confirm
	_confirm.disabled = true
	_confirm.show()
	for uid: int in _shown:
		var view: CardView = _shown[uid].view
		_views[uid] = view
		view.modulate.a = 1.0
		view.activated.connect(_pick.bind(_shown[uid].card, describe))


func _pick(view: CardView, card: CardInstance, describe: Callable) -> void:
	for other: CardView in _views.values():
		other.selected = other == view
	_choice = card.uid
	_counts.text = describe.call(card)
	_confirm.disabled = false
	_confirm.grab_focus()


func open(job: JobState) -> void:
	_views.clear()
	_shown.clear()
	_choice = -1
	_confirm.hide()
	_close.text = "CLOSE"
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.free()
	_title.text = "YOUR DECK    /    %d cards" % job.deck.size()
	var spent: Array = []
	var level := job.level
	var in_server := level != null and not level.cleared
	_counts.text = "Grouped by protocol. Draw order stays hidden."
	if in_server:
		spent = level.discard_pile + level.exiled
		_counts.text = "Hand %d    ·    Draw %d    ·    Discard %d (dimmed)" % [
			level.hand.size(), level.draw_pile.size(), level.discard_pile.size()]
		if not level.exiled.is_empty():
			_counts.text += "    ·    Quarantined %d (dimmed)" % level.exiled.size()
	for suit in 4:
		var row := job.deck.filter(func(c: CardInstance) -> bool: return c.suit == suit)
		row.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
			return a.rank < b.rank if a.rank != b.rank else a.uid < b.uid)
		var y := ORIGIN.y + suit * ROW_HEIGHT
		var name_label := Label.new()
		name_label.text = "%s  %d" % [Protocols.NAMES[suit], row.size()]
		name_label.position = Vector2(32, y + 54)
		name_label.add_theme_color_override("font_color", DemoPalette.AMBER)
		name_label.add_theme_font_size_override("font_size", 18)
		_cards.add_child(name_label)
		var step := minf(CardView.CELL.x + 8.0, (ROW_WIDTH - CardView.CELL.x) / maxf(1.0, row.size() - 1))
		for i in row.size():
			_add_card(row[i], Vector2(ORIGIN.x + i * step, y), spent.has(row[i]))
	show()
	_close.grab_focus()


func _add_card(card: CardInstance, at: Vector2, dimmed: bool) -> void:
	var holder := Control.new()
	holder.position = at
	holder.size = CardView.CELL
	var view := CARD_SCENE.instantiate() as CardView
	var tip := TIP_SCENE.instantiate() as TipSource
	tip.tooltip = _tooltip
	view.add_child(tip)
	holder.add_child(view)
	view.apply_instance(card)
	view.ready.connect(view.show_protocol.bind(card), CONNECT_ONE_SHOT)
	view.modulate.a = 0.4 if dimmed else 1.0
	_cards.add_child(holder)
	_shown[card.uid] = {"view": view, "card": card}


func close() -> void:
	if not visible:
		return
	_dismiss()
	closed.emit()


func _dismiss() -> void:
	_tooltip.hide_tip()
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
