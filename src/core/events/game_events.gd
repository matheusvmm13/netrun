class_name GameEvents
extends RefCounted
## Small helpers for reading ordered engine event batches in UI and flow controllers.


static func is_rejected(events: Array) -> bool:
	return not events.is_empty() and (events[0] as GameEvent).type == &"CommandRejected"


static func rejection_reason(events: Array) -> String:
	if not is_rejected(events):
		return ""
	return str((events[0] as GameEvent).data.get("reason", "REJECTED"))


static func has(events: Array, kind: StringName) -> bool:
	for event in events:
		if (event as GameEvent).type == kind:
			return true
	return false


static func level_ended(events: Array) -> bool:
	return has(events, &"LevelCleared") or has(events, &"JobLost")


static func level_summary(events: Array, level: LevelState) -> Dictionary:
	var cleared := false
	var reward := 0
	for event in events:
		var ev := event as GameEvent
		if ev.type == &"LevelCleared":
			cleared = true
			reward = int(ev.data.get("reward", 0))
	return {
		"cleared": cleared,
		"job_won": has(events, &"JobWon"),
		"job_lost": has(events, &"JobLost"),
		"reward": reward,
		"score": level.score,
		"target": level.target_score,
		"name": level.level_name,
	}