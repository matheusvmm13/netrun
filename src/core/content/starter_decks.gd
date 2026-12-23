class_name StarterDecks
extends RefCounted
## Starter decks (GDD 4.7): lists of catalogue entry ids. target_pct scales the level target table (100 = as written).

static var DECKS: Dictionary = {
	&"standard_issue": {
		"name": "Standard Issue", "unlock": 0, "creds": 4, "target_pct": 100,
		# 18 ordinary cards. Ranks: 2x1, 3x2, 4x1, 5x3, 6x1, 7x2, 8x2, 9x1, 10x3, Jx2.
		# Force 5 7 10 J; Ghost 3 5 8 10; Logic 3 4 6 8 10; Cache 2 5 7 9 J.
		"cards": ["5S", "7S", "TS", "JS", "3H", "5H", "8H", "TH", "3D", "4D", "6D", "8D", "TD", "2C", "5C", "7C", "9C", "JC"],
	},
	&"monochrome": {
		"name": "Monochrome", "unlock": 60, "creds": 4, "target_pct": 175,
		"cards": ["3S", "4S", "5S", "6S", "7S", "8S", "9S", "TS", "3D", "4D", "5D", "6D", "7D", "8D", "9D", "TD"],
	},
	&"courier": {
		"name": "Courier", "unlock": 100, "creds": 10, "target_pct": 155,
		"cards": ["7S", "9S", "JS", "6H", "8H", "TH", "6D", "9D", "QD", "5C", "8C", "TC", "KC", "bonus_packet", "surge_chip"],
	},
}
