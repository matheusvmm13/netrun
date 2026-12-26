class_name ScorePlayback
extends RefCounted
## Pure presentation of committed events, including any later Scrape settlement.
## The resolver stays authoritative. Hiding the product is a presentation rule.

const RunnerTerminal = preload("res://src/ui/components/runner_terminal.gd")

## The signal meter's words, by TerminalTarget.signal_tier.
const STRENGTH_WORDS := ["Awaiting input", "Weak", "Steady", "Close", "Strong", "Overload"]
const STRENGTH_NOTES := ["", "Below 25% of what the target needs.", "At least 25% of what the target needs.",
	"At least 60% of what the target needs.", "Reaches the target before ICE.", "At least 150% of what the target needs."]


static func subtotal(step: Dictionary) -> String:
	return "%d × %s" % [step.points, str(step.mult)]


static func mult_text(mult: float) -> String:
	return str(int(round(mult))) if is_equal_approx(mult, roundf(mult)) else "%.2f" % mult


static func running_pair(step: Dictionary) -> String:
	return "Points %d    Mult %s" % [int(step.points), mult_text(float(step.mult))]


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


static func multiply_sources() -> PackedStringArray:
	var names := PackedStringArray(["Glass Cannon"] + TimingRules.NAMES.values())
	for daemon_id in DaemonCatalogue.ids():
		var def: Dictionary = DaemonCatalogue.def(daemon_id)
		if def.get("hook", &"") in [&"x_mult", &"x_mult_if_upgraded"]:
			names.append(str(def.name))
	return names


static func is_multiply_step(previous: Dictionary, step: Dictionary) -> bool:
	if previous.is_empty():
		return false
	if is_equal_approx(float(step.mult), float(previous.mult)):
		return false
	return str(step.source) in multiply_sources()


static func operator_beat(previous: Dictionary, step: Dictionary) -> Dictionary:
	var source := str(step.source)
	if previous.is_empty():
		return {
			"kind": &"base",
			"operator": "BASE",
			"source": source,
			"running": running_pair(step),
			"loud": false,
		}
	if is_multiply_step(previous, step):
		var factor := float(step.mult) / maxf(float(previous.mult), 0.001)
		return {
			"kind": &"multiply",
			"operator": "×%s" % mult_text(factor),
			"source": source,
			"running": running_pair(step),
			"loud": true,
		}
	if float(step.mult) != float(previous.mult):
		var diff: float = float(step.mult) - float(previous.mult)
		var sign := "+" if diff > 0.0 else ""
		return {
			"kind": &"add_mult",
			"operator": "%s%s Mult" % [sign, mult_text(diff)],
			"source": source,
			"running": running_pair(step),
			"loud": false,
		}
	if int(step.points) != int(previous.points):
		return {
			"kind": &"add_points",
			"operator": "%+d Points" % (int(step.points) - int(previous.points)),
			"source": source,
			"running": running_pair(step),
			"loud": false,
		}
	return {
		"kind": &"none",
		"operator": "No change",
		"source": source,
		"running": running_pair(step),
		"loud": false,
	}


## One beat per step that changed something. The last multiplier waits for a short silence.
static func cascade_beats(steps: Array) -> Array:
	var beats: Array = []
	var previous := {}
	var last_multiply := -1
	for step in steps:
		var beat := operator_beat(previous, step)
		previous = step
		if beat.kind == &"none":
			continue
		if str(step.source).begins_with("ICE · "):
			beat.kind = &"ice"
		if beat.kind == &"multiply":
			last_multiply = beats.size()
		beat["points"] = int(step.points)
		beat["mult"] = float(step.mult)
		beat["card_uid"] = int(step.get("card_uid", -1))
		beat["daemon"] = step.get("daemon", &"")
		beat["protocol"] = int(step.get("protocol", -1))
		beat["hush"] = false
		beats.append(beat)
	if last_multiply >= 0:
		beats[last_multiply].hush = true
	return beats


## Why the Power is not simply Points times Mult, as one more beat. Empty when it is.
static func power_note(scored: Dictionary) -> Dictionary:
	if bool(scored.get("floor_applied", false)):
		return {"kind": &"ice", "operator": "Minimum Power"}
	if int(scored.get("feedback_loss", 0)) > 0:
		return {"kind": &"ice", "operator": "-%d Power" % scored.feedback_loss}
	return {}


static func has_multiply(steps: Array) -> bool:
	var previous := {}
	for step in steps:
		if is_multiply_step(previous, step):
			return true
		previous = step
	return false


static func is_ordinary(steps: Array, ice_tax: bool, hand_score: int, remaining: int, severed: bool) -> bool:
	if severed or ice_tax or has_multiply(steps):
		return false
	return hand_score * 100 < maxi(remaining, 1) * 25


