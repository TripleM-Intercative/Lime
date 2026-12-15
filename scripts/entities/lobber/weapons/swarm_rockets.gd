class_name SwarmRockets
extends LWeaponComponent

## Seconds before firing to lock in and highlight targeted cells.
@export var telegraph_time: float = 1.0

## Optional explicit CellDrawerEx; falls back to Lobber.m_cell_drawer or an auto-created drawer on the map.
@export var cell_drawer: CellDrawerEx

@export var telegraph_outline_color: Color = Color(1.0, 0.20, 0.20, 0.90)
@export var telegraph_fill_color: Color = Color(1.0, 0.15, 0.15, 0.30)
@export var telegraph_line_width: float = 2.0

## Inner exclusion radius (in tiles) around the gunner's footprint that cannot be hit.
@export var min_range: float = 3.0

## Radius around the hostile target (in tiles) where rocket landing probability is boosted.
@export var player_focus_radius: float = 5.0

## Peak landing weight multiplier at the hostile target's position.
@export var player_weight_multiplier: float = 6.0

## Immediate vicinity radius around allied units on the map where fewer rockets are fired.
@export var enemy_avoid_radius: float = 4.0

## Minimum landing weight factor right next to an allied unit (0.0 = completely excluded, 1.0 = no reduction).
@export_range(0.0, 1.0) var enemy_avoid_weight_factor: float = 0.05

## Random sub-tile landing offset (fraction of half-tile size) so rockets scatter organically.
@export_range(0.0, 0.9) var tile_scatter: float = 0.45

## Weight multiplier applied to a cell once picked during the current burst tick to spread the volley.
@export_range(0.0, 1.0) var same_cell_repeat_factor: float = 0.25

var m_cached_burst_frame: int = -1
var m_burst_cells: Array[Vector2i] = []
var m_burst_weights: PackedFloat64Array = PackedFloat64Array()
var m_total_weight: float = 0.0

var m_is_telegraphing: bool = false
var m_queued_target_cells: Array[Vector2i] = []
var m_highlight_group_id: StringName
var m_owned_drawer: CellDrawerEx

func _init() -> void:
	type = WeaponType.BURST
	m_highlight_group_id = StringName("swarm_rockets_%d" % get_instance_id())

func _exit_tree() -> void:
	m_clear_telegraph()
	if is_instance_valid(m_owned_drawer):
		m_owned_drawer.queue_free()
		m_owned_drawer = null

func activate() -> void:
	if m_active:
		return

	super.activate()
	m_is_telegraphing = false
	m_queued_target_cells.clear()

	if telegraph_time > 0.0:
		m_time_until_next_round = maxf(m_time_until_next_round, telegraph_time)
		if m_time_until_next_round <= telegraph_time:
			m_begin_telegraph()

func deactivate() -> void:
	super.deactivate()
	m_clear_telegraph()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	if !m_active || m_is_telegraphing || telegraph_time <= 0.0:
		return

	if m_time_until_next_round <= telegraph_time:
		m_begin_telegraph()

func _fire() -> void:
	if !projectile || !MapManager.has_map():
		return

	var target_cell: Vector2i
	var has_target_cell: bool = false

	if !m_queued_target_cells.is_empty():
		target_cell = m_queued_target_cells.pop_back()
		has_target_cell = true
	else:
		var physics_frame: int = Engine.get_physics_frames()
		if m_cached_burst_frame != physics_frame:
			m_prepare_burst_distribution()
			m_cached_burst_frame = physics_frame
		if !m_burst_cells.is_empty() && m_total_weight > 0.0:
			target_cell = m_sample_weighted_cell()
			has_target_cell = true

	if !has_target_cell:
		return

	var target_world_pos: Vector2 = MapManager.cell_to_world(target_cell)

	var current_map: TileMapLayer = MapManager.current_map
	if current_map && current_map.tile_set && tile_scatter > 0.0:
		var half_scatter: Vector2 = Vector2(current_map.tile_set.tile_size) * 0.5 * tile_scatter
		target_world_pos += Vector2(
			randf_range(-half_scatter.x, half_scatter.x),
			randf_range(-half_scatter.y, half_scatter.y)
		)

	var instance: Node = projectile.instantiate()
	var rocket := instance as LHomingProjectile
	assert(rocket, "SwarmRockets projectile must be an LHomingProjectile")
	if !rocket:
		instance.queue_free()
		return

	rocket.setup_position(target_world_pos, global_position)
	add_child(rocket)

