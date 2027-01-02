class_name DsEncounter
extends RefCounted
## One breach in progress. DsRun owns the transitions.

var kind: StringName
var node := -1
var origin := -1
var label := ""
var target := 0
var score := 0
var carried := 0
var hands := 0
var discards := 0
var vuln := -1
var draw: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var used_combos: Array = []
var hands_played := 0

# Protocol Combat
var bandwidth := 0
var max_bandwidth := 0
var registers := 4
var hand_size := 0
var modifier: StringName = &""
var blacklist: Array = []
var discard_pile: Array[CardInstance] = []


func refill() -> void:
	while hand.size() < DsBalance.HAND_SIZE and not draw.is_empty():
		hand.append(draw.pop_back())


## Cards of the hand in hand order, whatever order they were clicked in.
func pick(uids: Array) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for c in hand:
		if uids.has(c.uid):
			out.append(c)
	return out
