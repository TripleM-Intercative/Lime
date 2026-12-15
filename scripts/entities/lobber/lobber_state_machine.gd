class_name LobberStateMachine
extends StateMachine

var m_current_target: LEntity
var m_lobber: Lobber

@export var debug_label: Label

func _ready() -> void:
	super._ready()
	m_lobber = parent as Lobber
	assert(m_lobber, "LobberStateMachine must be attached to a Lobber")

func _set_initial() -> void:
	super._set_initial()
	evaluate_target()

func _physics_process(delta: float) -> void:
	if m_lobber && !m_lobber.can_move:
		m_lobber._update_move(delta)
	super._physics_process(delta)

func is_hostile(other: LEntity) -> bool:
	if !m_lobber || !is_instance_valid(other) || other == m_lobber:
		return false
	if !(other is LUnit):
		return false
	return other.faction_id != m_lobber.faction_id

func has_valid_target() -> bool:
	if !is_instance_valid(m_current_target) || !m_current_target.is_inside_tree() || !is_hostile(m_current_target):
		m_current_target = null
		if m_lobber:
			m_lobber.m_locked_target = null
		return false
	return true

func set_target(target: LEntity) -> void:
	m_current_target = target
	if m_lobber:
		m_lobber.m_locked_target = target

func clear_target() -> void:
	set_target(null)

func get_desired_combat_state() -> StringName:
	if !m_lobber:
		return &"LobberIdle"

	if !has_valid_target():
		evaluate_target()
		if !has_valid_target():
			return &"LobberIdle"

	var dist: float = m_lobber.get_distance_to_entity(m_current_target)
	if dist > m_lobber.get_lose_target_radius():
		clear_target()
		return &"LobberIdle"

	if dist <= m_lobber.reaction_field_radius:
		return &"LobberBackUp"

	if dist > m_lobber.get_effective_weapon_range():
		return &"LobberApproach"

	return &"LobberLockOn"

func evaluate_target() -> void:
	if !m_lobber:
		return

	if has_valid_target():
		if m_lobber.get_distance_to_entity(m_current_target) > m_lobber.get_lose_target_radius():
			clear_target()
		else:
			return

	var candidate: LUnit = m_find_hostile_in_view(m_lobber.get_logical_cell(), m_lobber.entity_size)
	if candidate:
		set_target(candidate)

func _on_entity_cell_changed(changed: Structs.Entity, _old: Vector2i, new_cell: Vector2i) -> void:
	if !m_lobber:
		return

	if changed.type == m_lobber:
		if has_valid_target():
			var target_cell: Vector2i = m_lobber.get_entity_logical_cell(m_current_target)
			var dist: float = Lobber.calculate_footprint_distance(
				new_cell,
				changed.size,
				target_cell,
				m_current_target.entity_size
			)
			if dist > m_lobber.get_lose_target_radius():
				clear_target()

		if !has_valid_target():
			var candidate: LUnit = m_find_hostile_in_view(new_cell, changed.size)
			if candidate:
				set_target(candidate)

	elif is_hostile(changed.type):
		var dist: float = Lobber.calculate_footprint_distance(
			m_lobber.get_logical_cell(),
			m_lobber.entity_size,
			new_cell,
			changed.size
		)
		if dist <= m_lobber.area_of_view_radius:
			if !has_valid_target():
				set_target(changed.type)
		elif m_current_target == changed.type && dist > m_lobber.get_lose_target_radius():
			clear_target()

func m_find_hostile_in_view(lobber_cell: Vector2i, lobber_size: int) -> LUnit:
	var best_target: LUnit = null
	var best_dist: float = INF

	for entity: Structs.Entity in m_lobber.path_manager.get_registered_entities().values():
		var candidate: LEntity = entity.type
		if !is_hostile(candidate):
			continue
		var dist: float = Lobber.calculate_footprint_distance(
			lobber_cell,
			lobber_size,
			entity.pos,
			entity.size
		)
		if dist <= m_lobber.area_of_view_radius && dist < best_dist:
			best_dist = dist
			best_target = candidate as LUnit

	if !best_target && is_instance_valid(LPlayer.instance) && LPlayer.instance.is_inside_tree() && is_hostile(LPlayer.instance):
		var player_cell: Vector2i = m_lobber.get_entity_logical_cell(LPlayer.instance)
		var dist: float = Lobber.calculate_footprint_distance(
			lobber_cell,
			lobber_size,
			player_cell,
			LPlayer.instance.entity_size
		)
		if dist <= m_lobber.area_of_view_radius:
			best_target = LPlayer.instance

	return best_target

func _on_state_changed(old: State, new: StringName) -> void:
	super._on_state_changed(old, new)
	if debug_label:
		debug_label.text = new
