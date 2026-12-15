class_name HandPreview
extends RefCounted
## The numbers the score rail shows for the selected cards: the engine's own preview against one target, plus the same
## hand against a copy of the target with no ICE: Points x Mult is the base score and the ICE deduction is its own term. The result line assumes
## "pay nothing"; paying Scrape is the pay prompt's decision.


static func build(job: JobState, target: TargetNode, cards: Array) -> Dictionary:
	if cards.is_empty() or cards.size() > LevelTable.MAX_PLAY_CARDS:
		return {"valid": false}
	var preview := PreviewBuilder.build_for_cards(job, target, cards)
	var comp: RunComputation = preview["computation"]
	var bare := TargetNode.new()
	bare.is_main = target.is_main
	bare.uid = target.uid
	var base := RunResolver.compute(job, job.level, bare, cards)
	var settlement: Settlement = preview["options"][0]["settlement"]
	return {
		"valid": true,
		"combo": Combos.combo_name(comp.combo),
		"points": base.points,
		"mult": base.mult,
		"base_score": base.hand_score,
		"ice_loss": base.hand_score - comp.hand_score,
		"hand_score": comp.hand_score,
		"is_database": settlement.is_database,
		"breach": settlement.breach,
		"gain": settlement.overflow if settlement.is_database else settlement.main_gain,
	}


static func mult_text(mult: float) -> String:
	return str(int(mult)) if is_equal_approx(mult, floorf(mult)) else "%.1f" % mult
