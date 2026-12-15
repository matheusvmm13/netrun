class_name CardPiles
extends RefCounted
## Draw, discard and reshuffle rules (GDD 4.1).

## Draws up to n cards into the hand; reshuffles the discard pile when the draw pile runs dry.
static func draw(job: JobState, level: LevelState, n: int) -> Array[CardInstance]:
	var drawn: Array[CardInstance] = []
	for i in n:
		if level.draw_pile.is_empty():
			if level.discard_pile.is_empty():
				break
			var pile: Array = level.discard_pile.duplicate()
			level.discard_pile.clear()
			job.rng.shuffle(&"shuffle", pile)
			for c in pile:
				level.draw_pile.append(c)
		var card: CardInstance = level.draw_pile.pop_back()
		level.hand.append(card)
		drawn.append(card)
	return drawn

static func start_level(job: JobState, level: LevelState) -> void:
	var pile: Array = job.deck.duplicate()
	job.rng.shuffle(&"shuffle", pile)
	level.draw_pile.clear()
	for c in pile:
		level.draw_pile.append(c)
	level.hand.clear()
	level.discard_pile.clear()
	level.exiled.clear()
	level.salvage.clear()
