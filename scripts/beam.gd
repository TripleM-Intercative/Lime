@tool
extends RayCast2D

@onready var line: Line2D = $BeamLine
@onready var particles: GPUParticles2D = $BeamParticles

@onready var laser_line: Line2D = $LaserLine
@onready var laser_particles_spark: GPUParticles2D = $LaserParticlesSpark
@onready var laser_particles_dust: GPUParticles2D = $LaserParticlesDust

@export var length: float = 200.0

var m_particle_material: ParticleProcessMaterial
var m_spark_particle_material: ParticleProcessMaterial
var m_dust_particle_material: ParticleProcessMaterial

func _ready() -> void:
	m_particle_material = particles.process_material
	m_spark_particle_material = laser_particles_spark.process_material
	m_dust_particle_material = laser_particles_dust.process_material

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
	laser_line.set_point_position(1, target)
	
	if is_colliding():
		var hit_point: Vector2 = get_collision_point()
		var hit_normal: Vector2 = get_collision_normal()
		var hit_dist: float = to_local(hit_point).length()
		
		line.material.set_shader_parameter("appear", hit_dist / length);
		laser_line.material.set_shader_parameter("appear", hit_dist / length);
		
		particles.global_position = hit_point
		m_particle_material.direction = Vector3(hit_normal.x, hit_normal.y, 0.0)
		particles.emitting = true
		
		laser_particles_spark.global_position = hit_point
		laser_particles_dust.global_position = hit_point
		m_spark_particle_material.direction = Vector3(hit_normal.x, hit_normal.y, 0.0)
		m_dust_particle_material.direction = Vector3(hit_normal.x, hit_normal.y, 0.0)
		laser_particles_spark.emitting = true
		laser_particles_dust.emitting = true
	else:
		line.material.set_shader_parameter("appear", 1.0);
		particles.emitting = false
		
		laser_line.material.set_shader_parameter("appear", 1.0);
		laser_particles_spark.emitting = false
		laser_particles_dust.emitting = false
