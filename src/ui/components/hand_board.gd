@tool
class_name HandBoard
extends Control
## The card area of the gameplay screen: a selected row (up to LevelTable.MAX_PLAY_CARDS, centered, fully visible) over a
## hand row tucked halfway behind the cartridge rack. Hover or keyboard focus raises a hand card so it can be read;
## activating a card moves it between the rows. Every CardView lives under `Cards` exactly once and only its position
## changes, so a card can never be duplicated. This is layout and input only: it adds no rules.

signal selection_changed(uids: Array[int])
signal selection_rejected(card: CardView)
signal layout_changed

## How spent cards leave the board: PLAY flies them toward the run target, DISCARD slides them out to the right.
enum Exit { NONE, PLAY, DISCARD }

const MAX_SELECTED: int = LevelTable.MAX_PLAY_CARDS
const CARD_SIZE := Vector2(CombatLayout.CARD)
const SELECT_Y := CombatLayout.SELECT_Y
const HAND_REST_Y := CombatLayout.HAND_REST_Y
const PEEK_RAISE := CombatLayout.PEEK_RAISE
## Only extend the raised hit target as far as the bottom of the viewport.
const PEEK_OVERHANG := CombatLayout.BOARD.size.y - (HAND_REST_Y - PEEK_RAISE + CARD_SIZE.y)
const MOVE_SECONDS := 0.12
const PEEK_SECONDS := 0.1
const DEAL_SECONDS := 0.2
const DEAL_STAGGER := 0.05
const EXIT_SECONDS := 0.28
## Small tilt a card settles out of when it lands in the selected row.
const SETTLE_TILT := 0.07
const Z_HAND := 0
const Z_SELECTED := 5
const Z_PEEK := 20
const RAIL := preload("res://assets/ui/cards/rig_rail.png")
const SIGNAL_CELLS := 30
var signal_cells := 0

const CARD_SCENE := preload("res://src/ui/components/card_view.tscn")
const TIP_SCENE := preload("res://src/ui/components/tip_source.tscn")

@onready var _cards_root: Control = $Cards
@onready var _fx: Control = $Fx

var _selected: Array[CardView] = []
var _peeked: CardView
var _focus_chain: Array[Control] = []
## When true, activate / toggle is ignored (Pay Scrape freeze).
var interaction_locked := false


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	for card in cards():
		# Stable uids survive removals so multi-run mock previews stay consistent.
		if not card.has_meta(&"uid"):
			card.set_meta(&"uid", card.get_index() + 1)
		card.activated.connect(toggle)
		card.peek_changed.connect(_on_peek_changed)
	if not Engine.is_editor_hint():
		layout(false)


func cards() -> Array[CardView]:
	var out: Array[CardView] = []
	for c in _cards_root.get_children():
		if c is CardView:
			out.append(c)
	return out


## Lights the hand cards that would make a protocol stronger. boosts comes from ProtocolPower.boosts.
func show_boosts(boosts: Array[Dictionary]) -> void:
	var suits := {}
	for boost in boosts:
		suits[int(boost.uid)] = int(boost.suit)
	for card in cards():
		var face := card.get_node_or_null("Protocol") as ProtocolFace
		if face != null:
			face.boost = suits.get(uid_of(card), -1) if card not in _selected else -1


func is_selected(card: CardView) -> bool:
	return card in _selected


## Selected cards in hand order, which is also their left to right order in the row.
func selected_cards() -> Array[CardView]:
	var out: Array[CardView] = []
	for c in cards():
		if c in _selected:
			out.append(c)
	return out


func hand_cards() -> Array[CardView]:
	var out: Array[CardView] = []
	for c in cards():
		if c not in _selected:
			out.append(c)
	return out


## Stable card uids assigned when the board opens (survive later removals).
func uid_of(card: CardView) -> int:
	return int(card.get_meta(&"uid", card.get_index() + 1))


func selected_uids() -> Array[int]:
	var out: Array[int] = []
	for c in selected_cards():
		out.append(uid_of(c))
	return out


func toggle(card: CardView) -> void:
	if interaction_locked:
		return
	if card in _selected:
		_selected.erase(card)
	elif _selected.size() >= MAX_SELECTED:
		_reject(card)
		return
	else:
		_selected.append(card)
		_settle(card)
	AudioManager.sfx(&"card_select", 0.04)
	layout(true)
	selection_changed.emit(selected_uids())


## Replaces the selection with the cards at these indices (into the Cards children), without animation.
func set_selection(indices: Array[int]) -> void:
	_selected.clear()
	var all := cards()
	for i in indices:
		if i >= 0 and i < all.size() and all[i] not in _selected and _selected.size() < MAX_SELECTED:
			_selected.append(all[i])
	layout(false)
	selection_changed.emit(selected_uids())