func m_begin_telegraph() -> void:
	if !MapManager.has_map():
		return

	m_is_telegraphing = true
	m_queued_target_cells.clear()
	m_prepare_burst_distribution()

	if m_burst_cells.is_empty() || m_total_weight <= 0.0:
		return

	var shot_count: int = int(ceil(maxf(m_remaining_cap, 1.0)))
	for _i: int in range(shot_count):
		m_queued_target_cells.append(m_sample_weighted_cell())

	var drawer: CellDrawerEx = m_resolve_cell_drawer()
	if drawer:
		drawer.set_highlight(
			m_highlight_group_id,
			m_queued_target_cells,
			telegraph_outline_color,
			telegraph_line_width,
			telegraph_fill_color
		)

func m_clear_telegraph() -> void:
	m_is_telegraphing = false
	m_queued_target_cells.clear()

	var drawer: CellDrawerEx = m_get_existing_cell_drawer()
	if drawer:
		drawer.remove_highlight(m_highlight_group_id)

func m_get_existing_cell_drawer() -> CellDrawerEx:
	if is_instance_valid(cell_drawer):
		return cell_drawer
	if m_parent is Lobber:
		var lobber := m_parent as Lobber
		if is_instance_valid(lobber.m_cell_drawer):
			return lobber.m_cell_drawer
	if is_instance_valid(m_owned_drawer):
		return m_owned_drawer
	return null

func m_resolve_cell_drawer() -> CellDrawerEx:
	var existing: CellDrawerEx = m_get_existing_cell_drawer()
	if existing:
		return existing

	if MapManager.has_map():
		m_owned_drawer = CellDrawerEx.new()
		m_owned_drawer.name = "SwarmTelegraphDrawer"
		m_owned_drawer.z_index = 50
		MapManager.current_map.add_child(m_owned_drawer)
		m_owned_drawer.target_layer = MapManager.current_map
		return m_owned_drawer

	return null

func m_prepare_burst_distribution() -> void:
	m_burst_cells.clear()
	m_burst_weights.clear()
	m_total_weight = 0.0

	var pm: PathManager = m_get_path_manager()
	var gunner_cell: Vector2i = m_get_gunner_cell(pm)
	var gunner_size: int = m_parent.entity_size if is_instance_valid(m_parent) else 1
	var gunner_rect := Rect2i(gunner_cell, Vector2i(gunner_size, gunner_size))

	var max_r: float = w_range if w_range > 0.0 else 15.0
	var min_r: float = clampf(min_range, 0.5, maxf(0.5, max_r - 1.0))

	var candidate_cells: Array[Vector2i] = MapManager.get_cells_in_radius(gunner_rect, max_r, min_r, true)
	if candidate_cells.is_empty():
		return

	var hostile_target: LEntity = m_resolve_hostile_target(pm)
	var has_hostile_target: bool = is_instance_valid(hostile_target)
	var target_pos: Vector2i = Vector2i.ZERO
	var target_size: int = 1
	if has_hostile_target:
		target_pos = m_get_entity_cell(hostile_target, pm)
		target_size = hostile_target.entity_size

	var allied_units: Array = m_collect_allied_units(pm)

	var focus_r: float = maxf(player_focus_radius, 0.001)
	var bonus_peak: float = maxf(player_weight_multiplier - 1.0, 0.0)
	var avoid_r: float = maxf(enemy_avoid_radius, 0.001)

	for cell: Vector2i in candidate_cells:
		var self_dist: float = m_footprint_distance(cell, 1, gunner_cell, gunner_size)
		if self_dist <= min_r || self_dist > max_r:
			continue

		var weight: float = 1.0

		if has_hostile_target && player_focus_radius > 0.0 && bonus_peak > 0.0:
			var target_dist: float = m_footprint_distance(cell, 1, target_pos, target_size)
			if target_dist <= player_focus_radius:
				var target_t: float = 1.0 - (target_dist / focus_r)
				weight *= 1.0 + bonus_peak * target_t

		if enemy_avoid_radius > 0.0 && enemy_avoid_weight_factor < 1.0 && !allied_units.is_empty():
			var ally_factor: float = 1.0
			for ally_data: Array in allied_units:
				var ally_pos: Vector2i = ally_data[0]
				var ally_size: int = ally_data[1]
				var ally_dist: float = m_footprint_distance(cell, 1, ally_pos, ally_size)
				if ally_dist <= enemy_avoid_radius:
					var avoid_t: float = clampf(ally_dist / avoid_r, 0.0, 1.0)
					var curved_t: float = avoid_t * avoid_t * avoid_t
					ally_factor = minf(ally_factor, lerpf(enemy_avoid_weight_factor, 1.0, curved_t))
			weight *= ally_factor

		if weight > 0.0:
			m_burst_cells.append(cell)
			m_burst_weights.append(weight)
			m_total_weight += weight

