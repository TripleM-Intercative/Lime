extends Control

class_name CardBase

const CARD_VISUAL_SCENE: PackedScene = preload("res://scenes/ui/basecard.tscn")
const VIEWPORT_ACTIVATION_MARGIN: float = 0.7
const LOCK_ON_SEARCH_RADIUS: int = 2

signal card_used(card: CardBase)
signal returned_card_to_hand(card: CardBase)

var card_data: BaseCardRes
var card_visual: CardVisual

var base_z_index: int
var is_held: bool = false
var can_activate: bool = false
var is_lock_on: bool = false
var target_cells: Array[Vector2i]

var gamble_active: bool = false
var weapon: LWeaponComponent
var target_entity: LEntity
var target_cell: Vector2i

func _init() -> void:
	card_visual = CARD_VISUAL_SCENE.instantiate() as CardVisual
	card_visual.offset_transform_enabled = true
	card_visual.offset_transform_visual_only = false
	add_child(card_visual)
	size = card_visual.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	card_visual.on_card_gui_input.connect(_on_visual_gui_input)
	card_visual.on_card_mouse_entered.connect(_on_visual_mouse_entered)
	card_visual.on_card_mouse_exited.connect(_on_visual_mouse_exited)
	card_visual.follow_mouse_changed.connect(_on_follow_mouse_changed)

func _ready() -> void:
	if card_data:
		init_card()
	if card_data.range_type == Enums.RangeType.SingelTarget:
		target_cells.clear()
		target_cells.append(Vector2i.ZERO)
	for effect in card_data.effects:
		effect.init_effect(self)
	if card_data.weapon:
		weapon = card_data.weapon.new()

func _process(_delta: float) -> void:
	if card_visual.is_clicked:
		var in_activation_zone: bool = is_in_activation_range()
		if in_activation_zone != can_activate:
			can_activate = in_activation_zone
			card_visual.set_activation_preview(can_activate)
			
			set_player_weapon(weapon)
	if is_held:
		if can_activate:
			if is_lock_on:
				MapManager.clear_highlight()
				target_entity = get_nearest_target_in_range()
				MapManager.set_lock_on_target(target_entity, is_in_range())
			else:
				MapManager.clear_lock_on()
				MapManager.highlight_cells(MapManager.get_cells_in_range(target_cells), is_in_range())
		else:
			target_entity = null
			MapManager.clear_highlight()
			MapManager.clear_lock_on()

func init_card() -> void:
	card_visual.init_card_visual(card_data)
	target_cells = card_data.target_cells
	base_z_index = self.z_index

func _on_visual_mouse_entered(_card: CardVisual) -> void:
	card_visual.hover_enter()
	self.z_index = 999

func _on_visual_mouse_exited(_card: CardVisual) -> void:
	card_visual.hover_exit()
	self.z_index = base_z_index

func _on_follow_mouse_changed(is_following: bool, _card: CardVisual) -> void:
	if !is_following:
		can_activate = false

func _on_visual_gui_input(event: InputEvent, _card: CardVisual) -> void:
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
		is_held = true
		card_visual.start_follow_mouse()
	
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && !event.pressed:
		if can_activate && card_visual.is_clicked && is_in_range() && (!is_lock_on || target_entity):
			is_held = false
			use_card()
			if !card_data.is_orbital:
				fire_projectile()
			target_entity = null
		else:
			return_to_hand()
	
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_RIGHT && event.pressed:
		if card_visual.is_clicked:
			return_to_hand()

func return_to_hand() -> void:
	if !is_held:
		return
	is_held = false
	target_entity = null
	MapManager.clear_highlight()
	MapManager.clear_lock_on()
	card_visual.return_to_origin()
	self.z_index = base_z_index
	set_player_weapon(null)
	returned_card_to_hand.emit(self)

func set_player_weapon(new_weapon: LWeaponComponent):
	if weapon && LPlayer.instance:
		LPlayer.instance.set_activ_weapon(new_weapon)


func is_in_activation_range() -> bool:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var activation_line: float = viewport_size.y * VIEWPORT_ACTIVATION_MARGIN
	return get_viewport().get_mouse_position().y < activation_line

func use_card() -> void:
	var targets: Array[LEntity] = []
	var cells: Array[Vector2i] = MapManager.get_cells_in_range(target_cells)
	targets = MapManager.get_entities_in_cells(cells)
	MapManager.clear_highlight()
	MapManager.clear_lock_on()
	if !gamble_active:
		apply_card_effects(targets)
	else:
		if Utils.chance(0.5):
			apply_card_effects(targets)
			apply_card_effects(targets)
			print("luckie you")
		else:
			print("no luck")
	
	card_used.emit(self)

func fire_projectile():
	var on_hit_payload: LEffectsPayload = LEffectsPayload.new()
	for effect in card_data.effects:
		if effect.on_hit:
			on_hit_payload.effects.append(effect)
	#weapon.projectile.payloads.append(on_hit_payload)
	weapon.activate()

func reset_card() -> void:
	is_held = false
	target_entity = null
	MapManager.clear_lock_on()
	card_visual.reset_visual()

func apply_card_effects(targets: Array[LEntity]) -> void:
	for target: LEntity in targets:
		for effect: CardEffect in card_data.effects:
			if !effect.on_hit:
				effect.apply(target)

func is_in_range() -> bool:
	if !LPlayer.instance || !card_data:
		return false
	var player_pos: Vector2i = LPlayer.instance.current_cell
	var target_pos: Vector2i = MapManager.hovered_cell
	if is_lock_on:
		if !target_entity:
			return false
		target_pos = target_entity.current_cell
	var dis: float = player_pos.distance_to(target_pos)
	return dis <= float(card_data.card_range)

func get_lock_on_cells(center: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(-LOCK_ON_SEARCH_RADIUS, LOCK_ON_SEARCH_RADIUS + 1):
		for y: int in range(-LOCK_ON_SEARCH_RADIUS, LOCK_ON_SEARCH_RADIUS + 1):
			cells.append(center + Vector2i(x, y))
	return cells

func get_nearest_target_in_range() -> LEntity:
	if !LPlayer.instance:
		return null
	var nearest_entity: LEntity = null
	var nearest_dist: float = INF
	var hovered_cell: Vector2i = MapManager.get_hovered_cell()
	var cells: Array[Vector2i] = get_lock_on_cells(hovered_cell)
	for entity: LEntity in MapManager.get_entities_in_cells(cells):
		if !is_instance_valid(entity) || entity.faction_id == LPlayer.instance.faction_id || !(entity is LUnit):
			continue
		var dist: float = entity.current_cell.distance_to(hovered_cell)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_entity = entity
	
	return nearest_entity
