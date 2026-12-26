class_name RigRules
extends RefCounted

const LIMIT := 100
const HARDWARE := {
	"filter": {"name": "Signal Filter", "price": 6, "text": "Every Run adds 1 less Trace."},
	"buffer": {"name": "Packet Buffer", "price": 6, "text": "One extra discard on each future server."},
	"ram": {"name": "RAM Board", "price": 8, "text": "One additional Daemon slot immediately."},
}

## Trace every Run adds on each Server, from route version 6.
static var SERVER_TRACE: Array = [4, 5, 6, 8]
const ICE_TRACE := 1
const SECURITY_TRACE := 3
const FILTER_TRACE := 1


static func _server_trace(job: JobState, server: int) -> int:
	if Protocols.scoring_only(job):
		return int(SERVER_TRACE[clampi(server, 1, SERVER_TRACE.size()) - 1])
	var escalation := maxi(0, server - 2) if job.routes and job.route_version >= 2 else 0
	return 3 + server + escalation


static func base_trace(job: JobState, server: int) -> int:
	return _server_trace(job, server) - (FILTER_TRACE if job.hardware.has("filter") else 0)


## Why a Run adds Trace: {"source", "amount", "interrupted"} rows in the order they apply.
## Every ICE that fired has a row, so an interrupted one shows that it added nothing.
static func trace_parts(job: JobState, level: LevelState, comp: RunComputation) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	if not job.rig:
		return parts
	parts.append({"source": "Server", "amount": _server_trace(job, level.index), "interrupted": false})
	if job.hardware.has("filter"):
		parts.append({"source": "Signal Filter", "amount": -FILTER_TRACE, "interrupted": false})
	var by_ice := {}
	for routine in comp.fired:
		var uid: int = routine.ice_uid
		if not by_ice.has(uid):
			var ice_id: StringName = routine.ice_id
			by_ice[uid] = {"source": str(IceCatalogue.DEFS[ice_id].name) if IceCatalogue.DEFS.has(ice_id) else "ICE",
				"amount": 0, "interrupted": true}
			parts.append(by_ice[uid])
		if not routine.broken:
			by_ice[uid].interrupted = false
			by_ice[uid].amount += _routine_trace(routine)
	if not comp.pulse.is_empty():
		parts.append({"source": "Security", "amount": SECURITY_TRACE, "interrupted": false})
	if comp.timing_trace > 0:
		parts.append({"source": "Missed hit", "amount": comp.timing_trace, "interrupted": false})
	if comp.ghost_trace > 0:
		var total := 0
		for part in parts:
			total += int(part.amount)
		parts.append({"source": "Ghost", "amount": -mini(comp.ghost_trace, maxi(0, total)), "interrupted": false})
	return parts


static func _routine_trace(routine: Dictionary) -> int:
	return ICE_TRACE + (int(routine.effect.n) if routine.sub == IceCatalogue.HUNT else 0)


## Trace that these ICE add to a computed Run.
static func ice_trace(comp: RunComputation, guards: Array) -> int:
	var uids := guards.map(func(guard: IceInstance) -> int: return guard.uid)
	var total := 0
	for routine in comp.fired:
		if not routine.broken and uids.has(routine.ice_uid):
			total += _routine_trace(routine)
	return total


static func run_trace(job: JobState, level: LevelState, comp: RunComputation) -> int:
	var total := 0
	for part in trace_parts(job, level, comp):
		total += int(part.amount)
	return total


## The most Trace one ICE can add. It never depends on which ICE it is, so a warning built on it reveals nothing.
static func worst_ice_trace() -> int:
	var worst := 0
	for id in IceCatalogue.DEFS:
		var def: Dictionary = IceCatalogue.DEFS[id]
		var amount: int = def["subs"].size() * ICE_TRACE
		if def.has("hunt"):
			amount += ICE_TRACE + int(def["hunt"])
		worst = maxi(worst, amount)
	return worst

static func pulse_report(server: int, comp: RunComputation) -> String:
	match server:
		2: return "Security / Lost %d discard" % comp.pulse_loss
		4: return "Security / Lost %d %s" % [comp.pulse_loss, "Cred" if comp.pulse_loss == 1 else "Creds"]
	return "Security / " + comp.pulse
