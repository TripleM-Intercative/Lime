class_name LobberIdle
extends State

@export var idle_time: float = 1.0

var m_sm: LobberStateMachine
var idled_time: float = 0.0

func _enter() -> void:
	m_sm = get_parent() as LobberStateMachine
	idled_time = 0.0

func _exit() -> void:
	pass

func _update(_delta: float) -> void:
	if !m_sm.has_valid_target():
		m_sm.evaluate_target()

	if m_sm.has_valid_target():
		transitioned.emit(self, m_sm.get_desired_combat_state())
		return

	idled_time += _delta
	if idled_time >= idle_time:
		transitioned.emit(self, &"LobberPatrol")

func _physics_update(_delta: float) -> void:
	pass
