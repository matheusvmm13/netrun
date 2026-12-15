@tool
class_name ScoreRail
extends Control
## Left rail: level, bold target, score, the selected hand's name with Points x Mult, the previewed Hand Score with the ICE
## deduction as its own term, and the selected server. Only the preview block changes while playing.

@onready var _hand_name: Label = $Math/HandName
@onready var _points: Label = $Math/PointsValue
@onready var _mult: Label = $Math/MultValue
@onready var _preview: Control = $Preview
@onready var _deduction: Control = $Preview/Deduction
@onready var _base: Label = $Preview/Deduction/Base
@onready var _ice_num: Label = $Preview/Deduction/IceNum
@onready var _score: Label = $Preview/ScoreRow/Score
@onready var _result: Label = $Preview/Result


func show_preview(p: Dictionary) -> void:
	var ok: bool = p.get("valid", false)
	_hand_name.text = p["combo"] if ok else "No hand"
	_points.text = str(p["points"]) if ok else "0"
	_mult.text = HandPreview.mult_text(p["mult"]) if ok else "0"
	_preview.visible = ok
	if not ok:
		return
	_deduction.visible = p["ice_loss"] > 0
	_base.text = str(p["base_score"])
	_ice_num.text = str(p["ice_loss"])
	_score.text = str(p["hand_score"])
	if not p["is_database"]:
		_result.text = "+%d SCORE" % p["gain"]
		_result.theme_type_variation = &"LabelLime"
	elif p["breach"]:
		_result.text = "BREACH +%d" % p["gain"]
		_result.theme_type_variation = &"LabelLime"
	else:
		_result.text = "NO BREACH"
		_result.theme_type_variation = &"LabelAmber"
