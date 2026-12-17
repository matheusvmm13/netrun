@tool
class_name DrawDock
extends Control
## Japan Ramen terminal pile lines: draw and discard counts in the bottom-left well.

@onready var _deck: Label = $Deck/Count
@onready var _discard: Label = $Discard/Count
@onready var _deck_label: Label = $Deck/Caption
@onready var _discard_label: Label = $Discard/Caption


func _ready() -> void:
	_deck_label.text = "DRAW PILE"
	_discard_label.text = "DISCARD PILE"


func set_counts(deck: int, discard: int) -> void:
	_deck.text = "[ %d ]" % deck
	_discard.text = "[ %d ]" % discard
