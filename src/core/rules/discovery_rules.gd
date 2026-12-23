class_name DiscoveryRules
extends RefCounted
## Demo databases stay hidden until a named objective is met.

const HIGH_TRACE := 40
const DAMAGE := 100
const LAYERS := ["Public Gateway", "Transaction Network", "Secure Archives", "Central Vault"]
const CONDITIONS := {
	"echo": "Execute an Echo",
	"damage": "Deal 100+ damage in one Run",
	"stream": "Execute a Stream",
	"interrupt": "Interrupt an ICE subroutine",
	"full_house": "Execute a Full House",
	"trace": "Reach high Trace",
}
## Encrypted locks show a partial hint, not the full objective.
const PARTIAL := {
	"echo": "Echo",
	"damage": "heavy Run",
	"stream": "Stream",
	"interrupt": "Interrupt",
	"full_house": "Trinity",
	"trace": "high Trace",
}


static func active(job: JobState) -> bool:
	return job.protocols and job.rig


static func layer_name(index: int) -> String:
	return LAYERS[clampi(index, 1, LAYERS.size()) - 1]


static func label(condition: String) -> String:
	return str(CONDITIONS.get(condition, condition))


static func partial(condition: String) -> String:
	return str(PARTIAL.get(condition, "a hidden lock"))


static func pool_for(level: LevelState) -> Array[String]:
	var pool: Array[String] = ["echo", "damage", "stream", "full_house", "trace"]
	if _has_ice(level):
		pool.append("interrupt")
	return pool


static func assign(job: JobState, level: LevelState) -> void:
	_categorize(level)
	var locked: Array[TargetNode] = []
	for db in level.databases:
		if db.category == TargetNode.ENCRYPTED or db.category == TargetNode.HIDDEN:
			locked.append(db)
	var pool := pool_for(level)
	job.rng.shuffle(&"level_gen", pool)
	for i in locked.size():
		locked[i].discover_when = pool[i % pool.size()]
	DatabaseRewards.assign(job, level)


## One Visible Database stays open. The next becomes Encrypted. The rest stay Hidden.
static func _categorize(level: LevelState) -> void:
	var visible_set := false
	var encrypted_set := false
	for db in level.databases:
		if db.discovered and not visible_set:
			db.category = TargetNode.VISIBLE
			db.locked = false
			db.discover_when = ""
			visible_set = true
		elif not encrypted_set:
			db.category = TargetNode.ENCRYPTED
			db.discovered = true
			db.locked = true
			encrypted_set = true
		else:
			db.category = TargetNode.HIDDEN
			db.discovered = false
			db.locked = true


static func met(condition: String, job: JobState, comp: RunComputation) -> bool:
	match condition:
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
