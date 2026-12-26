class_name TimingBoard
extends RefCounted
## One round of a timing game: where the zones are and where the marker is at any moment. The four games look
## different, and all of them are a marker that travels from 0 to 1 over a row of zones.

## Seconds for one pass, and how many passes the player gets.
const PASS := {TimingRules.SWEEP: 1.1, TimingRules.RING: 1.5, TimingRules.PACKETS: 2.6, TimingRules.PULSE: 1.3}
const PASSES := {TimingRules.SWEEP: 3, TimingRules.RING: 2, TimingRules.PACKETS: 1, TimingRules.PULSE: 2}
## Seconds a zone is under the marker, at normal speed.
const GREEN_SECONDS := 0.17
const GOLD_SECONDS := 0.075
const GRACE := 0.025
## Logic slows the marker down.
const SLOW := 1.35
## The marker crosses this much before the first zone, so a pass never opens on one.
const LEAD := 0.16

var game: StringName
## {"from", "to", "gold"} in order, between 0 and 1.
var zones: Array[Dictionary] = []
var pass_seconds := 1.0


## Bigger hands leave more openings.
static func greens(scoring_cards: int) -> int:
	return clampi((scoring_cards + 1) / 2, 1, 3)


func _init(kind: StringName, scoring_cards: int, slow: bool, rng: RandomNumberGenerator) -> void:
	game = kind
	pass_seconds = PASS[kind] * (SLOW if slow else 1.0)
	var count := greens(scoring_cards) + 1
	var gold_at := rng.randi_range(0, count - 1)
	var cell := (1.0 - LEAD) / count
	for i in count:
		var gold := i == gold_at
		var width: float = (GOLD_SECONDS if gold else GREEN_SECONDS) / PASS[kind]
		var from := LEAD + cell * i + rng.randf_range(0.0, cell - width)
		zones.append({"from": from, "to": from + width, "gold": gold})


func seconds() -> float:
	return pass_seconds * PASSES[game]


func position_at(time: float) -> float:
	var passes := time / pass_seconds
	var part := fposmod(passes, 1.0)
	return 1.0 - part if game == TimingRules.SWEEP and int(passes) % 2 == 1 else part


func at_position(spot: float) -> StringName:
	for zone in zones:
		if spot >= zone.from and spot <= zone.to:
			return TimingRules.GOLD if zone.gold else TimingRules.GREEN
	return TimingRules.MISS


## A tap just off the edge of a zone still counts, because a player reacts to what the screen showed a moment ago.
func tap(time: float) -> StringName:
	for late: float in [0.0, GRACE, -GRACE]:
		var hit := at_position(position_at(maxf(0.0, time - late)))
		if hit != TimingRules.MISS:
			return hit
	return TimingRules.MISS
