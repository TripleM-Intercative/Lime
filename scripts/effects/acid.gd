@tool
class_name Acid
extends CardEffect

@export var acid_amount: int = 0

func _init() -> void:
	card_type = Enums.CardType.Damage

func apply(target: LEntity) -> void:
	if is_instance_valid(target.gameplay_states):
		target.gameplay_states.apply_acid(acid_amount)

func get_description() -> String:
	return "Applies %s acid to target." % highlight(acid_amount)
