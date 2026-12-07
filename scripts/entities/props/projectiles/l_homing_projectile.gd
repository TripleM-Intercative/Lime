class_name LHomingProjectile
extends LProjectile

var interp: LInterpolationSystem = LInterpolationSystem.new()
var target: LEntity
var vel := Vector2(0, randf_range(-2000, 2000)) # Initial upward arc velocity
var prev_target_pos := Vector2.ZERO

func setup(_target: LEntity = null) -> void:
	print("targeting: " + str(_target))
	target = _target
	if target:
		prev_target_pos = target.global_position
	pass

func _ready() -> void:
	super._ready()

	var freq := randf_range(0.6, 1.1)
	var damp := randf_range(0.45, 0.75)
	var resp := randf_range(0.0, 1.5)

	interp.set_parameters(freq, damp, resp)

func _physics_process(delta: float) -> void:
	if !target:
		return

	interp.update_system(delta)
	var result := interp.update_continuous_vector2(
		delta, global_position, vel, target.global_position, prev_target_pos
	)

	global_position = result["pos"]
	vel = result["vel"]
	prev_target_pos = target.global_position

	if vel.length_squared() > 0.01:
		rotation = vel.angle()
