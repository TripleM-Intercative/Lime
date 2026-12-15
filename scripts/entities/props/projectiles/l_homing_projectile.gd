class_name LHomingProjectile
extends LProjectile

@export var impact_radius: float = 10.0
@export var settle_speed: float = 250.0
@export var max_lifetime: float = 4.0
@export var initial_speed_min: float = 300.0
@export var initial_speed_max: float = 900.0

@export var freq_min: float = 0.6
@export var freq_max: float = 1.1
@export var damp_min: float = 0.45
@export var damp_max: float = 0.75
@export var resp_min: float = 0.0
@export var resp_max: float = 1.5

var interp: LInterpolationSystem = LInterpolationSystem.new()
var target: LEntity
var vel: Vector2 = Vector2.ZERO
var prev_target_pos: Vector2 = Vector2.ZERO

var m_tracking_entity: bool = false
var m_has_target_pos: bool = false
var m_target_pos: Vector2 = Vector2.ZERO
var m_has_custom_start: bool = false
var m_start_pos: Vector2 = Vector2.ZERO
var m_elapsed_time: float = 0.0
var m_detonated: bool = false

func setup(_target: LEntity = null) -> void:
	target = _target
	m_tracking_entity = is_instance_valid(_target)
	m_has_target_pos = false
	if m_tracking_entity:
		prev_target_pos = target.global_position

func setup_position(_target_pos: Vector2, _start_pos: Vector2 = Vector2.INF) -> void:
	target = null
	m_tracking_entity = false
	m_has_target_pos = true
	m_target_pos = _target_pos
	prev_target_pos = _target_pos
	if _start_pos.is_finite():
		m_has_custom_start = true
		m_start_pos = _start_pos

func _ready() -> void:
	super._ready()

	var spawn_pos: Vector2 = m_start_pos if m_has_custom_start else global_position
	top_level = true
	global_position = spawn_pos

	if vel.is_zero_approx():
		if m_has_target_pos:
			vel = Vector2.from_angle(randf() * TAU) * randf_range(initial_speed_min, initial_speed_max)
		else:
			vel = Vector2(randf_range(-initial_speed_max * 0.5, initial_speed_max * 0.5), randf_range(-2000.0, 2000.0))

	var freq: float = randf_range(freq_min, freq_max)
	var damp: float = randf_range(damp_min, damp_max)
	var resp: float = randf_range(resp_min, resp_max)

	interp.set_parameters(freq, damp, resp)

func _physics_process(delta: float) -> void:
	if m_detonated:
		return

	var current_target_pos: Vector2
	if m_tracking_entity:
		if is_instance_valid(target):
			current_target_pos = target.global_position
		else:
			m_tracking_entity = false
			m_has_target_pos = true
			m_target_pos = prev_target_pos
			current_target_pos = m_target_pos
	elif m_has_target_pos:
		current_target_pos = m_target_pos
	else:
		return

	interp.update_system(delta)
	var result: Dictionary = interp.update_continuous_vector2(
		delta, global_position, vel, current_target_pos, prev_target_pos
	)

	global_position = result["pos"]
	vel = result["vel"]
	prev_target_pos = current_target_pos

	if vel.length_squared() > 0.01:
		rotation = vel.angle()

	if !m_tracking_entity && m_has_target_pos:
		m_elapsed_time += delta
		var dist_sq: float = global_position.distance_squared_to(m_target_pos)
		var settled: bool = dist_sq <= impact_radius * impact_radius && vel.length_squared() <= settle_speed * settle_speed
		if settled || dist_sq <= 16.0 || m_elapsed_time >= max_lifetime:
			_on_impact()

func _on_collide(_other: Area2D) -> void:
	if m_detonated:
		return
	var collided: Node = _other.get_parent()
	if m_gunner == collided:
		return
	if collided is LEntity:
		m_detonated = true
		collided.submit_payload(payloads)
		queue_free()

func _on_impact() -> void:
	if m_detonated:
		return
	for area: Area2D in get_overlapping_areas():
		_on_collide(area)
		if m_detonated:
			return
	m_detonated = true
	super._on_impact()
