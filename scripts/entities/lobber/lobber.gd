class_name Lobber
extends LSCUnit

@export var m_cell_drawer: CellDrawerEx
@export var m_primary_weapon: LWeaponComponent
@export var m_secondary_weapon: LWeaponComponent

var center_rect: Rect2i

var m_active_weapon: LWeaponComponent

func _ready() -> void:
	if !path_manager:
		path_manager = MapManager.path_manager
	entity_size = 2
	super._ready()

	path_manager_id = path_manager.register_entity(self, current_cell, entity_size, true)
	cell_changed.connect(_on_cell_changed)
	center_rect = Rect2i(current_cell, Vector2i(entity_size, entity_size))
	m_update_debug_highlights()

func get_primary_weapon() -> LWeaponComponent:
	if is_instance_valid(m_primary_weapon):
		return m_primary_weapon
	if !weapons.is_empty():
		return weapons[0]
	return null

func get_secondary_weapon() -> LWeaponComponent:
	if is_instance_valid(m_secondary_weapon):
		return m_secondary_weapon
	if weapons.size() > 1:
		return weapons[1]
	return null

func get_active_weapon() -> LWeaponComponent:
	if is_instance_valid(m_active_weapon):
		return m_active_weapon
	return null

func get_weapon_range() -> float:
	var weapon: LWeaponComponent = get_active_weapon()
	if weapon:
		return weapon.w_range
	return get_primary_weapon().w_range

func get_effective_weapon_range() -> float:
	var l_range: float = get_weapon_range()
	return maxf((l_range * 1.5) / 2.0, reaction_field_radius + 1.0)

func get_lose_target_radius() -> float:
	return maxf(area_of_view_radius, reaction_field_radius + 2.0)

func deactivate_all_weapons() -> void:
	m_active_weapon = null
	for weapon in weapons:
		weapon.deactivate()

func set_weapon_active(weapon: LWeaponComponent, active: bool, target_distance: float = -1.0) -> void:
	if !is_instance_valid(weapon):
		return

	var in_range: bool = target_distance < 0.0 || weapon.w_range <= 0.0 || target_distance <= weapon.w_range
	var should_be_active: bool = active && in_range

	if !should_be_active:
		if weapon.m_active:
			weapon.deactivate()
		if m_active_weapon == weapon:
			m_active_weapon = null
		return

	for other_weapon in weapons:
		if other_weapon != weapon && other_weapon.m_active:
			other_weapon.deactivate()

	m_active_weapon = weapon
	if !weapon.m_active:
		weapon.out_of_ammo.connect(
			func():
				m_active_weapon = null
		)
		weapon.activate()

func get_logical_cell() -> Vector2i:
	return get_entity_logical_cell(self)

func get_entity_logical_cell(entity: LEntity) -> Vector2i:
	if !is_instance_valid(entity):
		return Vector2i.ZERO
	var registered: Dictionary[int, Structs.Entity] = path_manager.get_registered_entities()
	if registered.has(entity.path_manager_id):
		return registered[entity.path_manager_id].pos
	return entity.current_cell

static func calculate_footprint_distance(pos_a: Vector2i, size_a: int, pos_b: Vector2i, size_b: int) -> float:
	var a_max: Vector2i = pos_a + Vector2i(size_a - 1, size_a - 1)
	var b_max: Vector2i = pos_b + Vector2i(size_b - 1, size_b - 1)
	var dx: int = maxi(0, maxi(pos_a.x - b_max.x, pos_b.x - a_max.x))
	var dy: int = maxi(0, maxi(pos_a.y - b_max.y, pos_b.y - a_max.y))
	return sqrt(float(dx * dx + dy * dy))

func get_distance_to_entity(other: LEntity) -> float:
	if !is_instance_valid(other):
		return INF
	return calculate_footprint_distance(
		get_logical_cell(),
		entity_size,
		get_entity_logical_cell(other),
		other.entity_size
	)

