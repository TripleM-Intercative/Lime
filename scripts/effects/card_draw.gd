@tool
class_name CardDraw
extends CardEffect

@export var draw_amount: int = 0

func _init() -> void:
	card_type = Enums.CardType.Utility

func apply(_target: LEntity) -> void:
	if Deck.instance:
		print("Draw Card")
		Deck.instance.draw_cards(draw_amount)

func get_description() -> String:
	return "Draw %s cards." % [highlight(draw_amount)]