## Seconds of the sequence outside the beats: the commit, the crash into Power, the shot and the Trace tick.
const COMMIT := 0.12
const CRASH := 0.14
const SHOT := 0.12
const TRACE := 0.2
const HUSH := 0.26
const MULTIPLY := 0.36
## Longest build-up before the last multiplier, by slam tier. Longer lists of beats play faster.
const BEAT_BUDGET: Array[float] = [1.0, 1.1, 1.25, 1.4]
const ORDINARY_BUDGET := 0.7


static func beat_seconds(kind: StringName) -> float:
	match kind:
		&"base":
			return 0.24
		&"ice":
			return 0.34
		&"multiply":
			return MULTIPLY
	return 0.2


## Seconds for each beat, without the silence before the last multiplier.
static func beat_plan(beats: Array, tier: int, ordinary: bool) -> Array[float]:
	var total := 0.0
	for beat in beats:
		if not beat.hush:
			total += beat_seconds(beat.kind)
	var budget := ORDINARY_BUDGET if ordinary else BEAT_BUDGET[tier]
	var pace := minf(1.0, budget / maxf(total, 0.01))
	var plan: Array[float] = []
	for beat in beats:
		plan.append(beat_seconds(beat.kind) * (1.0 if beat.hush else pace))
	return plan


## Terminal clock ticks per second while the Power flies into the Breach bar.
static func transfer_speed(intensity: float) -> float:
	return 100.0 if intensity < 0.25 else (84.0 if intensity < 1.0 else 58.0)


## The whole sequence at normal speed, from RUN to the Trace tick.
static func sequence_seconds(beats: Array, power: int, ordinary: bool, intensity: float) -> float:
	var tier := slam_tier(power)
	var total := COMMIT + CRASH + SHOT + TRACE + slam_seconds(ordinary, intensity, tier)
	for seconds in beat_plan(beats, tier, ordinary):
		total += seconds
	if beats.any(func(beat: Dictionary) -> bool: return beat.hush):
		total += HUSH
	return total + RunnerTerminal.TRANSFER_TICKS / transfer_speed(intensity)


static func slam_seconds(ordinary: bool, intensity: float, tier := 0) -> float:
	if ordinary and tier == 0:
		return 0.22
	return 0.34 + 0.28 * clampf(intensity, 0.0, 1.5) + count_seconds(tier)


## Power that earns a bigger moment, whatever the target is.
const SLAM_STEPS: Array[int] = [500, 1000, 2000]


static func slam_tier(power: int) -> int:
	return SLAM_STEPS.filter(func(step: int) -> bool: return power >= step).size()


static func count_seconds(tier: int) -> float:
	return 0.2 * tier


## A big hand that beats every earlier hand of the Job.
static func is_new_best(power: int, best: int) -> bool:
	return best > 0 and power > best and slam_tier(power) > 0


static func hit_intensity(gain: int, remaining: int) -> float:
	return clampf(float(gain) / float(maxi(remaining, 1)), 0.0, 1.5)


static func ice_name(ice: IceInstance) -> String:
	if ice.ice_name != "":
		return ice.ice_name
	if ice.ice_id != &"" and IceCatalogue.DEFS.has(ice.ice_id):
		return str(IceCatalogue.def(ice.ice_id).name)
	return "ICE"


static func known_threats(node: TargetNode, ice_decoded: bool, security_line: String) -> PackedStringArray:
	var lines := PackedStringArray()
	if node != null:
		for ice in node.ice:
			var label := ice_name(ice)
			if ice_decoded:
				lines.append("%s    /    decoded" % label)
			else:
				lines.append("%s    /    unread" % label)
	if not security_line.is_empty() and not security_line.begins_with("Hidden Databases"):
		lines.append(security_line.replace("\n", "    /    "))
	return lines


static func read_uncertain(node: TargetNode, ice_decoded: bool, comp: RunComputation) -> String:
	if node != null and not node.ice.is_empty() and not ice_decoded:
		return "ICE unread. Strength is uncertain."
	if ice_decoded and comp != null:
		for routine in comp.fired:
			if bool(routine.get("broken", false)):
				continue
			var sid: StringName = routine.get("sub", &"")
			if sid == &"SEVER":
				return "Cut depends on the slam. Strength is uncertain."
			if sid in [&"SHRED", &"SCRAMBLE", &"SUIT_LOCK", &"PURGE", &"DEGRADE", &"THROTTLE", &"FEEDBACK"]:
				continue
		if comp.glass_uids.size() > 0:
			return "A scoring card may break after the slam."
	if comp != null and comp.glass_uids.size() > 0:
		return "A scoring card may break after the slam."
	return ""


static func strength_word(tier: int) -> String:
	return STRENGTH_WORDS[clampi(tier, 0, STRENGTH_WORDS.size() - 1)]


