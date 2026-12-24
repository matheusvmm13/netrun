class_name DeckOps
extends RefCounted
## Phase 5a spike: Patch and Overwrite. Off unless a Job is created with "deck_ops", which only debug builds offer.
## Both change a card in place, so its uid, its pile and the deck size stay the same.

const NEVER_PATCHED: Array[StringName] = [&"glass_cannon", &"chameleon"]
const STREAM := &"deck_ops"


static func active(job: JobState) -> bool:
	return job.deck_ops and Rewards.active(job)


## Visible: two Patches or one card to add. Encrypted: the usual Daemon, or one of two Overwrites.
static func database(job: JobState, target: TargetNode, normal: Dictionary) -> Dictionary:
	var options: Array = []
	match target.category:
		TargetNode.ENCRYPTED:
			options = normal.options + _draw(job, _specials(job), 2).map(
				func(id: StringName) -> Dictionary: return {"overwrite": id})
		TargetNode.HIDDEN:
			return normal
		_:
			var patches := _specials(job).filter(func(id: StringName) -> bool:
				return not NEVER_PATCHED.has(CardCatalogue.entry(id).effect))
			options = _draw(job, patches, 2).map(func(id: StringName) -> Dictionary:
				return {"patch": CardCatalogue.entry(id).effect})
			options.append(normal.options[0])
	return Rewards.offer(normal.source, options)


static func needs_card(option: Dictionary) -> bool:
	return option.has("patch") or option.has("overwrite")


## Patch takes ordinary cards only. Overwrite takes any card except a copy of the new one.
static func can_change(option: Dictionary, card: CardInstance) -> bool:
	if option.has("patch"):
		return not card.has_effect()
	return option.has("overwrite") and card.entry_id != option.overwrite


static func find(job: JobState, uid: int) -> CardInstance:
	for card in job.deck:
		if card.uid == uid:
			return card
	return null


static func change(option: Dictionary, card: CardInstance) -> void:
	if option.has("patch"):
		card.effect_id = option.patch
		return
	var entry := CardCatalogue.entry(option.overwrite)
	card.rank = int(entry.rank)
	card.suit = int(entry.suit)
	card.effect_id = entry.effect
	card.entry_id = option.overwrite


## The card as it would be after the change. The deck is not touched.
static func preview(option: Dictionary, card: CardInstance) -> CardInstance:
	var copy := CardInstance.make(card.uid, card.rank, card.suit, card.effect_id, card.entry_id)
	change(option, copy)
	return copy


static func _specials(job: JobState) -> Array:
	return CardCatalogue.special_ids().filter(func(id: StringName) -> bool: return job.unlocked_cards.has(id))


static func _draw(job: JobState, pool: Array, count: int) -> Array:
	var left := pool.duplicate()
	var out: Array = []
	while out.size() < count and not left.is_empty():
		out.append(left.pop_at(job.rng.randi_range(STREAM, 0, left.size() - 1)))
	return out
