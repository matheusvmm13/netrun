@tool
class_name InteractionWindow
extends Control
## Reusable floating interaction shell with mandatory modal backdrop + focus trap.
## Host mode: self-contained content (e.g. PayScrapePrompt) is centered over the board.
## Shell mode: title bar + Body for lightweight notifications (Phase 2 placeholder).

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


func _ready() -> void:
	visible = false
	_backdrop.visible = false
	_shell.visible = false
	_backdrop.gui_input.connect(_on_backdrop_input)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Centers a self-contained window (Pay Scrape, etc.) and optionally dims the board.
func present_hosted(content: Control, mandatory: bool = true) -> void:
	_mandatory = mandatory
	_shell.visible = false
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


## Lightweight titled shell for short notifications / decisions without their own chrome.
func present(title: String, content: Control, mandatory: bool = true, shell_size: Vector2 = Vector2(208, 128)) -> void:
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


func dismiss() -> void:
	if not visible:
		return
	visible = false
	_backdrop.visible = false
	_shell.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _content != null:
		_content.visible = false
	if _previous_focus != null and is_instance_valid(_previous_focus) and _previous_focus.is_inside_tree():
		_previous_focus.grab_focus()
	_previous_focus = null
	closed.emit()


func is_open() -> bool:
	return visible


func body() -> Control:
	return _body


func _open_modal() -> void:
	_previous_focus = get_viewport().gui_get_focus_owner() as Control
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP if _mandatory else Control.MOUSE_FILTER_IGNORE
	_backdrop.visible = _mandatory
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP if _mandatory else Control.MOUSE_FILTER_IGNORE
	opened.emit()


func _on_backdrop_input(event: InputEvent) -> void:
	if not _mandatory:
		return
	if event is InputEventMouseButton and event.pressed:
		accept_event()
