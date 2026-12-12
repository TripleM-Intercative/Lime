class_name BaseCardRes
extends Resource

@export var rarity: Enums.Rarity = Enums.Rarity.Common
@export var card_name: String = ""
@export var card_image: Texture2D = null
@export var heat_cost: Enums.HeatCost = Enums.HeatCost.NoCost
@export var heat_cost_amount: int = 0
@export var exhausted_on_use: bool = false
@export var is_orbital: bool = false
@export var weapon: Script = null
@export var target_cells: Array[Vector2i] = []
@export var range_type: Enums.RangeType = Enums.RangeType.AOE
@export var card_range: int = 0
@export var effects: Array[CardEffect] = []
