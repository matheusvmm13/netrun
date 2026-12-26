class_name TimingBoard
extends RefCounted
## The zones of one timing game. The four games look different, and all of them are a marker that travels
## from 0 to 1 over a row of zones, again and again.

## Seconds for one pass.
const PASS := {TimingRules.RING: 1.8, TimingRules.PACKETS: 2.4, TimingRules.PULSE: 1.9, TimingRules.FADE: 1.6}
## Seconds a zone is under the marker, at normal speed.
const SECONDS := {TimingRules.GOLD: 0.1, TimingRules.GREEN: 0.18, TimingRules.RED: 0.15}
const GREENS := 2
## A press just off a gold or green zone still counts, because a player reacts to what the screen showed a moment ago.
const GRACE := 0.025
## Logic slows the marker down.
const SLOW := 1.35

var game: StringName
## {"from", "to", "kind"} in order, between 0 and 1.
var zones: Array[Dictionary] = []


func _init(which: StringName, reds: int, rng: RandomNumberGenerator) -> void:
	game = which
	var kinds: Array[StringName] = [TimingRules.GOLD]
	for i in GREENS:
		kinds.append(TimingRules.GREEN)
	for i in reds:
		kinds.append(TimingRules.RED)
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = swap
	var cell := 1.0 / kinds.size()
	for i in kinds.size():
		var width: float = SECONDS[kinds[i]] / PASS[game]
		var from := cell * i + rng.randf_range(0.0, cell - width)
		zones.append({"from": from, "to": from + width, "kind": kinds[i]})


## Passes the marker makes in a second.
func rate(pace: float, slow: bool) -> float:
	return pace / (PASS[game] * (SLOW if slow else 1.0))


## Where the marker is after some passes. The weak signal swings back and forth and the others start over.
func position_at(passes: float) -> float:
	var part := fposmod(passes, 1.0)
	return 1.0 - part if game == TimingRules.FADE and posmod(floori(passes), 2) == 1 else part


func at_position(spot: float) -> StringName:
	for zone in zones:
		if spot >= zone.from and spot <= zone.to:
			return zone.kind
	return TimingRules.NONE


func press(passes: float) -> StringName:
	var grace: float = GRACE / PASS[game]
	for late: float in [0.0, grace, -grace]:
		var hit := at_position(position_at(passes - late))
		if hit in [TimingRules.GOLD, TimingRules.GREEN]:
			return hit
	return at_position(position_at(passes))
