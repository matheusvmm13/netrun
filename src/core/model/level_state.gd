class_name LevelState
extends RefCounted

var index: int = 1
var level_name: String = ""
var boss: bool = false
var rule: StringName = &""
var target_score: int = 0
var score: int = 0
var runs_total: int = 4
var runs_left: int = 4
var discards_total: int = 3
var discards_left: int = 3
var hand_size: int = 8
var base_reward: int = 4
var main: TargetNode = null
var databases: Array[TargetNode] = []
var selected_target: int = TargetNode.MAIN_ID

var hand: Array[CardInstance] = []
var draw_pile: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []
var exiled: Array[CardInstance] = []
var salvage: Array[CardInstance] = []

## Combination ids already used this level (AEGIS-9 Adaptive).
var used_combos: Dictionary = {}
var drain_pending: int = 0
var cleared: bool = false
var breaches: int = 0
var next_ice_uid: int = 100

func target(target_id: int) -> TargetNode:
	if target_id == TargetNode.MAIN_ID:
		return main
	for d in databases:
		if d.uid == target_id and not d.consumed and d.discovered:
			return d
	return null

func live_databases() -> Array[TargetNode]:
	var out: Array[TargetNode] = []
	for d in databases:
		if not d.consumed and d.discovered:
			out.append(d)
	return out

## Next offline Database in generation order, or null.
func next_undiscovered() -> TargetNode:
	for d in databases:
		if not d.discovered and not d.consumed:
			return d
	return null

func find_play_card(card_uid: int) -> CardInstance:
	for c in hand:
		if c.uid == card_uid:
			return c
	for c in salvage:
		if c.uid == card_uid:
			return c
	return null
