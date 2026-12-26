class_name RunComputation
extends RefCounted
## Everything a committed run determines before Scrape is paid (turn steps 3 to 6).
## Built by RunResolver.compute and shared by the preview and the engine.

var trace_gain := 0
var force_points := 0
var logic_bonus := 0
var ghost_interrupt := false
var full_set_interrupt := false
var cache_gain := 0
## Trace that scoring Ghost cards take off this Run.
var ghost_trace := 0
## Trace from pressing Run on a red zone.
var timing_trace := 0
var pulse := ""
var pulse_loss := 0
var breaks_available := 0
## Interrupts lost because ICE suppressed the cards that granted them.
var breaks_suppressed := 0
## Extra Trace from Hunter ICE.
var hunt := 0
var target_id: int = 0
var cards: Array = []
var combo: int = Combos.HIGH_CARD
var scoring: Array[int] = []
## Base mult after AEGIS-9 Adaptive; base points after DEGRADE.
var base_points: int = 0
var base_mult: int = 1
var points: int = 0
var mult: float = 1.0
var hand_score: int = 0
## Hand Score the same hand would have had with no ICE (basis of the 25% floor).
var unguarded_score: int = 0
var feedback_loss := 0
var floor_applied: bool = false
## One entry per subroutine in firing order: {ice_uid, ice_id, sub, broken}.
var fired: Array[Dictionary] = []
var severed: bool = false
var sever_threshold: int = 0
var siphon: int = 0
var drain: int = 0
var lockout: int = 0
var quarantine_uid: int = -1
var lockpick_discount: int = 0
var payload_creds: int = 0
var extra_data: int = 0
## uids of scoring cards that roll for destruction after the run, with the chance.
## ICE turned off a scoring wild card.
var wild_suppressed: bool = false
## The Script the wild card would have completed, or -1.
var lost_combo: int = -1
var glass_uids: Array[int] = []
var glass_pct: int = 0

## Resolve ICE in order, then the pulse. Keep the nominal totals for settlement,
## but attribute only the resources still available to each source.
func add_siphon(amount: int, available: int) -> int:
	var loss := mini(amount, maxi(0, available - siphon))
	siphon += amount
	return loss


func add_lockout(available: int) -> int:
	lockout += 1
	return int(lockout <= available)


func signature() -> String:
	return "%d|%d|%d|%d|%s" % [combo, hand_score, unguarded_score, 1 if severed else 0, str(fired.size())]


## Running totals from the actual scoring pass. Previews and the no-ICE reference skip capture.
var capture_steps := false
var steps: Array[Dictionary] = []


func checkpoint(source: String, points_now: int, mult_now: float, uid := -1, daemon := &"", suit := -1, lit: Array[int] = []) -> void:
	if not capture_steps:
		return
	steps.append({"source": source, "points": points_now, "mult": mult_now,
		"card_uid": uid, "daemon": daemon, "protocol": suit, "lit": lit})
