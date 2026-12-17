class_name HubScreen
extends Control
## Start of a job, and the return after one small server (GDD 3.1, 14 title: NEW JOB).

signal new_job_pressed

@onready var _status: Label = %Status
@onready var _new_job: Button = %NewJob


func _ready() -> void:
	%Dim.color = Palette.NAVY
	_status.text = ""
	_new_job.pressed.connect(func() -> void: new_job_pressed.emit())
	_new_job.grab_focus()


func show_status(text: String) -> void:
	_status.text = text
	_new_job.grab_focus()
