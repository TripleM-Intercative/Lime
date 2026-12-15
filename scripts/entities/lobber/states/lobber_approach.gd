class_name LobberApproach
extends State

var m_sm: LobberStateMachine
var parent: Lobber

func _enter() -> void:
	m_sm = get_parent() as LobberStateMachine
	parent = m_sm.m_lobber

func _exit() -> void:
	if parent:
		parent.deactivate_all_weapons()

func _update(_delta: float) -> void:
	var desired_state: StringName = m_sm.get_desired_combat_state()
	if desired_state != &"LobberApproach":
		transitioned.emit(self, desired_state)
		return

	if parent.can_move && !parent.is_stunned:
		var next_cell: Vector2i = parent.calculate_approach_step(m_sm.m_current_target)
		if next_cell != parent.get_logical_cell():
			parent.move_to_cell = next_cell
			parent._start_move()

func _physics_update(_delta: float) -> void:
	pass
