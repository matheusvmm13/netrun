@tool
class_name GameplayScreen
extends Control
## Gameplay screen mockup, "inside the PC": a perspective room with the Databases on the back wall (one guarded by ICE,
## one not), a score rail on the left, Daemons, actions and the deck on the right, and a selected row over a cropped hand
## at the bottom. It previews the selection with the engine and links Tab order; it does not run the game loop.

## Indices of the hand cards that start in the selected row.
@export var initial_selection: Array[int] = [1, 2, 4, 5, 6]

@onready var _board: HandBoard = $Board
@onready var _rail: ScoreRail = $ScoreRail
@onready var _pad: ActionPad = $SideRail/Actions
@onready var _archive: DatabaseNode = $NodeZone/Database1
@onready var _vault: DatabaseNode = $NodeZone/Database2

var sample: Dictionary
var _chain: Array[Control] = []
var _pay_scrape_open := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	sample = InPcSample.make()
	var level: LevelState = sample["level"]
	_rail.set_level(level.main.node_name, level.target_score, level.score)
	for pair in [[_archive, sample["archive"]], [_vault, sample["vault"]]]:
		var node: DatabaseNode = pair[0]
		var target: TargetNode = pair[1]
		node.node_name = target.node_name
		node.tier = target.tier
		node.target = level.target_score
		node.set_guards(target.ice)
	_board.selection_changed.connect(_on_selection_changed)
	_board.layout_changed.connect(_link_focus)
	_board.set_selection(initial_selection)


func _input(event: InputEvent) -> void:
	if _chain.is_empty() or get_viewport().gui_get_focus_owner() != null:
		return
	if event.is_action_pressed(&"ui_focus_next"):
		_chain[0].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_focus_prev"):
		_chain[_chain.size() - 1].grab_focus()
		get_viewport().set_input_as_handled()


func target() -> TargetNode:
	return sample["archive"]


func selected_instances() -> Array:
	var out: Array = []
	for card in _board.selected_cards():
		out.append(card.to_instance(_board.uid_of(card)))
	return out


func _on_selection_changed(uids: Array[int]) -> void:
	_rail.show_preview(HandPreview.build(sample["job"], target(), selected_instances()))
	var level: LevelState = sample["level"]
	_refresh_pad(uids.size())
	_link_focus()


func _refresh_pad(selected_count: int) -> void:
	var level: LevelState = sample["level"]
	_pad.set_state(selected_count, level.runs_left, level.discards_left, level.runs_total, sample["discards_total"], _pay_scrape_open)


## Mockup of the moment the Pay Scrape prompt opens: the run is already committed, so one run is spent and Run and Discard are
## locked until the prompt closes. Returns the runs left to show in the prompt, so both read the same number.
func begin_pay_scrape() -> int:
	var level: LevelState = sample["level"]
	if not _pay_scrape_open:
		_pay_scrape_open = true
		level.runs_left -= 1
		_refresh_pad(_board.selected_cards().size())
		_link_focus()
	return level.runs_left


func end_pay_scrape() -> void:
	_pay_scrape_open = false
	_refresh_pad(_board.selected_cards().size())
	_link_focus()


## Tab order: hand, selected row, Run, Discard, then the servers, their ICE and the Daemons.
func _link_focus() -> void:
	if not is_node_ready():
		return
	var chain: Array[Control] = []
	chain.append_array(_board.focus_chain())
	for button in [_pad.run_button, _pad.discard_button]:
		if not button.disabled:
			chain.append(button)
	for tip in find_children("Tip", "TipSource", true, false):
		if not _board.is_ancestor_of(tip):
			chain.append(tip)
	_chain = chain
	for i in chain.size():
		chain[i].focus_next = chain[i].get_path_to(chain[(i + 1) % chain.size()])
		chain[i].focus_previous = chain[i].get_path_to(chain[(i - 1 + chain.size()) % chain.size()])
	var picked := _board.selected_cards()
	if not picked.is_empty() and not _pad.run_button.disabled:
		var last := _board.tip_of(picked[picked.size() - 1])
		last.focus_neighbor_right = last.get_path_to(_pad.run_button)
		_pad.run_button.focus_neighbor_left = _pad.run_button.get_path_to(last)
		_pad.discard_button.focus_neighbor_left = _pad.discard_button.get_path_to(last)