## Why a Run adds Trace, such as "Server +7  ·  Sentry +4  ·  Tarpit interrupted".
static func trace_note(parts: Array, unread := false) -> String:
	var words := PackedStringArray()
	for part: Dictionary in parts:
		words.append("%s interrupted" % part.source if part.interrupted else "%s %+d" % [part.source, part.amount])
	if unread:
		words.append("ICE unread")
	return "  ·  ".join(words)


static func precommit_lines(script_name: String, threats: PackedStringArray, trace_cost: int,
		uncertain: String, trace_reason := "") -> PackedStringArray:
	var lines := PackedStringArray()
	if not script_name.is_empty():
		lines.append(script_name.to_upper())
	for threat in threats:
		lines.append(threat)
	if trace_cost > 0:
		lines.append("Trace cost   +%d" % trace_cost)
		if not trace_reason.is_empty():
			lines.append(trace_reason)
	if not uncertain.is_empty():
		lines.append(uncertain)
	return lines


## The protocols of the selected cards in one line under them, from ProtocolPower.outlook: the strongest one with what
## one more card adds, then the second one when it fits.
static func protocol_line(outlook: Array[Dictionary]) -> String:
	if outlook.is_empty():
		return ""
	var parts := PackedStringArray()
	var row := outlook[0]
	if not str(row.effect).is_empty():
		parts.append(_protocol_part(row.suit, row.count, row.effect))
	if int(row.next) > 0:
		parts.append(_protocol_part(row.suit, row.next, row.next_effect) if parts.is_empty() else str(row.next_effect).to_upper())
		parts[-1] = "[color=%s]1 MORE:[/color] " % TooltipContent.hex(DemoPalette.TERMINAL_MUTED) + parts[-1]
	if outlook.size() > 1 and parts.size() == 1 and not str(outlook[1].effect).is_empty():
		parts.append(_protocol_part(outlook[1].suit, outlook[1].count, outlook[1].effect))
	return "     ".join(parts)


## Why selected cards of one protocol do nothing yet.
static func idle_line(suit: int) -> String:
	return "[color=%s]%s[/color] COUNTS ONLY FOR CARDS THAT SCORE" % [TooltipContent.hex(ProtocolFace.bright_inks[suit]), str(Protocols.NAMES[suit]).to_upper()]


static func _protocol_part(suit: int, count: int, effect: String) -> String:
	return "[color=%s]%s x%d[/color] %s" % [TooltipContent.hex(ProtocolFace.bright_inks[suit]), str(Protocols.NAMES[suit]).to_upper(), count, effect.to_upper()]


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
				if int(data.get("lost_combo", -1)) >= 0:
					lines.append("ICE suppressed Chameleon   /   %s became %s" % [
						Protocols.SCRIPTS[data.lost_combo], Protocols.SCRIPTS[data.combo]])
				if int(data.get("breaks_suppressed", 0)) > 0:
					lines.append("ICE suppressed %d %s" % [data.breaks_suppressed,
						"Interrupt" if data.breaks_suppressed == 1 else "Interrupts"])
				for step in data.steps:
					var beat := operator_beat(previous, step)
					if str(step.source).begins_with("ICE · "):
						lines.append("%s    /    %s    /    %s" % [step.source, beat.operator, beat.running])
					else:
						lines.append("%s    %s    /    %s" % [step.source, beat.operator, beat.running])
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
			&"SecurityCancelled":
				lines.append("Security cancelled    /    %s" % data.alert)
			&"BreachFailed":
				lines.append("Defended    /    Defense %d    /    %d Power short    /    Main +0" % [data.defense, data.defense - data.net])
			&"TraceChanged":
				lines.append("Trace +%d    /    %d of 100" % [data.amount, data.trace])
				if not data.get("parts", []).is_empty():
					lines.append(trace_note(data.parts))
	return lines


static func outcome_lines(summary: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	var servers := int(summary.get("servers_cleared", 0))
	if bool(summary.get("job_lost", false)):
		var reason := str(summary.get("lose_reason", ""))
		if reason == "trace":
			lines.append("Traced. Trace reached 100.")
		elif reason == "runs":
			lines.append("Out of Runs. The Server is still standing.")
		else:
			lines.append("The Job ended.")
		lines.append("Servers breached  %d / 4" % servers)
		lines.append("Payout lost")
	elif bool(summary.get("extracted", false)):
		lines.append("Payout secured")
		lines.append("Servers breached  %d / 4" % servers)
	elif bool(summary.get("job_won", false)):
		lines.append("Central Vault breached")
		lines.append("Servers breached  %d / 4" % servers)
		lines.append("Payout secured")
	elif bool(summary.get("cleared", false)):
		lines.append("Servers breached  %d / 4" % servers)
		lines.append("Payout unsecured")
	return lines
