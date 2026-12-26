class_name TimingRules
extends RefCounted
## The timing of a Run. A marker moves on the target, and pressing Run stops it. Each kind of target has its own game.
## Gold and green multiply the hand, red adds Trace, and anywhere else is a normal hand.
## The screen reads the marker and sends the result with the Run command, so replays need no timing.

const NONE := &"none"
const GREEN := &"green"
const GOLD := &"gold"
const RED := &"red"
const RESULTS: Array[StringName] = [NONE, GREEN, GOLD, RED]

const RING := &"ring"
const PACKETS := &"packets"
const PULSE := &"pulse"
const FADE := &"fade"

const NAMES := {&"auto_sync": "Auto SYNC", GREEN: "Green timing", GOLD: "Gold timing"}
static var GREEN_PCT := 10
static var GOLD_PCT := 25
static var RED_TRACE := 2


static func active(job: JobState) -> bool:
	return ProtocolPower.active(job) and job.rig


## Main is a lock, an open Database streams packets, an Encrypted one is tuned, and a Hidden one is a weak signal.
static func game_for(target: TargetNode) -> StringName:
	if target.is_main:
		return RING
	match target.category:
		TargetNode.ENCRYPTED:
			return PULSE
		TargetNode.HIDDEN:
			return FADE
	return PACKETS


## Each ICE on the target adds a red zone, up to three in all.
static func reds(target: TargetNode) -> int:
	return clampi(1 + target.ice.size(), 1, 3)


## The Main lock turns faster on each Server. The Database that runs Security is faster too.
static func pace(level: LevelState, target: TargetNode) -> float:
	if target.is_main:
		return 1.0 + 0.08 * (level.index - 1)
	return 1.25 if target.marked else 1.0


## Logic slows the marker down and Ghost takes the Trace out of red zones.
static func running(job: JobState, comp: RunComputation, suit: int) -> bool:
	return ProtocolPower.counts(job, comp.cards, comp.scoring)[suit] >= ProtocolPower.FROM


static func bonus_pct(result: StringName) -> int:
	return {GREEN: GREEN_PCT, GOLD: GOLD_PCT}.get(result, 0)


## Applies the result to a computed Run that has not been settled yet.
static func apply(job: JobState, comp: RunComputation, result: StringName) -> void:
	if result == RED:
		# Bad timing is a setback. It never ends the Job on its own.
		var room := RigRules.LIMIT - 1 - job.trace - comp.trace_gain
		if not running(job, comp, CardInstance.HEARTS) and room > 0:
			comp.timing_trace = mini(RED_TRACE, room)
			comp.trace_gain += comp.timing_trace
		return
	var pct := bonus_pct(result)
	if job.pilot:
		pct = int({GOLD: 20, GREEN: 10, PilotRules.AUTO: 5}.get(result, 0))
	if pct == 0 or comp.severed:
		return
	comp.hand_score = comp.hand_score * (100 + pct) / 100
	comp.mult = comp.mult * (100 + pct) / 100.0
	comp.checkpoint(NAMES[result], comp.points, comp.mult)