func m_sample_weighted_cell() -> Vector2i:
	var roll: float = randf() * m_total_weight
	var accum: float = 0.0
	var chosen_idx: int = m_burst_cells.size() - 1

	for i: int in range(m_burst_weights.size()):
		accum += m_burst_weights[i]
		if roll <= accum:
			chosen_idx = i
			break

	var chosen_cell: Vector2i = m_burst_cells[chosen_idx]

	if same_cell_repeat_factor < 1.0 && m_burst_cells.size() > 1:
		var old_w: float = m_burst_weights[chosen_idx]
		var new_w: float = old_w * same_cell_repeat_factor
		if m_total_weight - (old_w - new_w) > 0.0001:
			m_burst_weights[chosen_idx] = new_w
			m_total_weight -= (old_w - new_w)

	return chosen_cell

func m_get_path_manager() -> PathManager:
	if is_instance_valid(m_parent) && is_instance_valid(m_parent.path_manager):
		return m_parent.path_manager
	return MapManager.path_manager

func m_get_gunner_cell(pm: PathManager) -> Vector2i:
	if is_instance_valid(m_parent):
		return m_get_entity_cell(m_parent, pm)
	var current_map: TileMapLayer = MapManager.current_map
	return current_map.local_to_map(current_map.to_local(global_position))

func m_get_entity_cell(entity: LEntity, pm: PathManager) -> Vector2i:
	if pm:
		var registered: Dictionary[int, Structs.Entity] = pm.get_registered_entities()
		if registered.has(entity.path_manager_id):
			return registered[entity.path_manager_id].pos
	return entity.current_cell

func m_get_gunner_faction() -> int:
	if is_instance_valid(m_parent):
		return m_parent.faction_id
	return 1

func m_is_hostile(other: LEntity) -> bool:
	if !is_instance_valid(other) || other == m_parent || !(other is LUnit):
		return false
	return other.faction_id != m_get_gunner_faction()

func m_resolve_hostile_target(pm: PathManager) -> LEntity:
	if m_parent is LSCUnit:
		var sc_unit := m_parent as LSCUnit
		if is_instance_valid(sc_unit.m_locked_target) && sc_unit.m_locked_target.is_inside_tree() && m_is_hostile(sc_unit.m_locked_target):
			return sc_unit.m_locked_target

	if is_instance_valid(LPlayer.instance) && LPlayer.instance.is_inside_tree() && m_is_hostile(LPlayer.instance):
		return LPlayer.instance

	if pm:
		var gunner_cell: Vector2i = m_get_gunner_cell(pm)
		var gunner_size: int = m_parent.entity_size if is_instance_valid(m_parent) else 1
		var best_target: LEntity = null
		var best_dist: float = INF
		for entity: Structs.Entity in pm.get_registered_entities().values():
			if m_is_hostile(entity.type):
				var dist: float = m_footprint_distance(gunner_cell, gunner_size, entity.pos, entity.size)
				if dist < best_dist:
					best_dist = dist
					best_target = entity.type
		if best_target:
			return best_target

	return null

func m_collect_allied_units(pm: PathManager) -> Array:
	var result: Array = []
	if !pm:
		return result

	var gunner_faction: int = m_get_gunner_faction()
	for entity: Structs.Entity in pm.get_registered_entities().values():
		var other: LEntity = entity.type
		if !is_instance_valid(other) || other == m_parent || !(other is LUnit):
			continue
		if other.faction_id != gunner_faction:
			continue
		result.append([entity.pos, entity.size])

	return result

static func m_footprint_distance(pos_a: Vector2i, size_a: int, pos_b: Vector2i, size_b: int) -> float:
	var a_max: Vector2i = pos_a + Vector2i(size_a - 1, size_a - 1)
	var b_max: Vector2i = pos_b + Vector2i(size_b - 1, size_b - 1)
	var dx: int = maxi(0, maxi(pos_a.x - b_max.x, pos_b.x - a_max.x))
	var dy: int = maxi(0, maxi(pos_a.y - b_max.y, pos_b.y - a_max.y))
	return sqrt(float(dx * dx + dy * dy))
