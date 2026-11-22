## A Unit is everything movable
class_name LUnit
extends LEntity

@export var movement_duration: float = 0.5

@export var reaction_field_radius: float
@export var area_of_view_radius: float

var movement_timer: float = 0.0
var can_move: bool = true

var m_in_range_units: Array[Structs.Entity]

func _start_move() -> bool:
	if !path_manager.update_pos(path_manager_id, move_to_cell):
		return false

	can_move = false
	movement_timer = 0.0

	return true

func _update_move(delta: float) -> void:
	movement_timer += delta / movement_duration

	if movement_timer < 1.0:
		position = move_from_pos.lerp(move_to_pos, movement_timer)

		return

	cell_changed.emit(move_from_cell, move_to_cell)

	var overflow: float = movement_timer - 1.0

	position = move_to_pos
	move_from_cell = move_to_cell
	can_move = true
	movement_timer = 0.0

	if _eligible_to_move():
		movement_timer = minf(overflow, 1.0)
		can_move = false
		position = move_from_pos.lerp(move_to_pos, movement_timer)

func _eligible_to_move() -> bool:
	return false

func _entered_view_distance(_entity: Structs.Entity, _cell: Vector2i):
	pass

func _entered_reaction_field(_entity: Structs.Entity, _cell: Vector2i):
	pass

func _left_view_distance(_entity: Structs.Entity, _cell: Vector2i):
	pass

func _left_reaction_field(_entity: Structs.Entity, _cell: Vector2i):
	pass

func _entity_cell_changed(_entity: Structs.Entity, _old: Vector2i, _new: Vector2i) -> void:
	super._entity_cell_changed(_entity, _old, _new)

	if _entity.type is LUnit && _entity != self:
		var distance: int = path_manager.get_entity_distance(path_manager_id, _entity.type.path_manager_id)
		m_check_in_view_radius(_entity, distance, _new)

func m_check_in_view_radius(entity: Structs.Entity, distance: int, new_cell: Vector2i):
	if distance <= area_of_view_radius:
		if !m_in_range_units.has(entity):
			_entered_view_distance(entity, new_cell)
			m_in_range_units.append(entity)

	elif m_in_range_units.has(entity):
		_left_view_distance(entity, new_cell)
		m_in_range_units.erase(entity)

func m_check_in_raction_radius(entity: Structs.Entity, distance: int, new_cell: Vector2i):
	if distance <= reaction_field_radius:
		_entered_reaction_field(entity, new_cell)
	else:
		_left_reaction_field(entity, new_cell)
