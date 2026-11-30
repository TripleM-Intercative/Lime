class_name LootScene
extends CanvasLayer

const CARD_VISUAL_SCENE: PackedScene = preload("res://scenes/ui/basecard.tscn")
const INACTIVE_GREY: Color = Color(0.122, 0.122, 0.122, 1.0)

const RARITY_TO_LOOT_AMOUNT: Dictionary[Enums.Rarity, int] = {
	Enums.Rarity.Common: 2,
	Enums.Rarity.Rare: 3,
	Enums.Rarity.Epic: 4,
	Enums.Rarity.Legendary: 5,
}

@onready var vbox_container: VBoxContainer = $CenterContainer/VBoxContainer
@onready var cards_container: HBoxContainer = $CenterContainer/VBoxContainer/CardsContainer
@onready var reroll_button: Button = $CenterContainer/VBoxContainer/RerollButton
@onready var deck: Deck = $"../CanvasLayer/Control/PlayerDeck"

var loot_table: LootTable = LootTable.new()
var cached_card_visuals: Array[CardVisual]
var rerolls_left: int
var card_amount: int

func _init() -> void:
	self.hide()

func _ready() -> void:
	cards_container.offset_transform_enabled = true
	cards_container.offset_transform_visual_only = false
	cards_container.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	
	var max_cards: int = RARITY_TO_LOOT_AMOUNT.values().max()
	for i in range(max_cards):
		cached_card_visuals.append(create_card_visual())
		cached_card_visuals[i].hide()
	
	_update_card_scales()
	get_viewport().size_changed.connect(_update_card_scales)
	reroll_button.pressed.connect(roll_for_loot)
	
	DebugMenu.add_button("Loot Cards", open_loot, self)

func open_loot() -> void:
	self.show()
	reset_loot_scene()
	reroll_button.show()
	card_amount = roll_card_amount()
	rerolls_left = card_amount
	roll_for_loot()

func roll_card_amount() -> int:
	return RARITY_TO_LOOT_AMOUNT.get(loot_table.roll_base_rarity(), 0)

func roll_for_loot() -> void:
	rerolls_left -= 1
	var used_names: Dictionary[String, bool] = {}
	for i in range(cached_card_visuals.size()):
		if i >= card_amount:
			cached_card_visuals[i].hide()
		elif i <= rerolls_left:
			var pulled_card: BaseCardRes = _pull_unique_card(used_names)
			if pulled_card != null:
				cached_card_visuals[i].init_card_visual(pulled_card)
				cached_card_visuals[i].show()
			else:
				cached_card_visuals[i].hide()
		else:
			cached_card_visuals[i].set_color_tint(INACTIVE_GREY)
			cached_card_visuals[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	if rerolls_left <= 0:
		reroll_button.hide()

func _pull_unique_card(used_names: Dictionary[String, bool]) -> BaseCardRes:
	for _attempt in range(20):
		var card: BaseCardRes = loot_table.pull_card()
		if card == null:
			continue
		if !used_names.has(card.card_name):
			used_names[card.card_name] = true
			return card
	return null

func _on_visual_gui_input(event: InputEvent, card: CardVisual) -> void:
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
		add_card_to_deck(card.card_res)
		self.hide()

func _on_visual_mouse_entered(card: CardVisual) -> void:
	card.scale_card(Vector2(1.1, 1.1), 0.1)

func _on_visual_mouse_exited(card: CardVisual) -> void:
	card.scale_card(Vector2(1.0, 1.0), 0.1)

func create_card_visual() -> CardVisual:
	var new_card_visual: CardVisual = CARD_VISUAL_SCENE.instantiate() as CardVisual
	new_card_visual.offset_transform_enabled = true
	new_card_visual.offset_transform_visual_only = false
	new_card_visual.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	cards_container.add_child(new_card_visual)
	
	new_card_visual.on_card_gui_input.connect(_on_visual_gui_input)
	new_card_visual.on_card_mouse_entered.connect(_on_visual_mouse_entered)
	new_card_visual.on_card_mouse_exited.connect(_on_visual_mouse_exited)
	
	return new_card_visual

func _update_card_scales() -> void:
	if cached_card_visuals.is_empty():
		return
	
	var max_cards: int = RARITY_TO_LOOT_AMOUNT.values().max()
	var card_size: Vector2 = cached_card_visuals[0].custom_minimum_size
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var separation: float = cards_container.get_theme_constant("separation")
	var vbox_separation: float = vbox_container.get_theme_constant("separation")
	
	var total_unscaled_width: float = max_cards * card_size.x + (max_cards - 1) * separation
	var available_width: float = viewport_size.x - separation * 2.0
	var available_height: float = viewport_size.y - reroll_button.custom_minimum_size.y - vbox_separation - separation * 2.0
	if available_width <= 0.0 or available_height <= 0.0:
		return
	
	var scale_x: float = available_width / total_unscaled_width
	var scale_y: float = available_height / card_size.y
	var card_scale: float = minf(minf(scale_x, scale_y), 1.0)
	cards_container.offset_transform_scale = Vector2.ONE * card_scale

func add_card_to_deck(new_card: BaseCardRes) -> void:
	if !deck:
		return
	deck.add_new_card(new_card)
	deck.deck_animator.anim_move_to_deck_pos(deck.draw_deck_img)

func reset_loot_scene():
	for visual in cached_card_visuals:
		visual.set_color_tint(Color(1,1,1,1))
		visual.mouse_filter = Control.MOUSE_FILTER_STOP
