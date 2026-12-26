class_name PilotRules
extends RefCounted
## Two-layer vertical slice. Keep stock generation and replays unchanged unless explicitly enabled.

const COMPILER := &"compiler"
const SWITCH := &"switch"
const RELAY := &"relay"
const AUTO := &"auto_sync"
const COOL := 8


static func setup(level: LevelState) -> void:
	# Keep the generator's stable node IDs, but author the first three slots.
	for i in level.databases.size():
		var node := level.databases[i]
		node.category = TargetNode.VISIBLE
		node.node_name = "Database"
		node.tier = 1
		node.defense = LevelTable.defense_of(1, level.target_score)
		node.ice.clear()
		node.marked = false
		node.locked = false
		node.discovered = true
		node.discover_when = ""
		if level.index == 1:
			if i > 0:
				node.category = TargetNode.HIDDEN
				node.discovered = false
				node.discover_when = "first_run" if i == 1 else "damage"
			if i == 1:
				node.kind = COMPILER
				node.node_name = "Compiler"
		elif i == 1:
			node.kind = SWITCH
			node.node_name = "Switch"
			node.marked = true
			node.defense = IceCatalogue.round5(node.defense * Protocols.MARKED_DEFENSE_PCT)
		elif i == 2:
			node.kind = RELAY
			node.node_name = "Relay"
			node.sync_ready = true


static func force_tens(level: LevelState) -> void:
	# Fixed teaching hand, without creating cards or changing deck membership.
	for card in level.draw_pile.duplicate():
		if card.rank == 10:
			level.draw_pile.erase(card)
			level.draw_pile.append(card)


static func compiler_offer(job: JobState) -> Dictionary:
	# Offer indices use deck order, never draw order. Only ordinary cards can be edited.
	var eligible := job.deck.filter(func(c: CardInstance) -> bool:
		return not c.has_effect() and not c.salvage and not job.level.exiled.has(c))
	var options := []
	for dest: CardInstance in eligible:
		for suit in 4:
			if suit != dest.suit:
				options.append({"dest": dest, "rank": dest.rank, "suit": suit, "copy": false})
		var seen := {}
		for source: CardInstance in eligible:
			if source.rank == dest.rank or seen.has(source.entry_id):
				continue
			seen[source.entry_id] = true
			options.append({"dest": dest, "rank": source.rank, "suit": source.suit, "copy": true})
	var offer := Rewards.offer(&"database", options)
	offer.operation = COMPILER
	return offer


static func edit(option: Dictionary) -> void:
	var card: CardInstance = option.dest
	card.rank = option.rank
	card.suit = option.suit
	card.entry_id = StringName(CardInstance.entry_code(card.rank, card.suit))
