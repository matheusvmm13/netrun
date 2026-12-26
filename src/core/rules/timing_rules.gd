class_name TimingRules
extends RefCounted
## The timing game before a Run fires. A hit adds a little Power and a miss adds Trace, so the hand still decides.
## The screen plays the game and sends its result with the Run command, so replays need no timing.

const NONE := &"none"
const GREEN := &"green"
const GOLD := &"gold"
const MISS := &"miss"
const RESULTS: Array[StringName] = [NONE, GREEN, GOLD, MISS]

const SWEEP := &"sweep"
const RING := &"ring"
const PACKETS := &"packets"
const PULSE := &"pulse"

const NAMES := {GREEN: "Clean hit", GOLD: "Gold hit"}
static var GREEN_PCT := 5
static var GOLD_PCT := 15
## Gold bonus while Force is running.
static var FORCE_GOLD_PCT := 25
static var MISS_TRACE := 1


static func active(job: JobState) -> bool:
	return ProtocolPower.active(job) and job.rig


## Matching ranks lock a ring, sequences catch packets, one protocol tunes a pulse, and a Ping swings a pendulum.
static func game_for(combo: int) -> StringName:
	match BuildFit.family_of(combo):
		BuildFit.MATCHING:
			return RING
		BuildFit.SEQUENCE:
			return PACKETS
		BuildFit.PROTOCOL:
			return PULSE
	return SWEEP


static func running(job: JobState, comp: RunComputation, suit: int) -> bool:
	return ProtocolPower.counts(job, comp.cards, comp.scoring)[suit] >= ProtocolPower.FROM


static func bonus_pct(job: JobState, comp: RunComputation, result: StringName) -> int:
	match result:
		GREEN:
			return GREEN_PCT
		GOLD:
			return FORCE_GOLD_PCT if running(job, comp, CardInstance.SPADES) else GOLD_PCT
	return 0


## Applies the result to a computed Run that has not been settled yet.
static func apply(job: JobState, comp: RunComputation, result: StringName) -> void:
	if result == MISS:
		# A miss is a small setback. It never ends the Job on its own.
		if not running(job, comp, CardInstance.HEARTS) and job.trace + comp.trace_gain + MISS_TRACE < RigRules.LIMIT:
			comp.trace_gain += MISS_TRACE
			comp.timing_trace = MISS_TRACE
		return
	var pct := bonus_pct(job, comp, result)
	if pct == 0 or comp.severed:
		return
	comp.hand_score = comp.hand_score * (100 + pct) / 100
	comp.mult = comp.mult * (100 + pct) / 100.0
	comp.checkpoint(NAMES[result], comp.points, comp.mult)
	if result == GOLD and running(job, comp, CardInstance.CLUBS):
		comp.cache_gain += 1
