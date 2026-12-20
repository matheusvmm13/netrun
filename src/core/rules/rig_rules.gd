class_name RigRules
extends RefCounted

const LIMIT := 100
const HARDWARE := {
	"filter": {"name": "Signal Filter", "price": 6, "text": "Every Run adds 1 less Trace."},
	"buffer": {"name": "Packet Buffer", "price": 6, "text": "One extra discard on each future server."},
	"ram": {"name": "RAM Board", "price": 8, "text": "One additional Daemon slot immediately."},
}

static func run_trace(job: JobState, level: LevelState, comp: RunComputation) -> int:
	if not job.rig:
		return 0
	var n := 3 + level.index
	for routine in comp.fired:
		if not routine.broken:
			n += 1
	if not comp.pulse.is_empty():
		n += 3
	if job.hardware.has("filter"):
		n -= 1
	return n

static func pulse_report(server: int, comp: RunComputation) -> String:
	match server:
		2: return "Security / Lost %d discard" % comp.pulse_loss
		4: return "Security / Lost %d %s" % [comp.pulse_loss, "Cred" if comp.pulse_loss == 1 else "Creds"]
	return "Security / " + comp.pulse
