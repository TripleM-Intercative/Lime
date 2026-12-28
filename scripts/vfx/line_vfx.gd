@tool
extends RayCast2D

@export var line_length: float = 200.0

@export var line: Line2D
@export var particles: Array[GPUParticles2D]

@export var reflection_base_weight: Dictionary[int, float]
@export var reflection_angle_spread: Dictionary[int, Vector2]

var particles_process_material: Array[ParticleProcessMaterial]

func _ready() -> void:
	particles_process_material.clear()
	
	for particle in particles:
		particles_process_material.push_back(particle.process_material)

func _process(_delta: float) -> void:
	if !is_node_ready() || line == null || particles.is_empty():
		return
		
	for particle in particles:
		if particle == null:
			return
			
	var aim_direction: Vector2 = get_local_mouse_position() - position
	
	if aim_direction.is_zero_approx():
		return
	
	aim_direction = aim_direction.normalized()
	var target = aim_direction * line_length
	
	target_position = (target)
	force_raycast_update()
	
	line.set_point_position(1, target)
	
	if is_colliding():
		var hit_point: Vector2 = get_collision_point()
		var hit_normal: Vector2 = get_collision_normal()
		var hit_dist: float = to_local(hit_point).length()
		
		line.material.set_shader_parameter("appear", hit_dist / line_length)
		
		var i: int = 0
		for process_material in particles_process_material:
			var particle_direction: Vector2 = hit_normal
			
			if reflection_base_weight.has(i) && reflection_angle_spread.has(i):
				var reflection_angle: float = 1.0 - abs(aim_direction.dot(hit_normal))
				var reflection: Vector2 = aim_direction.bounce(hit_normal).normalized()
				
				var base_weight: float = reflection_base_weight.get(i)
				var reflection_weight: float = base_weight + (1.0 - base_weight) * reflection_angle
				reflection_weight = clampf(reflection_weight, 0.0, 1.0)
				
				particle_direction = hit_normal.lerp(reflection, reflection_weight).normalized()
				
				var angle_spread: Vector2 = reflection_angle_spread.get(i)
				var particle_spread: float = lerpf(angle_spread.x, angle_spread.y, reflection_weight)
				
				process_material.spread = particle_spread
				
			process_material.direction = Vector3(particle_direction.x, particle_direction.y, 0.0)
			
			i += 1
			
		for particle in particles:
			particle.global_position = hit_point
			particle.emitting = true
	else:
		line.material.set_shader_parameter("appear", 1.0)
		
		for particle in particles:
			particle.emitting = false
