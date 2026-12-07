## Lime State Controlled Unit
class_name LSCUnit
extends LUnit

var m_locked_target: LEntity
var m_clearance: int

var m_sm: StateMachine

func _ready() -> void:
	super._ready()

	for child in get_children():
		if child is StateMachine:
			m_sm = child

	assert(m_sm, "State controlled unit has no StateMachine attached")

func lock_on(target: LEntity, clearance: int) -> void:
	if !target || clearance <= 0:
		return

	m_locked_target = target
	m_clearance = clearance

	target.cell_changed.connect(_hold_in_clearance)

func evaluate_target():
	var near_entities = path_manager.get_entities_in_radius(path_manager_id, area_of_view_radius)
	var target: LEntity
	for entity in near_entities:
		var unit_type: LUnit = entity.type
		if unit_type is LUnit:
			if unit_type.faction_id == faction_id:
				target = unit_type

	lock_on(target, m_clearance)

func overwrite_faction(new: int, duration: float = -1):
	var original_faction: int = faction_id
	faction_id = new
	if duration:
		get_tree().create_timer(duration).timeout.connect(
			func ():
				faction_id = original_faction
		)

func _hold_in_clearance(old: Vector2i, new: Vector2i) -> void:
	pass

func _overwrite_locked_target(new: LEntity, duration: float = -1):
	m_locked_target = new
	get_tree().create_timer(1.5).timeout.connect(evaluate_target)
	pass