func clear_selection() -> void:
	_selected.clear()
	layout(true)
	selection_changed.emit(selected_uids())


## Drops every card immediately. Used when a live job replaces the staged sample hand.
func clear_cards() -> void:
	_selected.clear()
	_peeked = null
	for card in cards():
		_cards_root.remove_child(card)
		card.free()
	layout(false)
	selection_changed.emit(selected_uids())


## Removes the given cards from the board (used after a run or discard). The board state changes at once; with motion on,
## the views leave through the Fx layer (`toward` is the run target's global point for PLAY) and free themselves.
func remove_cards(to_remove: Array[CardView], exit := Exit.NONE, toward := Vector2.ZERO) -> void:
	var leaving: Array[CardView] = []
	for card in to_remove:
		_selected.erase(card)
		if card == _peeked:
			_peeked = null
		if exit == Exit.NONE or not Juice.on() or not is_inside_tree():
			card.queue_free()
			continue
		leaving.append(card)
	for i in leaving.size():
		_send_off(leaving[i], i, exit, toward)
	await get_tree().process_frame
	layout(true)
	selection_changed.emit(selected_uids())


func _send_off(card: CardView, order: int, exit: Exit, toward: Vector2) -> void:
	var from := card.global_position
	_kill_move(card)
	card.reparent(_fx)
	card.global_position = from
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(tip_of(card) as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	(tip_of(card) as Control).focus_mode = Control.FOCUS_NONE
	Juice.center_pivot(card)
	var t := card.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var delay := order * 0.03
	if exit == Exit.PLAY:
		var dest := toward - card.size / 2.0 - card.get_parent_control().global_position
		t.tween_property(card, "position", dest, EXIT_SECONDS).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(card, "scale", Vector2.ONE * 0.45, EXIT_SECONDS).set_delay(delay)
		t.tween_property(card, "rotation", (order - 2) * 0.08, EXIT_SECONDS).set_delay(delay)
		t.tween_property(card, "modulate:a", 0.0, 0.12).set_delay(delay + EXIT_SECONDS - 0.08)
	else:
		t.tween_property(card, "position", card.position + Vector2(220.0, 60.0), 0.24).set_delay(delay).set_ease(Tween.EASE_IN)
		t.tween_property(card, "rotation", 0.35, 0.24).set_delay(delay).set_ease(Tween.EASE_IN)
		t.tween_property(card, "modulate:a", 0.0, 0.16).set_delay(delay + 0.08)
	t.chain().tween_callback(card.queue_free)


## Appends new hand cards from engine instances (drawn after a run or discard). New cards start unselected.
func add_cards(instances: Array[CardInstance]) -> Array[CardView]:
	var added: Array[CardView] = []
	for inst in instances:
		var card := CARD_SCENE.instantiate() as CardView
		var tip := TIP_SCENE.instantiate() as Control
		tip.name = "Tip"
		card.add_child(tip)
		_cards_root.add_child(card)
		card.apply_instance(inst)
		card.set_meta(&"uid", inst.uid)
		card.activated.connect(toggle)
		card.peek_changed.connect(_on_peek_changed)
		card.position = Vector2(size.x / 2.0 - CARD_SIZE.x / 2.0, HAND_REST_Y)
		added.append(card)
	if Juice.on() and is_inside_tree():
		# Dealt from the right edge (the deck side), one after another.
		for i in added.size():
			var card := added[i]
			card.position = Vector2(size.x, HAND_REST_Y + 24.0)
			card.rotation = 0.25
			card.modulate.a = 0.0
			card.set_meta(&"deal_delay", i * DEAL_STAGGER)
	layout(true)
	selection_changed.emit(selected_uids())
	return added


## Resting position of a card for the current selection, without the peek raise.
func rest_position(card: CardView) -> Vector2:
	var picked := selected_cards()
	var slot := picked.find(card)
	if slot >= 0:
		return Vector2(slot_x(slot), SELECT_Y)
	var hand := hand_cards()
	var step := hand_step(hand.size())
	var width := (hand.size() - 1) * step + CARD_SIZE.x
	return Vector2(roundf(size.x / 2.0 - width / 2.0 + hand.find(card) * step), HAND_REST_Y + arc(hand.find(card), hand.size()))


func target_position(card: CardView) -> Vector2:
	var pos := rest_position(card)
	if card == _peeked and card not in _selected:
		pos.y -= PEEK_RAISE
	return pos


## Step between hand cards; shrinks to keep the whole hand inside this board's width.
## Selecting cards must not change neighbors' X (step depends only on hand count + width).
func hand_step(count: int) -> float:
	if count <= 1:
		return CARD_SIZE.x
	var preferred := float(CombatLayout.HAND_STEP_PREFERRED) if count >= 6 else float(CombatLayout.CARD.x)
	var fit := (size.x - CARD_SIZE.x) / float(count - 1)
	var floor_step := float(CombatLayout.CARD.x) * 0.4
	return maxf(float(CombatLayout.CARD.x), minf(preferred, fit)) if count <= 7 else maxf(floor_step, minf(preferred, fit))


static func arc(index: int, count: int) -> int:
	# Flat resting row — intentional lift comes from peek/selection only.
	if count < 3:
		return 0
	return 0


func slot_x(slot: int) -> float:
	return ($Slots.get_child(slot) as Control).position.x


func layout(animate: bool) -> void:
	_place(animate)
	queue_redraw()
	for i in MAX_SELECTED:
		$Slots.get_child(i).visible = i >= _selected.size()
	_rebuild_focus()
	layout_changed.emit()


func _place(animate: bool) -> void:
	for card in cards():
		card.selected = card in _selected
		# A fully raised card must still catch the pointer at the bottom of its old slot.
		var tip := tip_of(card) as TipSource
		tip.set_overhang(PEEK_OVERHANG if card == _peeked and not card.selected else 0.0)
		card.z_index = Z_PEEK if card == _peeked and card not in _selected else (Z_SELECTED if card in _selected else Z_HAND)
		_move(card, target_position(card), animate and not Engine.is_editor_hint())


func _move(card: CardView, pos: Vector2, animate: bool, seconds := MOVE_SECONDS) -> void:
	_kill_move(card)
	var delay := float(card.get_meta(&"deal_delay", -1.0))
	card.remove_meta(&"deal_delay")
	if not animate or not Juice.on() or not card.is_inside_tree():
		card.position = pos
		if not card.has_meta(&"settle_tween"):
			card.rotation = 0.0
		card.modulate.a = 1.0
		return
	if delay >= 0.0:
		var deal := card.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		deal.tween_callback(AudioManager.sfx.bind(&"card_deal", 0.06)).set_delay(delay)
		deal.tween_property(card, "position", pos, DEAL_SECONDS).set_delay(delay)
		deal.tween_property(card, "rotation", 0.0, DEAL_SECONDS).set_delay(delay)
		deal.tween_property(card, "modulate:a", 1.0, 0.1).set_delay(delay)
		card.set_meta(&"move_tween", deal)
		return
	var settling := card.has_meta(&"settle_tween")
	if card.position == pos and card.modulate.a >= 1.0 and (settling or is_zero_approx(card.rotation)):
		return
	# Also finishes an interrupted deal, so no card is left tilted or see-through.
	var tween := card.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "position", pos, seconds)
	tween.tween_property(card, "modulate:a", 1.0, seconds)
	if not settling:
		tween.tween_property(card, "rotation", 0.0, seconds)
	card.set_meta(&"move_tween", tween)


