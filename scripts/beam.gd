@tool
extends RayCast2D

@onready var line: Line2D = $Line2D
@onready var particles: GPUParticles2D = $GPUParticles2D

@export var length: float = 200.0

var m_particle_material: ParticleProcessMaterial

func _ready() -> void:
	m_particle_material = particles.process_material

func _process(_delta: float) -> void:
	if !is_node_ready() || line == null || particles == null || m_particle_material == null:
		return
	
	var aim_direction: Vector2 = get_local_mouse_position() - position
	
	if aim_direction.is_zero_approx():
		return
	
	var target = aim_direction.normalized() * length
	
	target_position = (target)
	force_raycast_update()
	
	line.set_point_position(1, target)
	
	if is_colliding():
		var hit_point: Vector2 = get_collision_point()
		var hit_normal: Vector2 = get_collision_normal()
		var hit_dist: float = to_local(hit_point).length()
		
		line.material.set_shader_parameter("appear", hit_dist / length);
		
		particles.global_position = hit_point
		m_particle_material.direction = Vector3(hit_normal.x, hit_normal.y, 0.0)
		particles.emitting = true
		
	else:
		line.material.set_shader_parameter("appear", 1.0);
		particles.emitting = false
