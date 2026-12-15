extends Node

signal hovered_cell_changed(cell: Vector2i)
signal map_changed(map: TileMapLayer)

var current_map: TileMapLayer = null
var hovered_cell: Vector2i = Vector2i.ZERO
var cell_drawer: CellDrawer
var path_manager: PathManager


func register_map(map: TileMapLayer) -> void:
	if current_map == map:
		return
	remove_cell_drawer()
	current_map = map
	cell_drawer = CellDrawer.new()
	current_map.add_child.call_deferred(cell_drawer)
	map_changed.emit(current_map)

func unregister_map(map: TileMapLayer) -> void:
	if current_map == map:
		remove_cell_drawer()
		current_map = null
		hovered_cell = Vector2i.ZERO
		map_changed.emit(null)

func has_map() -> bool:
	return is_instance_valid(current_map)


func _process(_delta: float) -> void:
	if !has_map():
		return
	var cell: Vector2i = current_map.local_to_map(current_map.get_local_mouse_position())
	if cell != hovered_cell:
		hovered_cell = cell
		hovered_cell_changed.emit(cell)


func is_valid_cell(cell: Vector2i) -> bool:
	return has_map() && current_map.get_cell_source_id(cell) != -1

func cell_to_world(cell: Vector2i) -> Vector2:
	return current_map.to_global(current_map.map_to_local(cell))

func world_to_cell(world: Vector2) -> Vector2i:
	return current_map.map_to_local(current_map.to_local(world))

func get_tile_data(cell: Vector2i) -> TileData:
	if has_map():
		return current_map.get_cell_tile_data(cell)
	else:
		return null

func get_hovered_cell() -> Vector2i:
	return hovered_cell

func get_cells_in_range(cell_offsets: Array[Vector2i]) -> Array[Vector2i]:
	var target_cells: Array[Vector2i] = []
	for offset in cell_offsets:
		target_cells.append(hovered_cell + offset)
	return target_cells


func highlight_cells(cells: Array[Vector2i], in_range: bool = true) -> void:
	if cell_drawer:
		cell_drawer.set_target_cells(cells, in_range)

func clear_highlight() -> void:
	var empty: Array[Vector2i] = []
	highlight_cells(empty)

func set_lock_on_target(target: LEntity, in_range: bool = true) -> void:
	if cell_drawer:
		cell_drawer.set_lock_on_target(target, in_range)

func clear_lock_on() -> void:
	set_lock_on_target(null)

func remove_cell_drawer() -> void:
	if cell_drawer:
		cell_drawer.queue_free()
	cell_drawer = null

func get_entities_in_cells(cells: Array[Vector2i]) -> Array[LEntity]:
	var found_entities: Array[LEntity] = []
	for entity: Structs.Entity in path_manager.get_registered_entities().values():
		if !entity.type:
			continue
		if _has_overlapping_cells(entity.pos, entity.type.entity_size, cells):
			found_entities.append(entity.type)
	return found_entities

func get_bordering_cells(center: Vector2i, radius: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(-radius, radius + 1):
		for y: int in range(-radius, radius + 1):
			cells.append(center + Vector2i(x, y))
	return cells

func get_nearest_unit_in_range(center: Vector2i, radius: int, ignore_faction_id: int = -1,) -> LEntity:
	var nearest_entity: LEntity = null
	var nearest_dist: float = INF
	var cells: Array[Vector2i] = get_bordering_cells(center, radius)
	for entity: LEntity in get_entities_in_cells(cells):
		if !entity:
			continue
		if ignore_faction_id != -1 && entity.faction_id == ignore_faction_id:
			continue
		if !(entity is LUnit):
			continue
		var dist: float = entity.current_cell.distance_to(center)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_entity = entity

	return nearest_entity


func _has_overlapping_cells(origin: Vector2i, size: int, cells: Array[Vector2i]) -> bool:
	for x in range(size):
		for y in range(size):
			if cells.has(origin + Vector2i(x, y)):
				return true
	return false


func get_cells_in_radius(
	center_rect: Rect2i,
	max_radius: float,
	min_radius: float = 0.0,
	require_populated: bool = true
) -> Array[Vector2i]:
	var result: Array[Vector2i] = []

	# Calculate the inclusive bottom-right tile of the center footprint
	var rect_start: Vector2i = center_rect.position
	var rect_end: Vector2i = center_rect.position + center_rect.size - Vector2i.ONE

	# Define the outer bounding box to scan
	var max_r_ceil: int = floor(max_radius)
	var scan_min: Vector2i = rect_start - Vector2i(max_r_ceil, max_r_ceil)
	var scan_max: Vector2i = rect_end + Vector2i(max_r_ceil, max_r_ceil)

	# Pre-square the radii to avoid expensive square root calculations in the loop
	var max_r_sq: float = max_radius * max_radius
	var min_r_sq: float = min_radius * min_radius

	for x in range(scan_min.x, scan_max.x + 1):
		for y in range(scan_min.y, scan_max.y + 1):
			var cell := Vector2i(x, y)

			# Skip empty cells early if we only care about existing tiles
			if require_populated and current_map.get_cell_source_id(cell) == -1:
				continue

			# Find the closest tile inside the center_rect to the current cell
			var closest_x: int = clampi(x, rect_start.x, rect_end.x)
			var closest_y: int = clampi(y, rect_start.y, rect_end.y)

			# Calculate squared Euclidean distance from that closest tile
			var dx: float = float(x - closest_x)
			var dy: float = float(y - closest_y)
			var dist_sq: float = dx * dx + dy * dy

			if dist_sq <= max_r_sq and dist_sq >= min_r_sq:
				result.append(cell)

	return result