func _kill_move(card: CardView) -> void:
	if card.has_meta(&"move_tween"):
		var old := card.get_meta(&"move_tween") as Tween
		if old != null and old.is_valid():
			old.kill()
		card.remove_meta(&"move_tween")


## Balatro-style wiggle as a card lands in the selected row: tilt, then settle flat.
func _settle(card: CardView) -> void:
	if card.has_meta(&"settle_tween"):
		var old := card.get_meta(&"settle_tween") as Tween
		if old != null and old.is_valid():
			old.kill()
		card.remove_meta(&"settle_tween")
	var t := Juice.tween(card)
	if t == null:
		return
	Juice.center_pivot(card)
	card.rotation = SETTLE_TILT if card.get_index() % 2 == 0 else -SETTLE_TILT
	t.tween_property(card, "rotation", 0.0, 0.22).set_trans(Tween.TRANS_BACK)
	t.tween_callback(card.remove_meta.bind(&"settle_tween"))
	card.set_meta(&"settle_tween", t)


func _on_peek_changed(card: CardView, peeking: bool) -> void:
	if peeking:
		_peeked = card
		if card not in _selected:
			AudioManager.sfx(&"card_hover", 0.05)
	elif _peeked == card:
		_peeked = null
	for c in cards():
		var tip := tip_of(c) as TipSource
		tip.set_overhang(PEEK_OVERHANG if c == _peeked and c not in _selected else 0.0)
		c.z_index = Z_PEEK if c == _peeked and c not in _selected else (Z_SELECTED if c in _selected else Z_HAND)
		_move(c, target_position(c), Juice.on(), PEEK_SECONDS)


