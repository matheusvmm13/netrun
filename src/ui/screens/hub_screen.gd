class_name HubScreen
extends Control
## Start of a job, and the return after one small server (GDD 3.1, 14 title: NEW JOB, shown as JACK IN).
## The Runner jacks in from here; endings come back as ACCESS GRANTED (Runner voice) or CONNECTION LOST (Corp voice).

signal new_job_pressed

@export var copy: FictionCopy = preload("res://src/ui/theme/fiction_copy.tres")

@onready var _status: Label = %Status
@onready var _result_head: Label = %ResultHead
@onready var _verdict: Label = %Verdict
@onready var _new_job: Button = %NewJob
@onready var _result_in: AnimationPlayer = $ResultIn


func _ready() -> void:
	%Dim.color = DemoPalette.NAVY_0
	%RunnerTag.text = "RUNNER // " + copy.runner_handle
	%Tagline.text = copy.hub_tagline
	var first: Dictionary = LevelTable.LEVELS[0]
	%NextTarget.text = copy.hub_next_target % [String(first["name"]), int(first["target"])]
	_new_job.text = copy.hub_cta
	_show_result("", "", DemoPalette.TEXT)
	_new_job.pressed.connect(func() -> void:
		AudioManager.sfx(&"ui_press")
		new_job_pressed.emit())
	_new_job.grab_focus()


## summary: cleared, job_won, job_lost, name, score, target, reward (RunFlow / GameplayScreen job summary).
func show_result(summary: Dictionary) -> void:
	var corp := String(summary["name"])
	var verdict := ""
	var ink := DemoPalette.AMBER
	if bool(summary.get("job_won", false)):
		verdict = "JOB WON"
		ink = DemoPalette.GREEN
	elif bool(summary.get("cleared", false)):
		verdict = "LEVEL CLEARED"
		ink = DemoPalette.GREEN
	elif bool(summary.get("job_lost", false)):
		verdict = "JOB LOST"
	if bool(summary.get("cleared", false)):
		var won := "%s: %s\n+%d Creds" % [copy.runner_handle, copy.access_granted_line % corp, int(summary["reward"])]
		_show_result(copy.access_granted_head, won, DemoPalette.GREEN)
		AudioManager.sfx(&"access_granted")
	elif bool(summary.get("job_lost", false)):
		var lost := "%s: %s\nMain Server %d / %d" % [
			corp.to_upper(), copy.connection_lost_line, int(summary["score"]), int(summary["target"])]
		_show_result(copy.connection_lost_head, lost, DemoPalette.AMBER)
		AudioManager.sfx(&"connection_lost")
	else:
		_show_result("", "", DemoPalette.TEXT)
		_verdict.visible = false
		return
	_verdict.text = verdict
	_verdict.visible = true
	_verdict.add_theme_color_override(&"font_color", ink)
	_play_result_in()
	_new_job.grab_focus()


## Ending text types on (ResultHead) and the status fades in. Reduced motion jumps straight to the last frame.
func _play_result_in() -> void:
	_result_in.play(&"result_in")
	if not Juice.on():
		_result_in.advance(_result_in.current_animation_length)


func _show_result(head: String, body: String, ink: Color) -> void:
	_result_head.text = head
	_result_head.visible = not head.is_empty()
	_result_head.add_theme_color_override(&"font_color", ink)
	_status.text = body
	_status.visible = not body.is_empty()
	if head.is_empty():
		_verdict.visible = false
