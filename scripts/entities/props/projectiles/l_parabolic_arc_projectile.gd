class_name LParabolicArcProjectile
extends LProjectile

var arc_height: float = 120.0
var flight_time: float = 1.2

var start_pos: Vector2
var m_target_pos: Vector2
var elapsed_time: float = 0.0

var m_sprite: Sprite2D

func setup(target_cell: Vector2i, arc_height: float, flight_time: float) -> void:
	m_target_pos = target_cell
	m_sprite = find_child("Sprite2D")
	assert(m_sprite, "Projectile has no Sprite")

func _process(delta: float) -> void:
	elapsed_time += delta
	var t = clamp(elapsed_time / flight_time, 0.0, 1.0)

	# Move linearly along the ground
	global_position = start_pos.lerp(m_target_pos, t)

	# Lift the sprite
	var height = sin(t * PI) * arc_height
	m_sprite.position.y = -height

	if t >= 1.0:
		_on_impact()
