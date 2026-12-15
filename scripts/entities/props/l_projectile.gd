class_name LProjectile
extends LProp

@export var payloads: Array[LPayload]
@export var collide_on_overlap: bool = true

var m_gunner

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
		queue_free()

func _on_impact() -> void:
	queue_free()
