class_name LobberLockOn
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
	if desired_state != &"LobberLockOn":
		transitioned.emit(self, desired_state)
		return

	var target_dist: float = parent.get_distance_to_entity(m_sm.m_current_target)

	if parent.is_stunned:
		parent.deactivate_all_weapons()
		return

	var player: LPlayer = LPlayer.instance
	if !player:
		return

	if parent.get_active_weapon():
		return

	if player.path_manager.is_entity_near_obstacle(player.path_manager_id, 2):
		parent.set_weapon_active(parent.get_secondary_weapon(), !parent.is_stunned, target_dist)
	else:
		parent.set_weapon_active(parent.get_primary_weapon(), !parent.is_stunned, target_dist)

func _physics_update(_delta: float) -> void:
	pass
