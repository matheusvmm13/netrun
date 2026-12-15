class_name HandPreview
extends RefCounted
## What the score rail shows for the selected cards: the engine's own preview against one target (hand name, Points and
## Mult after the target's ICE, and the Hand Score they make). It is a read-only view of the engine; the rail itself
## shows only the name, Points and Mult.


static func build(job: JobState, target: TargetNode, cards: Array) -> Dictionary:
	if cards.is_empty() or cards.size() > LevelTable.MAX_PLAY_CARDS:
		return {"valid": false}
	var comp: RunComputation = PreviewBuilder.build_for_cards(job, target, cards)["computation"]
	return {
		"valid": true,
		"combo": Combos.combo_name(comp.combo),
		"points": comp.points,
		"mult": comp.mult,
		"hand_score": comp.hand_score,
	}


static func mult_text(mult: float) -> String:
	return str(int(mult)) if is_equal_approx(mult, floorf(mult)) else "%.1f" % mult
