@tool
class_name InteractionWindow
extends Control
## Reusable floating interaction shell with mandatory modal backdrop + focus trap.
## Host mode: self-contained content (e.g. PayScrapePrompt) is centered over the board.
## Shell mode: title bar + Body for lightweight notifications.

signal opened
signal closed

@onready var _backdrop: Control = $ModalBackdrop
@onready var _shell: Panel = $Shell
@onready var _title: Label = $Shell/TitleBar/Title
@onready var _body: Control = $Shell/Body
@onready var _host: Control = $Host

var _mandatory := false
var _previous_focus: Control
var _content: Control
var _focus_gate := false


func _ready() -> void:
	visible = false
	_backdrop.visible = false
	_shell.visible = false
	_backdrop.gui_input.connect(_on_backdrop_input)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_unhandled_input(false)


## Centers a self-contained window (Pay Scrape, etc.) and optionally dims the board.
## Refuses a second mandatory present while one is already open.
func present_hosted(content: Control, mandatory: bool = true) -> bool:
	if visible and _mandatory:
		push_warning("InteractionWindow: mandatory window already open")
		return false
	_mandatory = mandatory
	_shell.visible = false
	_hide_host_siblings(content)
	if content.get_parent() != _host:
		if content.get_parent() != null:
			content.reparent(_host)
		else:
			_host.add_child(content)
	_content = content
	content.visible = true
	var content_size := content.size
	if content_size == Vector2.ZERO:
		content_size = content.custom_minimum_size
	content.position = Vector2(
		roundf((size.x - content_size.x) / 2.0),
		roundf((size.y - content_size.y) / 2.0) - 12.0
	)
	_open_modal()
	return true


## Lightweight titled shell for short notifications / decisions without their own chrome.
func present(title: String, content: Control, mandatory: bool = true, shell_size: Vector2 = Vector2(208, 128)) -> bool:
	if visible and _mandatory:
		push_warning("InteractionWindow: mandatory window already open")
		return false
	_mandatory = mandatory
	_shell.visible = true
	_title.text = title
	_shell.size = shell_size
	_shell.position = Vector2(roundf((size.x - shell_size.x) / 2.0), roundf((size.y - shell_size.y) / 2.0) - 8.0)
	_body.position = Vector2(4, 18)
	_body.size = Vector2(shell_size.x - 8.0, shell_size.y - 22.0)
	if content.get_parent() != _body:
		if content.get_parent() != null:
			content.reparent(_body)
		else:
			_body.add_child(content)
	_content = content
	content.visible = true
	content.position = Vector2.ZERO
	_open_modal()
	return true


func dismiss() -> void:
	if not visible:
		return
	visible = false
	_backdrop.visible = false
	_shell.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_unhandled_input(false)
	_focus_gate = false
	if _content != null:
		_content.visible = false
	_restore_focus()
	_previous_focus = null
	_mandatory = false
	closed.emit()


func is_open() -> bool:
	return visible


func body() -> Control:
	return _body


func _open_modal() -> void:
	var current := get_viewport().gui_get_focus_owner() as Control
	if current == null or not _is_inside_window(current):
		_previous_focus = current
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP if _mandatory else Control.MOUSE_FILTER_IGNORE
	_backdrop.visible = _mandatory
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP if _mandatory else Control.MOUSE_FILTER_IGNORE
	_focus_gate = _mandatory
	set_process_unhandled_input(_mandatory)
	opened.emit()
	if _mandatory:
		_enter_focus.call_deferred()


func _enter_focus() -> void:
	if not visible or not _mandatory:
		return
	var first := _first_focusable(_content if _content != null else self)
	if first != null:
		first.grab_focus()
		_confine_focus_neighbors()


func _restore_focus() -> void:
	var candidate := _previous_focus
	if candidate != null and is_instance_valid(candidate) and candidate.is_inside_tree():
		if candidate.focus_mode != Control.FOCUS_NONE and not (candidate is BaseButton and (candidate as BaseButton).disabled):
			candidate.grab_focus()
			return
	# Fall back: clear focus rather than parking on a disabled control.
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null:
		owner.release_focus()


func _hide_host_siblings(keep: Control) -> void:
	for child in _host.get_children():
		if child is Control and child != keep:
			(child as Control).visible = false


func _is_inside_window(node: Node) -> bool:
	return _content != null and (_content == node or _content.is_ancestor_of(node)) \
		or _shell.is_ancestor_of(node) or node == _shell


func _first_focusable(root: Node) -> Control:
	if root is Control:
		var c := root as Control
		if c.focus_mode != Control.FOCUS_NONE and c.is_visible_in_tree():
			if not (c is BaseButton and (c as BaseButton).disabled):
				return c
	for child in root.get_children():
		var found := _first_focusable(child)
		if found != null:
			return found
	return null


func _focusables(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	if root is Control:
		var c := root as Control
		if c.focus_mode != Control.FOCUS_NONE and c.is_visible_in_tree():
			if not (c is BaseButton and (c as BaseButton).disabled):
				out.append(c)
	for child in root.get_children():
		out.append_array(_focusables(child))
	return out


func _confine_focus_neighbors() -> void:
	var root: Node = _content if _content != null else _shell
	var chain := _focusables(root)
	if chain.is_empty():
		return
	for i in chain.size():
		var cur := chain[i]
		var nxt := chain[(i + 1) % chain.size()]
		var prv := chain[(i - 1 + chain.size()) % chain.size()]
		cur.focus_next = cur.get_path_to(nxt)
		cur.focus_previous = cur.get_path_to(prv)
		cur.focus_neighbor_left = cur.focus_previous
		cur.focus_neighbor_right = cur.focus_next
		cur.focus_neighbor_top = cur.focus_previous
		cur.focus_neighbor_bottom = cur.focus_next


func _unhandled_input(event: InputEvent) -> void:
	if not _focus_gate or not visible:
		return
	if event.is_action_pressed(&"ui_focus_next") or event.is_action_pressed(&"ui_focus_prev") \
		or event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right") \
		or event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_down"):
		var owner := get_viewport().gui_get_focus_owner() as Control
		if owner == null or not _is_inside_window(owner):
			_enter_focus()
		get_viewport().set_input_as_handled()


func _on_backdrop_input(event: InputEvent) -> void:
	if not _mandatory:
		return
	if event is InputEventMouseButton and event.pressed:
		accept_event()