func calculate_approach_step(target: LEntity) -> Vector2i:
	var my_pos: Vector2i = get_logical_cell()
	if path_manager_id <= 0 || !is_instance_valid(target):
		return my_pos

	var target_pos: Vector2i = get_entity_logical_cell(target)
	var target_size: int = target.entity_size
	var min_range: float = reaction_field_radius
	var max_range: float = get_effective_weapon_range()
	var current_dist: float = calculate_footprint_distance(my_pos, entity_size, target_pos, target_size)

	if current_dist <= max_range:
		return my_pos

	var half_self: Vector2 = Vector2(entity_size - 1, entity_size - 1) * 0.5
	var my_center: Vector2 = Vector2(my_pos) + half_self
	var target_center: Vector2 = Vector2(target_pos) + Vector2(target_size - 1, target_size - 1) * 0.5
	var radial: Vector2 = my_center - target_center

	if radial.length_squared() > 0.0001:
		var dir: Vector2 = radial.normalized()
		var try_distances: Array[float] = [
			maxf(min_range + 1.0, max_range - 0.5),
			maxf(min_range + 0.5, max_range - 1.5)
		]
		for d_try: float in try_distances:
			var approx_center: Vector2 = target_center + dir * (d_try + half_self.x)
			var cand: Vector2i = Vector2i((approx_center - half_self).round())
			var cand_dist: float = calculate_footprint_distance(cand, entity_size, target_pos, target_size)
			if cand != my_pos && cand_dist > min_range && cand_dist <= max_range && path_manager.has_entity_space(path_manager_id, cand):
				var path: Array[Vector2i] = path_manager.calculate_path(path_manager_id, cand)
				if path.size() > 1 && path[-1] == cand && path_manager.has_entity_space(path_manager_id, path[1]):
					if calculate_footprint_distance(path[1], entity_size, target_pos, target_size) > min_range:
						return path[1]

	var r_int: int = int(floor(max_range))
	var scan_min: Vector2i = target_pos - Vector2i(r_int + entity_size - 1, r_int + entity_size - 1)
	var scan_max: Vector2i = target_pos + Vector2i(target_size - 1 + r_int, target_size - 1 + r_int)
	var candidates: Array = []

	for x: int in range(scan_min.x, scan_max.x + 1):
		for y: int in range(scan_min.y, scan_max.y + 1):
			var cand := Vector2i(x, y)
			if cand == my_pos:
				continue
			var d: float = calculate_footprint_distance(cand, entity_size, target_pos, target_size)
			if d <= min_range || d > max_range:
				continue
			if !path_manager.has_entity_space(path_manager_id, cand):
				continue
			var score: float = float(my_pos.distance_squared_to(cand)) + (max_range - d) * 2.0
			candidates.append([score, cand])

	candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

	var failed_seeds: Array[Vector2i] = []
	var checks: int = 0
	for entry: Array in candidates:
		if checks >= 16:
			break
		var cand: Vector2i = entry[1]
		if m_is_near_any(cand, failed_seeds, 3):
			continue
		checks += 1
		var path: Array[Vector2i] = path_manager.calculate_path(path_manager_id, cand)
		if path.size() > 1 && path[-1] == cand && path_manager.has_entity_space(path_manager_id, path[1]):
			if calculate_footprint_distance(path[1], entity_size, target_pos, target_size) > min_range:
				return path[1]
		else:
			failed_seeds.append(cand)

	var fallback: Vector2i = path_manager.calculate_path_segment(path_manager_id, target_pos)
	if fallback != my_pos && path_manager.has_entity_space(path_manager_id, fallback):
		if calculate_footprint_distance(fallback, entity_size, target_pos, target_size) > min_range:
			return fallback

	return my_pos

