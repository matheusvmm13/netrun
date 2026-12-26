class_name HandPreview
extends RefCounted
## Freeze the engine's options when committing the sample. Row numbers in the prompt
## refer to the original ICE order, whereas PreviewBuilder takes ICE identifiers.

var combo := "No Script"
var combo_id := -1
## The Script with its level, such as "Echo Lv 2".
var title := "No Script"
var points := 0
var mult := 1.0
var hand_score := 0
var computation: RunComputation
var _options: Dictionary
var _ice_uids: Array[int] = []


## ICE can take a wild card's protocol away and so change the Script. While the ICE is unread, hide_ice names the
## Script without it.
func _init(job: JobState, target: TargetNode, cards: Array, hide_ice := false) -> void:
	if cards.is_empty() or cards.size() > LevelTable.MAX_PLAY_CARDS:
		return
	_options = PreviewBuilder.build_for_cards(job, target, cards)
	computation = _options["computation"]
	var named := ScrapeRules.budget(job, target, cards) if hide_ice and not target.ice.is_empty() else computation
	combo_id = named.combo
	combo = Protocols.SCRIPTS[combo_id] if job.protocols else Combos.combo_name(combo_id)
	title = ScriptUpgrades.title(job, combo_id)
	points = computation.points
	mult = computation.mult
	hand_score = computation.hand_score
	for ice in target.ice:
		_ice_uids.append(ice.uid)


func settlement(paid_rows: Array[int] = []) -> Settlement:
	if _options.is_empty():
		return null
	var paid_uids: Array[int] = []
	for row in paid_rows:
		if row < 0 or row >= _ice_uids.size():
			return null
		paid_uids.append(_ice_uids[row])
	return PreviewBuilder.option_for(_options, paid_uids).get("settlement")
