class_name Mortar
extends LWeaponComponent

@export var arc_height: float = 120.0
@export var flight_time: float = 10.0

func _fire() -> void:
	var proj = projectile.instantiate() as LParabolicArcProjectile
	proj.setup(Vector2i(0,0), global_position, arc_height, flight_time)
	add_child(proj)
