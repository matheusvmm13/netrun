class_name ScorePlayback
extends RefCounted
## Pure presentation of committed events, including any later Scrape settlement.
static func subtotal(step: Dictionary) -> String:
	return "%d × %s" % [step.points, str(step.mult)]


static func summarize(events: Array) -> PackedStringArray:
	var lines := PackedStringArray()
	var previous := {}
	for event in events:
		var data: Dictionary = event.data
		match event.type:
			&"RunCommitted":
				lines.append(str(data.combo_name).to_upper())
			&"SubroutineFired":
				lines.append("%s   /   %s" % [str(data.sub).replace("SUIT_LOCK", "PROTOCOL LOCK"),
					"Interrupted" if data.broken else "Fired"])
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
					lines.append("%s    %s    /    %s" % [step.source, delta, subtotal(step)])
					previous = step
				if data.feedback_loss > 0:
					lines.append("Feedback    /    -%d power" % data.feedback_loss)
				lines.append("%d power%s" % [data.hand_score, "    /    Minimum applied" if data.floor_applied else ""])
			&"RunCancelled":
				lines.append("Sever   /   No power delivered")
			&"ScoreApplied":
				lines.append("Scrape %d    /    Net %d    /    Main +%d" % [data.cost, data.net, data.main_gain])
			&"TraceChanged":
				lines.append("Trace +%d    /    %d of 100" % [data.amount, data.trace])
	return lines
