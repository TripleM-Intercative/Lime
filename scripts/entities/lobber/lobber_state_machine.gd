class_name LobberStateMachine
extends StateMachine

var m_current_target: LEntity

func _on_entity_cell_changed(_type: Structs.Entity, _old: Vector2i, _new: Vector2i) -> void:
	if _type.type is LPlayer:

		if parent.path_manager.is_entity_in_range(parent.path_manager_id, _type.type, parent.area_of_view_radius):
			if !m_current_target:
				m_current_target = _type.type
		else:
			m_current_target = null

	elif _type.type is Lobber:
		#var units = lobber.path_manager.entities_of_type(LPlayer)
		pass

	pass
