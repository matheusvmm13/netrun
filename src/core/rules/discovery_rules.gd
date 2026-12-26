class_name DiscoveryRules
extends RefCounted
## Demo databases stay hidden until a named objective is met.

const HIGH_TRACE := 40
const DAMAGE := 100
const LAYERS := ["Public Gateway", "Transaction Network", "Secure Archives", "Central Vault"]
const CONDITIONS := {
	"first_run": "First Script executed",
	"echo": "Execute an Echo",
	"damage": "Deal 100+ damage in one Run",
	"stream": "Execute a Stream",
	"interrupt": "Interrupt an ICE subroutine",
	"full_house": "Execute a Full House",
	"trace": "Reach high Trace",
}
## An Encrypted lock shows this much of its condition.
const PARTIAL := {
	"echo": "matching ranks",
	"damage": "a heavy Run",
	"stream": "one protocol",
	"interrupt": "stopped ICE",
	"full_house": "a big Script",
	"trace": "rising Trace",
}


static func partial(condition: String) -> String:
	return str(PARTIAL.get(condition, "an unknown key"))


static func active(job: JobState) -> bool:
	return job.protocols and job.rig


static func layer_name(index: int) -> String:
	return LAYERS[clampi(index, 1, LAYERS.size()) - 1]


static func label(condition: String) -> String:
	return str(CONDITIONS.get(condition, condition))


static func pool_for(level: LevelState) -> Array[String]:
	var pool: Array[String] = ["echo", "damage", "stream", "full_house", "trace"]
	if _has_ice(level):
		pool.append("interrupt")
	return pool


static func assign(job: JobState, level: LevelState) -> void:
	if Rewards.active(job):
		_categorize(level)
	var hidden: Array[TargetNode] = []
	for db in level.databases:
		if not db.discovered or db.locked:
			hidden.append(db)
	var pool := pool_for(level)
	job.rng.shuffle(&"level_gen", pool)
	for i in hidden.size():
		hidden[i].discover_when = pool[i % pool.size()]


## The Database that starts accessible is Visible, the next one Encrypted, and the rest stay Hidden.
static func _categorize(level: LevelState) -> void:
	var visible := false
	var encrypted := false
	for db in level.databases:
		if db.discovered and not visible:
			db.category = TargetNode.VISIBLE
			visible = true
		elif not encrypted:
			db.category = TargetNode.ENCRYPTED
			db.discovered = true
			db.locked = true
			encrypted = true
		else:
			db.category = TargetNode.HIDDEN


static func met(condition: String, job: JobState, comp: RunComputation) -> bool:
	match condition:
		"first_run":
			return comp != null
		"echo":
			return comp != null and comp.combo == Combos.PAIR
		"damage":
			return comp != null and comp.hand_score >= DAMAGE
		"stream":
			return comp != null and comp.combo == Protocols.STREAM
		"interrupt":
			if comp == null:
				return false
			for row in comp.fired:
				if bool(row.get("broken", false)):
					return true
			return false
		"full_house":
			return comp != null and comp.combo in [Combos.FULL_HOUSE, Combos.FLUSH_HOUSE]
		"trace":
			return job.trace >= HIGH_TRACE
	return false


static func _has_ice(level: LevelState) -> bool:
	if level.main != null and not level.main.ice.is_empty():
		return true
	for db in level.databases:
		if not db.ice.is_empty():
			return true
	return false
