@tool
class_name BackUp
extends CardEffect

@export var amount: int

func _init() -> void:
	card_type = Enums.CardType.Utility

func apply(_target: LEntity) -> void:
	if Deck.instance:
		Deck.instance.return_cards_from_discard(amount)

func get_description() -> String:
	return "Returns %s cards from the Graveyard." % [highlight(amount)]