func _reject(card: CardView) -> void:
	selection_rejected.emit(card)
	var home := target_position(card)
	if not Juice.on():
		card.position = home
		return
	var tween := Juice.tween(card)
	if tween == null:
		card.position = home
		return
	for dx in [3.0, -3.0, 2.0, -2.0, 0.0]:
		tween.tween_property(card, "position:x", home.x + dx, 0.03)


## Hand cards left to right, then selected cards left to right (their focus sources). The screen links this chain
## to the rest of the screen for Tab; arrow keys move within and between the two rows through the neighbors set here.
func focus_chain() -> Array[Control]:
	return _focus_chain


func tip_of(card: CardView) -> Control:
	return card.get_node("Tip") as Control


func _rebuild_focus() -> void:
	var hand := hand_cards()
	var picked := selected_cards()
	_focus_chain.clear()
	for row in [hand, picked]:
		for i in row.size():
			var tip := tip_of(row[i])
			_focus_chain.append(tip)
			tip.focus_neighbor_left = tip.get_path_to(tip_of(row[maxi(i - 1, 0)]))
			tip.focus_neighbor_right = tip.get_path_to(tip_of(row[mini(i + 1, row.size() - 1)]))
	for card in hand:
		var up := _nearest(card, picked)
		var tip := tip_of(card)
		tip.focus_neighbor_top = tip.get_path_to(tip_of(up)) if up != null else tip.get_path_to(tip)
		tip.focus_neighbor_bottom = tip.get_path_to(tip)
	for card in picked:
		var down := _nearest(card, hand)
		var tip := tip_of(card)
		tip.focus_neighbor_bottom = tip.get_path_to(tip_of(down)) if down != null else tip.get_path_to(tip)
		tip.focus_neighbor_top = tip.get_path_to(tip)


func _nearest(card: CardView, row: Array[CardView]) -> CardView:
	var best: CardView
	var best_dx := INF
	var x := rest_position(card).x
	for other in row:
		var dx := absf(rest_position(other).x - x)
		if dx < best_dx:
			best_dx = dx
			best = other
	return best


func sort_hand(by_protocol: bool) -> void:
	if interaction_locked:
		return
	var picked := selected_cards()
	var hand := hand_cards()
	# Special views use a catalogue index, so their regular rank and suit fields are placeholders.
	var keys := {}
	for i in hand.size():
		var card := hand[i].to_instance(0)
		var primary := card.suit * 16 + card.rank if by_protocol else card.rank * 4 + card.suit
		keys[hand[i]] = primary * hand.size() + i
	hand.sort_custom(func(a: CardView, b: CardView) -> bool: return keys[a] < keys[b])
	var order: Array[CardView] = []
	order.append_array(hand)
	order.append_array(picked)
	for i in order.size():
		_cards_root.move_child(order[i], i)
	layout(Juice.on())


## The rail lights up behind the slots that are filled. It says nothing about how strong the hand is.
func light_rail(cards: int) -> void:
	signal_cells = SIGNAL_CELLS * clampi(cards, 0, MAX_SELECTED) / MAX_SELECTED
	queue_redraw()


func _draw() -> void:
	var rail := Vector2(slot_x(2) + CARD_SIZE.x / 2.0 - 300, SELECT_Y - 48)
	draw_texture_rect(RAIL, Rect2(rail, Vector2(600, 52)), false)
	for i in SIGNAL_CELLS:
		var pos := rail + Vector2(61 + i * 16, 12)
		var lit := i < signal_cells
		draw_rect(Rect2(pos, Vector2(14, 10)), DemoPalette.RIG_SIGNAL if lit else DemoPalette.RIG_UNLIT)
		if lit:
			draw_rect(Rect2(pos, Vector2(14, 2)), DemoPalette.RIG_LIGHT)
	for i in range(_selected.size(), MAX_SELECTED):
		var center := Vector2(slot_x(i) + CARD_SIZE.x / 2.0, SELECT_Y + CARD_SIZE.y / 2.0)
		for dx in [-1, 1]:
			for dy in [-1, 1]:
				var corner := center + Vector2(dx * 40, dy * 56)
				draw_rect(Rect2(corner, Vector2(-dx * 16, -dy * 2)).abs(), DemoPalette.SOCKET_EDGE)
				draw_rect(Rect2(corner, Vector2(-dx * 2, -dy * 16)).abs(), DemoPalette.SOCKET_EDGE)
		draw_rect(Rect2(center - Vector2(7, 1), Vector2(14, 2)), DemoPalette.SOCKET_EDGE)
		draw_rect(Rect2(center - Vector2(1, 7), Vector2(2, 14)), DemoPalette.SOCKET_EDGE)
