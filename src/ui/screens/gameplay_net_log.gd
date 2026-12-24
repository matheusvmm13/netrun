class_name GameplayNetLog
extends RefCounted
## Net-log lines for one combat screen; copy lives on the FictionCopy resource.


var copy: FictionCopy
var terminal: TerminalTarget
var last_breach_name := ""


func jack_in() -> void:
	terminal.clear_log()
	terminal.push_log(copy.runner_says(copy.log_jack_in), TerminalTarget.Voice.RUNNER)
	terminal.push_log(copy.corp_says(copy.log_session), TerminalTarget.Voice.CORP)


func log_run(events: Array, _level: LevelState) -> void:
	for event in events:
		var ev := event as GameEvent
		match ev.type:
			&"SubroutineFired":
				if bool(ev.data.get("broken", false)):
					terminal.push_log("INTERRUPTED // " + ScorePlayback.routine_label(ev.data), TerminalTarget.Voice.RUNNER)
					continue
				var ice_name := String(IceCatalogue.def(ev.data["ice_id"])["name"])
				terminal.push_log(copy.ice_says(copy.log_ice_fired % [ice_name, ScorePlayback.routine_label(ev.data)]), TerminalTarget.Voice.CORP)
			&"RunCancelled":
				terminal.push_log(copy.ice_says(copy.log_run_cut), TerminalTarget.Voice.CORP)
			&"DatabaseBreached":
				last_breach_name = "Database"
				terminal.push_log(copy.runner_says(copy.log_breach % last_breach_name), TerminalTarget.Voice.RUNNER)
			&"BreachFailed":
				terminal.push_log(copy.corp_says(copy.log_breach_held % "Database"), TerminalTarget.Voice.CORP)
			&"ScoreApplied":
				var gain := int(ev.data.get("main_gain", 0))
				if gain > 0 and int(ev.data.get("target", -1)) == TargetNode.MAIN_ID:
					terminal.push_log(copy.runner_says(copy.log_main_gain % gain), TerminalTarget.Voice.RUNNER)
			&"TraceChanged":
				if not ev.data.get("parts", []).is_empty():
					terminal.push_log("TRACE +%d // %s" % [ev.data.amount, ScorePlayback.trace_note(ev.data.parts)], TerminalTarget.Voice.CORP)
			&"DatabaseDiscovered":
				var why := str(ev.data.get("label", ""))
				terminal.push_log(copy.probe_says(why if why != "" else copy.log_probe % "Database"), TerminalTarget.Voice.RUNNER)
