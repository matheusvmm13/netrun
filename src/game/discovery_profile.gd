class_name DiscoveryProfile
extends RefCounted
## Local knowledge only. Never consumed by JobEngine, bots or replays.
const SAVE_PATH := "user://script_library_v1.cfg"
const FAMILIES := {
	"Direct": [Combos.HIGH_CARD, Combos.PAIR, Combos.TWO_PAIR, Combos.THREE_OF_A_KIND, Combos.FOUR_OF_A_KIND],
	"Intrusion": [Protocols.CHAIN, Protocols.STREAM],
	"Exploitation": [Combos.STRAIGHT, Combos.FLUSH, Combos.FULL_HOUSE],
	"Overload": [Combos.STRAIGHT_FLUSH, Combos.FIVE_OF_A_KIND, Combos.FLUSH_HOUSE, Combos.FLUSH_FIVE],
}
# Ordered like Protocols.SCRIPTS. Patterns are always playable, including hidden ones.
const PATTERNS := [
	"Highest card", "Two matching ranks", "Two different pairs", "Three matching ranks",
	"Five consecutive ranks", "Five cards of one protocol", "Three of one rank and a pair",
	"Four matching ranks", "Five consecutive ranks of one protocol", "Five matching ranks",
	"A Trinity of one protocol", "Five matching ranks of one protocol",
	"Exactly three consecutive ranks", "Exactly four of one protocol, excluding Swarm",
]
const EXAMPLES := [
	"7", "7  7", "7  7  9  9", "7  7  7", "3  4  5  6  7", "2  4  6  8  10   /   Ghost",
	"4  4  4  8  8", "7  7  7  7", "3  4  5  6  7   /   Force", "7  7  7  7  7",
	"4  4  4  8  8   /   Logic", "7  7  7  7  7   /   Cache", "4  5  6", "2  4  6  8   /   Ghost",
]
const CLUES := [
	"Start with one card.", "Find a match.", "Match twice.", "Add another match to a pair.",
	"Extend a Chain to five.", "Extend a Stream to five.", "Combine a triple and a pair.",
	"Take a triple further.", "Keep a Pipeline in one protocol.", "Collect another copy of a rank.",
	"Can a Trinity share a protocol?", "Make every card identical.",
	"Link three neighbors.", "Try four cards sharing a protocol.",
]

const TIPS := {
	"opening": "Select 1–5 cards. Try matching ranks or three consecutive ranks.",
	"first_job": "Six Runs to breach this Server. Each Run plays one Script. Each Run raises Trace. A full Trace bar ends the Job.",
	"runs": "Six Runs to breach this Server. Each Run plays one Script.",
	"trace_intro": "Each Run raises Trace. A full Trace bar ends the Job.",
	"pair": "Try matching ranks. Only scoring cards add Power.",
	"discard": "Discard to redraw without using a Run. It adds 1 Trace.",
	"chain": "Link exactly three consecutive ranks for a Chain.",
	"ice": "Inspect ICE for removal costs. Run to reveal subroutines.",
	"break": "Try a Chain or a scoring Breaker to interrupt an ICE effect.",
	"blocked": "Interrupt stops an ICE effect and its Trace for one Run. Scrape destroys ICE before it fires.",
	"database": "Breach for a card. Excess Power goes to Main.",
	"pulse": "Security hits every target on Run 3. Interrupts only stop ICE.",
	"counter": "Breach the marked Database before Run 3 to cancel Security.",
	"trace": "Trace carries over. Cool it in the market.",
}


var path := ""
var data := ConfigFile.new()
var recognized := {}
var recent := {}
var save_failed := false


func _init(file_path := "") -> void:
	path = file_path
	if not path.is_empty() and FileAccess.file_exists(path):
		if data.load(path) != OK:
			data.clear()
			save_failed = true
			path = "" # Preserve an unreadable file for recovery.


func save() -> void:
	if not path.is_empty():
		save_failed = data.save(path) != OK


func option(key: String) -> bool:
	return data.get_value("options", key, key == "hints")


func toggle(key: String) -> void:
	data.set_value("options", key, not option(key))
	save()


func remember(section: String, key: String) -> void:
	if not data.has_section_key(section, key):
		data.set_value(section, key, true)
		save()


func count(id: int) -> int:
	return int(data.get_value("plays", str(id), 0))


func best(id: int) -> int:
	return int(data.get_value("best", str(id), 0))


## The best secured Payout across sessions. It is a record only and unlocks nothing.
func best_payout() -> int:
	return int(data.get_value("records", "best_payout", 0))


func record_payout(amount: int) -> void:
	if amount > best_payout():
		data.set_value("records", "best_payout", amount)
		save()


func discovered() -> int:
	return seen("plays")


func record(id: int, power: int) -> bool:
	var first := count(id) == 0
	if first:
		recent[id] = true
	data.set_value("plays", str(id), count(id) + 1)
	data.set_value("best", str(id), maxi(best(id), power))
	save()
	return first


static func effect(id: int) -> String:
	if id in [Protocols.CHAIN, Protocols.STREAM]:
		return "Interrupts one ICE effect."
	if id == Combos.HIGH_CARD:
		return "Only the highest card scores."
	if id in [Combos.PAIR, Combos.TWO_PAIR, Combos.THREE_OF_A_KIND, Combos.FOUR_OF_A_KIND]:
		return "Only the matching ranks score."
	return "All five cards score."


func hint_key(job: JobState, node: TargetNode, comp: RunComputation) -> String:
	if not option("hints"):
		return ""
	if job.level.index == 1 and (not data.has_section_key("tips", "runs") or (job.rig and not data.has_section_key("tips", "trace_intro"))):
		return "first_job"
	var candidates: Array[String] = []
	if job.rig and job.trace >= 75:
		candidates.append("trace")
	if Protocols.security_node(job.level) != null:
		candidates.append("counter")
	if Protocols.pulse(job.level):
		candidates.append("pulse")
	if comp != null and not comp.fired.is_empty():
		candidates.append("break" if comp.breaks_available == 0 else "blocked")
	elif node != null and not node.ice.is_empty():
		candidates.append("ice")
	if node != null and not node.is_main:
		candidates.append("database")
	if comp == null:
		if discovered() == 0:
			candidates.append("opening")
		elif count(Protocols.CHAIN) == 0:
			candidates.append("chain")
	elif comp.combo == Combos.HIGH_CARD:
		if count(Combos.PAIR) == 0:
			candidates.append("pair")
		if job.rig and job.level.discards_left > 0 and not comp.cards.any(func(c: CardInstance) -> bool: return c.salvage):
			candidates.append("discard")
	for key in candidates:
		if not data.has_section_key("tips", key):
			return key
	return ""


func observe_protocols(comp: Dictionary) -> void:
	if comp.force_points:
		remember("protocols", "Force")
	if comp.ghost_interrupt:
		remember("protocols", "Ghost")
	if comp.logic_bonus:
		remember("protocols", "Logic")
	if comp.cache_gain:
		remember("protocols", "Cache")


func seen(section: String) -> int:
	return data.get_section_keys(section).size() if data.has_section(section) else 0
