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
	%Dim.draw.connect(_skyline)
	_result_head.add_theme_font_size_override("font_size", 14)
	_verdict.add_theme_font_size_override("font_size", 36)
	_verdict.add_theme_font_override("font", preload("res://assets/fonts/space_grotesk_bold.ttf"))
	_new_job.custom_minimum_size = Vector2(322, 52)
	%Tagline.add_theme_color_override("font_color", DemoPalette.TEXT)
	%Tagline.add_theme_font_size_override("font_size", 17)
	%NextTarget.add_theme_font_size_override("font_size", 16)
	$Center/Box/Title.add_theme_font_size_override("font_size", 76)
	$Center/Box/Title.add_theme_font_override("font", preload("res://assets/fonts/space_grotesk_bold.ttf"))
	%RunnerTag.text = "RUNNER // " + copy.runner_handle
	%Tagline.text = copy.hub_tagline
	var first: Dictionary = LevelTable.LEVELS[0]
	%NextTarget.text = copy.hub_next_target % [String(first["name"]), LevelTable.target_of(1, Rewards.TARGET_PCT)]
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
		verdict = "SERVER CLEARED"
		ink = DemoPalette.GREEN
	elif bool(summary.get("job_lost", false)):
		verdict = "JOB LOST"
	if bool(summary.get("cleared", false)):
		var won := "%s: %s\n+%d Creds" % [copy.runner_handle, copy.access_granted_line % corp, int(summary["reward"])]
		var extra := ScorePlayback.outcome_lines(summary)
		if not extra.is_empty():
			won += "\n" + "\n".join(extra)
		_show_result(copy.access_granted_head, won, DemoPalette.GREEN)
		AudioManager.sfx(&"access_granted")
	elif bool(summary.get("job_lost", false)):
		var lost := "%s: %s\nMain Server %d / %d" % [
			corp.to_upper(), copy.connection_lost_line, int(summary["score"]), int(summary["target"])]
		var extra := ScorePlayback.outcome_lines(summary)
		if not extra.is_empty():
			lost += "\n" + "\n".join(extra)
		_show_result(copy.connection_lost_head, lost, DemoPalette.AMBER)
		AudioManager.sfx(&"connection_lost")
	else:
		_show_result("", "", DemoPalette.TEXT)
		_verdict.visible = false
		return
	$Center/Box/Title.hide()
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


## A fixed skyline frames the contract. Keep the centre clear at every result height.
func _skyline() -> void:
	var sky := %Dim as ColorRect
	var horizon := Vector2(640, 546)
	for i in range(-12, 13):
		sky.draw_line(horizon, Vector2(640 + i * 120, 720), DemoPalette.NAVY_2, 1)
	for i in 10:
		var y := 546 + 2 * i * i
		sky.draw_line(Vector2(0, y), Vector2(1280, y), DemoPalette.NAVY_2, 1)
	for side in 2:
		var accent := DemoPalette.TEAL if side == 0 else DemoPalette.AMBER
		for i in 8:
			var x := 42 * i if side == 0 else 1240 - 42 * i
			var height := (350 - i * 36) + ((i * 73 + side * 57) % 147)
			var roof := 546 - height
			sky.draw_rect(Rect2(x, roof, 40, height), DemoPalette.NAVY_1)
			sky.draw_line(Vector2(x + 21, roof), Vector2(x + 21, roof - 28), DemoPalette.BORDER, 1)
			sky.draw_circle(Vector2(x + 21, roof - 28), 2, accent)
			for floor_index in range(roof + 8, 540, 10):
				var bright := (floor_index + i * 13) % 17 < 3
				sky.draw_rect(Rect2(x + 6, floor_index, 28, 2), DemoPalette.with_alpha(accent, 0.4 if bright else 0.08))
