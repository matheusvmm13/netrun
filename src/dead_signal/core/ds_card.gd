class_name DsCard
extends RefCounted
## Helpers over the shared CardInstance. An upgraded card carries the &"boost" effect.


static func make_deck() -> Array[CardInstance]:
	var deck: Array[CardInstance] = []
	var uid := 1
	for suit in 4:
		for rank in range(2, 15):
			deck.append(CardInstance.make(uid, rank, suit))
			uid += 1
	return deck


static func boosted(c: CardInstance) -> bool:
	return c.effect_id == &"boost"


static func rank_text(rank: int) -> String:
	return CardInstance.RANK_LETTERS[rank].replace("T", "10")


static func name_of(c: CardInstance) -> String:
	const SUITS: Array[String] = ["Spades", "Hearts", "Diamonds", "Clubs"]
	return "%s of %s%s" % [rank_text(c.rank), SUITS[c.suit], " +" if boosted(c) else ""]


static func copy_of(c: CardInstance, uid: int) -> CardInstance:
	return CardInstance.make(uid, c.rank, c.suit, c.effect_id)
