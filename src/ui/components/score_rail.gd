@tool
class_name ScoreRail
extends Control
## Left rail, top to bottom: the Main Server's name, the bold target, the current score, and a compartmented plate with the
## selected hand's name and its Points x Mult. Nothing else; the hand preview is the only part that changes while playing.

@onready var _server: Label = $ServerName
@onready var _target: Label = $TargetValue
@onready var _score: Label = $ScoreValue
@onready var _hand_name: Label = $Hand/HandName
@onready var _points: Label = $Hand/PointsValue
@onready var _mult: Label = $Hand/MultValue


func set_level(server_name: String, target: int, score: int) -> void:
	_server.text = server_name
	_target.text = str(target)
	_score.text = str(score)


func show_preview(p: Dictionary) -> void:
	var ok: bool = p.get("valid", false)
	_hand_name.text = p["combo"] if ok else "No hand"
	_points.text = str(p["points"]) if ok else "0"
	_mult.text = HandPreview.mult_text(p["mult"]) if ok else "0"
