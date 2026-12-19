class_name ScorePlayback
extends RefCounted
## Pure presentation of committed events, including any later Scrape settlement.
static func subtotal(step: Dictionary) -> String:
	return "%d × %s" % [step.points, str(step.mult)]


static func routine_label(data: Dictionary) -> String:
	var name := str(data.sub).replace("SUIT_LOCK", "PROTOCOL LOCK")
	if data.has("creds_lost"):
		return "%s   /   Lost %d %s" % [name, data.creds_lost, "Cred" if data.creds_lost == 1 else "Creds"]
	if data.has("discards_lost"):
		return "%s   /   Lost %d discard" % [name, data.discards_lost]
	if data.has("draw_penalty"):
		return "%s   /   Draw %d fewer" % [name, data.draw_penalty]
	return name


static func summarize(events: Array) -> PackedStringArray:
	var lines := PackedStringArray()
	var previous := {}
	for event in events:
		var data: Dictionary = event.data
		match event.type:
			&"RunCommitted":
				lines.append(str(data.combo_name).to_upper())
				if data.target != TargetNode.MAIN_ID:
					lines.append("Database   /   " + str(data.target_name))
			&"SubroutineFired":
				lines.append("%s   /   %s" % ["Interrupted" if data.broken else "Fired", routine_label(data)])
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
				var payout := "Scrape %d    /    Net %d" % [data.cost, data.net]
				if data.target == TargetNode.MAIN_ID:
					payout += "    /    Main +%d" % data.main_gain
				lines.append(payout)
			&"DatabaseBreached":
				lines.append("Breached    /    Defense %d    /    Overflow to Main +%d" % [data.defense, data.overflow])
			&"BreachFailed":
				lines.append("Defended    /    Defense %d    /    %d power short    /    Main +0" % [data.defense, data.defense - data.net])
			&"TraceChanged":
				lines.append("Trace +%d    /    %d of 100" % [data.amount, data.trace])
	return lines
