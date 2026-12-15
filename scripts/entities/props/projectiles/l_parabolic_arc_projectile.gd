class_name LParabolicArcProjectile
extends LProjectile

var m_arc_height: float
var m_flight_time: float

var m_start_pos: Vector2
var elapsed_time: float = 0.0

var m_sprite: Sprite2D

func setup_arc(target_cell: Vector2i, start_pos: Vector2, arc_height: float, flight_time: float) -> void:
	m_target_pos = MapManager.cell_to_world(target_cell)
	m_sprite = find_child("Sprite2D")
	m_arc_height = arc_height
	m_flight_time = flight_time
	m_start_pos = start_pos
	assert(m_sprite, "Projectile has no Sprite")

func _process(delta: float) -> void:
	elapsed_time += delta
	var t = clamp(elapsed_time / m_flight_time, 0.0, 1.0)

	global_position = m_start_pos.lerp(m_target_pos, t)
	# Lift the sprite
	var height = sin(t * PI) * m_arc_height
	m_sprite.position.y = -height

	if t >= 1.0:
		super._on_impact()
