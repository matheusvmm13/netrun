class_name HubScreen
extends Control
## Start of a job, and the return after one small server (GDD 3.1, 14 title: NEW JOB, shown as JACK IN).
## The Runner jacks in from here; endings come back as ACCESS GRANTED (Runner voice) or CONNECTION LOST (Corp voice).

signal new_job_pressed

@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

@onready var _status: Label = %Status
@onready var _result_head: Label = %ResultHead
@onready var _new_job: Button = %NewJob


func _ready() -> void:
	%Dim.color = DemoPalette.NAVY_0
	%RunnerTag.text = "RUNNER // " + copy.runner_handle
	%Tagline.text = copy.hub_tagline
	var first: Dictionary = LevelTable.LEVELS[0]
	%NextTarget.text = copy.hub_next_target % [String(first["name"]), int(first["target"])]
	_new_job.text = copy.hub_cta
	_show_result("", "", DemoPalette.TEXT)
	_new_job.pressed.connect(func() -> void: new_job_pressed.emit())
	_new_job.grab_focus()


## summary: cleared, name, score, target, reward (RunFlow / GameplayScreen job summary).
func show_result(summary: Dictionary) -> void:
	var corp := String(summary["name"])
	if bool(summary["cleared"]):
		var won := "%s: %s\n+%d Creds" % [copy.runner_handle, copy.access_granted_line % corp, int(summary["reward"])]
		_show_result(copy.access_granted_head, won, DemoPalette.GREEN)
	else:
		var lost := "%s: %s\nMain Server %d / %d" % [
			corp.to_upper(), copy.connection_lost_line, int(summary["score"]), int(summary["target"])]
		_show_result(copy.connection_lost_head, lost, DemoPalette.AMBER)
	_new_job.grab_focus()


func _show_result(head: String, body: String, ink: Color) -> void:
	_result_head.text = head
	_result_head.visible = not head.is_empty()
	_result_head.add_theme_color_override(&"font_color", ink)
	_status.text = body
	_status.visible = not body.is_empty()
