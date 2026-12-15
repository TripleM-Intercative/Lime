class_name LobberPatrol
extends State

var m_sm: LobberStateMachine
var parent: Lobber

var target_patrol_cell: Vector2i
var m_has_patrol_cell: bool = false

func _enter() -> void:
	m_sm = get_parent() as LobberStateMachine
	parent = m_sm.m_lobber
	m_has_patrol_cell = new_patrol_cell()

func _exit() -> void:
	pass

func _update(_delta: float) -> void:
	if m_sm.has_valid_target():
		transitioned.emit(self, m_sm.get_desired_combat_state())
		return

	if !m_has_patrol_cell || target_patrol_cell == parent.get_logical_cell():
		transitioned.emit(self, &"LobberIdle")
		return

	if parent.can_move && !parent.is_stunned:
		var next_cell: Vector2i = parent.path_manager.calculate_path_segment(parent.path_manager_id, target_patrol_cell)
		if next_cell == parent.get_logical_cell():
			transitioned.emit(self, &"LobberIdle")
			return

		parent.move_to_cell = next_cell
		if !parent._start_move():
			transitioned.emit(self, &"LobberIdle")

func _physics_update(_delta: float) -> void:
	pass

func new_patrol_cell() -> bool:
	var cells: Array[Vector2i] = MapManager.get_cells_in_radius(parent.center_rect, 10.0, 2.0)
	var valid_cells: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if parent.path_manager.has_entity_space(parent.path_manager_id, cell):
			valid_cells.append(cell)

	if valid_cells.is_empty():
		return false

	target_patrol_cell = valid_cells[randi() % valid_cells.size()]
	return true
