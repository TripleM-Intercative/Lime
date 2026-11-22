class_name LProjectile
extends LProp

@export var payload: LDamagePayload

func _on_collide(_other: Area2D) -> void:
	var collided: Node = _other.get_parent()
	if get_parent() == collided:
		return # Projectiles should not be able to hit the gunman

	if collided is LEntity:
		collided.submit_payload(payload)
		queue_free()

func _on_impact() -> void:
	queue_free()
