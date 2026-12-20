class_name LProjectile
extends LProp

signal impact
signal kill_hit(projectile: LProjectile, target)

@export var payloads: Array[LPayload]
@export var collide_on_overlap: bool = true
@export var area_of_impact: int = 0

var m_gunner: LEntity

var m_tracking_entity: bool = false
var m_has_target_pos: bool = false
var prev_target_pos: Vector2 = Vector2.ZERO
var target: LEntity
var m_target_pos: Vector2 = Vector2.ZERO

var m_parent_weapon: LWeaponComponent

func _enter_tree() -> void:
	var par = get_parent()
	while (true):
		if par is LEntity:
			m_gunner = par
			break
		else:
			par = par.get_parent()

func _on_collide(_other: Area2D) -> void:
	if !collide_on_overlap:
		return

	var collided: Node = _other.get_parent()
	if m_gunner == collided:
		return # Projectiles should not be able to hit the gunman

	if collided is LEntity:
		collided.submit_payload(payloads)
		impact.emit()
		queue_free()

func _on_impact() -> void:
	var impact_cells: Array[Vector2i] = MapManager.get_bordering_cells(MapManager.world_to_cell(m_target_pos), area_of_impact)
	for entity: LEntity in MapManager.get_entities_in_cells(impact_cells):
		entity.submit_payload(payloads)
		if entity.is_queued_for_deletion():
			kill_hit.emit(self, m_target_pos)
	impact.emit()
	queue_free()

func setup_e(_weapon: LWeaponComponent, _target: LEntity = null) -> void:
	m_parent_weapon = _weapon
	target = _target
	m_tracking_entity = is_instance_valid(_target)
	m_has_target_pos = false
	if m_tracking_entity:
		prev_target_pos = target.global_position

func setup_p(_weapon: LWeaponComponent, _target_pos: Vector2) -> void:
	m_parent_weapon = _weapon
	target = null
	m_tracking_entity = false
	m_has_target_pos = true
	m_target_pos = _target_pos
	prev_target_pos = _target_pos
