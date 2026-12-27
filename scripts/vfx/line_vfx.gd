@tool
extends RayCast2D

@export var line_length: float = 200.0

@export var line: Line2D
@export var particles: Array[GPUParticles2D]

var particles_process_material: Array[ParticleProcessMaterial]

func _ready() -> void:
	particles_process_material.clear()
	
	for particle in particles:
		particles_process_material.push_back(particle.process_material)

func _process(_delta: float) -> void:
	if !is_node_ready() || line == null || particles.is_empty():
		return
		
	var aim_direction: Vector2 = get_local_mouse_position() - position
	
	if aim_direction.is_zero_approx():
		return
	
	var target = aim_direction.normalized() * line_length
	
	target_position = (target)
	force_raycast_update()
	
	line.set_point_position(1, target)
	
	if is_colliding():
		var hit_point: Vector2 = get_collision_point()
		var hit_normal: Vector2 = get_collision_normal()
		var hit_dist: float = to_local(hit_point).length()
		
		line.material.set_shader_parameter("appear", hit_dist / line_length)
		
		for process_material in particles_process_material:
			process_material.direction = Vector3(hit_normal.x, hit_normal.y, 0.0)
		
		for particle in particles:
			particle.global_position = hit_point
			particle.emitting = true
	else:
		line.material.set_shader_parameter("appear", 1.0)
		
		for particle in particles:
			particle.emitting = false
