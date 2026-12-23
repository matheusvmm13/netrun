class_name ScorePlayback
extends RefCounted
## Pure presentation of committed events, including any later Scrape settlement.
static func subtotal(step: Dictionary) -> String:
	return "%d × %s" % [step.points, str(step.mult)]


static func security_banner(report: String) -> String:
	return "SECURITY TRIGGERED\n" + report.trim_prefix("Security / ")


static func routine_label(data: Dictionary) -> String:
	var effect := TooltipContent.routine(data.effect, data.target_score)
	if data.has("creds_lost"):
		return "Lost %d %s" % [data.creds_lost, "Cred" if data.creds_lost == 1 else "Creds"]
	if data.has("discards_lost"):
		return "Lost %d discard" % data.discards_lost
	if data.has("draw_penalty"):
		return "Draw %d fewer card" % data.draw_penalty
	return effect


static func summarize(events: Array) -> PackedStringArray:
	var lines := PackedStringArray()
	var previous := {}
	for event in events:
		var data: Dictionary = event.data
		match event.type:
			&"RunCommitted":
				lines.append(str(data.combo_name).to_upper())
				if data.target != TargetNode.MAIN_ID:
					lines.append("Database")
			&"IceDestroyed":
				lines.append("Destroyed   /   %s" % IceCatalogue.def(data.ice_id).name)
			&"SubroutineFired":
				lines.append("%s   /   %s" % ["Interrupted" if data.broken else "ICE", routine_label(data)])
			&"SecurityPulse":
				lines.append(data.report)
			&"CachePaid":
				lines.append("Cache   /   +%d Cred" % data.amount)
			&"HandScored":
				for step in data.steps:
					var delta := ""
					if not previous.is_empty():
						if step.points != previous.points:
							delta = "%+d points" % (step.points - previous.points)
						elif step.mult != previous.mult:
							var diff: float = step.mult - previous.mult
							delta = ("+" if diff > 0 else "") + str(diff) + " Mult"
						else:
							delta = "No change"
					if str(step.source).begins_with("ICE · "):
						lines.append("%s    /    %s" % [step.source, subtotal(step)])
					else:
						lines.append("%s    %s    /    %s" % [step.source, delta, subtotal(step)])
					previous = step
				if data.feedback_loss > 0:
					lines.append("ICE    /    -%d Power" % data.feedback_loss)
				lines.append("%d Power%s" % [data.hand_score, "    /    Minimum applied" if data.floor_applied else ""])
			&"RunCancelled":
				if data.get("cost", 0) > 0:
					lines.append("Scrape %d" % data.cost)
				lines.append("Run ended   /   No Power delivered")
			&"ScoreApplied":
				var payout := "Scrape %d    /    Power remaining %d" % [data.cost, data.net]
				if data.target == TargetNode.MAIN_ID:
					payout += "    /    Main +%d" % data.main_gain
				lines.append(payout)
			&"DatabaseBreached":
				lines.append("Breached    /    Defense %d    /    Overflow to Main +%d" % [data.defense, data.overflow])
			&"BreachFailed":
				lines.append("Defended    /    Defense %d    /    %d Power short    /    Main +0" % [data.defense, data.defense - data.net])
			&"TraceChanged":
				lines.append("Trace +%d    /    %d of 100" % [data.amount, data.trace])
	return lines
