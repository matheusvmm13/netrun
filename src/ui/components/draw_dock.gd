@tool
class_name DrawDock
extends Control
## Lower-left Open Board dock: draw pile and discard pile with both counts visible even at zero.

@onready var _deck: Label = $Deck/Count
@onready var _discard: Label = $Discard/Count


func set_counts(deck: int, discard: int) -> void:
	_deck.text = str(deck)
	_discard.text = str(discard)