func calculate_backup_step(target: LEntity) -> Vector2i:
	var my_pos: Vector2i = get_logical_cell()
	if path_manager_id <= 0 || !is_instance_valid(target):
		return my_pos

	var target_pos: Vector2i = get_entity_logical_cell(target)
	var target_size: int = target.entity_size
	var min_safe_dist: float = reaction_field_radius
	var current_dist: float = calculate_footprint_distance(my_pos, entity_size, target_pos, target_size)

	if current_dist > min_safe_dist:
		return my_pos

	var max_backup_dist: float = maxf(get_effective_weapon_range(), min_safe_dist + 3.0)
	var half_self: Vector2 = Vector2(entity_size - 1, entity_size - 1) * 0.5
	var my_center: Vector2 = Vector2(my_pos) + half_self
	var target_center: Vector2 = Vector2(target_pos) + Vector2(target_size - 1, target_size - 1) * 0.5
	var away_vec: Vector2 = my_center - target_center
	var away_dir: Vector2 = away_vec.normalized() if away_vec.length_squared() > 0.0001 else Vector2.RIGHT

	var try_distances: Array[float] = [
		minf(max_backup_dist, min_safe_dist + 1.5),
		minf(max_backup_dist, min_safe_dist + 2.5)
	]
	for d_try: float in try_distances:
		var approx_center: Vector2 = target_center + away_dir * (d_try + half_self.x)
		var cand: Vector2i = Vector2i((approx_center - half_self).round())
		var cand_dist: float = calculate_footprint_distance(cand, entity_size, target_pos, target_size)
		if cand != my_pos && cand_dist > min_safe_dist && cand_dist <= max_backup_dist && path_manager.has_entity_space(path_manager_id, cand):
			var path: Array[Vector2i] = path_manager.calculate_path(path_manager_id, cand)
			if m_is_valid_backup_path(path, cand, target_pos, target_size, current_dist):
				return path[1]

	var r_int: int = int(floor(max_backup_dist))
	var scan_min: Vector2i = target_pos - Vector2i(r_int + entity_size - 1, r_int + entity_size - 1)
	var scan_max: Vector2i = target_pos + Vector2i(target_size - 1 + r_int, target_size - 1 + r_int)
	var candidates: Array = []

	for x: int in range(scan_min.x, scan_max.x + 1):
		for y: int in range(scan_min.y, scan_max.y + 1):
			var cand := Vector2i(x, y)
			if cand == my_pos:
				continue
			var d: float = calculate_footprint_distance(cand, entity_size, target_pos, target_size)
			if d <= min_safe_dist || d > max_backup_dist:
				continue
			if !path_manager.has_entity_space(path_manager_id, cand):
				continue
			var cand_center: Vector2 = Vector2(cand) + half_self
			var alignment: float = (cand_center - target_center).normalized().dot(away_dir)
			var score: float = float(my_pos.distance_squared_to(cand)) + (1.0 - alignment) * 40.0 + (d - min_safe_dist) * 4.0
			candidates.append([score, cand])

	candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

	var failed_seeds: Array[Vector2i] = []
	var checks: int = 0
	for entry: Array in candidates:
		if checks >= 16:
			break
		var cand: Vector2i = entry[1]
		if m_is_near_any(cand, failed_seeds, 3):
			continue
		checks += 1
		var path: Array[Vector2i] = path_manager.calculate_path(path_manager_id, cand)
		if m_is_valid_backup_path(path, cand, target_pos, target_size, current_dist):
			return path[1]
		else:
			failed_seeds.append(cand)

	var best_neighbor: Vector2i = my_pos
	var best_dist: float = current_dist
	for move_dir: Vector2i in PathManager.FOUR_DIRECTIONS:
		var neighbor: Vector2i = my_pos + move_dir
		if !path_manager.has_entity_space(path_manager_id, neighbor):
			continue
		var neighbor_dist: float = calculate_footprint_distance(neighbor, entity_size, target_pos, target_size)
		if neighbor_dist > best_dist:
			best_dist = neighbor_dist
			best_neighbor = neighbor

	return best_neighbor

func m_is_valid_backup_path(path: Array[Vector2i], goal: Vector2i, target_pos: Vector2i, target_size: int, current_dist: float) -> bool:
	if path.size() <= 1 || path[-1] != goal:
		return false

	var min_pass_dist: float = maxf(1.0, current_dist - 2.5)
	for i: int in range(1, path.size()):
		var cell: Vector2i = path[i]
		if !path_manager.has_entity_space(path_manager_id, cell):
			return false
		if calculate_footprint_distance(cell, entity_size, target_pos, target_size) < min_pass_dist:
			return false

	return true

func m_is_near_any(cell: Vector2i, seeds: Array[Vector2i], manhattan_radius: int) -> bool:
	for seed_cell: Vector2i in seeds:
		var diff: Vector2i = (cell - seed_cell).abs()
		if diff.x + diff.y <= manhattan_radius:
			return true
	return false

func _on_cell_changed(_old: Vector2i, new: Vector2i) -> void:
	center_rect = Rect2i(new, Vector2i(entity_size, entity_size))
	m_update_debug_highlights()

func m_update_debug_highlights() -> void:
	if !m_cell_drawer:
		return

	var aov_cells: Array[Vector2i] = MapManager.get_cells_in_radius(center_rect, area_of_view_radius)
	m_cell_drawer.set_highlight(&"lobber_view", aov_cells, Color(0.97, 0.98, 0.99, 0.50), 2.0, Color(0.97, 0.98, 0.99, 0.10))

	var weapon_range: float = get_weapon_range()
	if weapon_range > 0.0:
		var wr_cells: Array[Vector2i] = MapManager.get_cells_in_radius(center_rect, weapon_range)
		m_cell_drawer.set_highlight(&"lobber_weapon_range", wr_cells, Color(0.24, 0.82, 0.98, 0.50), 2.0, Color(0.24, 0.82, 0.98, 0.14))

	var rfr_cells: Array[Vector2i] = MapManager.get_cells_in_radius(center_rect, reaction_field_radius)
	m_cell_drawer.set_highlight(&"lobber_reactin", rfr_cells, Color(0.98, 0.57, 0.24, 0.50), 2.0, Color(0.98, 0.57, 0.24, 0.22))
