class_name LWeaponComponent
extends Node2D

signal out_of_ammo

# target can either be an LEntity or a grid cell
signal kill_hit(projectile: LProjectile, target)

enum WeaponType {
	SALVE = 0,
	SINGLE_SHOT,
	BEAM,
	BURST
}

@export var key: StringName
@export var w_range: float
@export var projectile_template: PackedScene
@export var type: WeaponType:
	set(value):
		if value == type: return
		type = value
		notify_property_list_changed()

## Every x sconds the wepaon fires
@export var rate_of_fire: float = 1.0

## Rounds in a mag ( rounded )
# Seconds of usage when used as a Beam
@export var capacity: float = 10

var m_active: bool = false

var m_remaining_cap: float
var m_time_until_next_round: float

var m_parent: LEntity

var m_target_cell: Vector2i = Vector2.ZERO
var m_target_entity: LEntity = null

func _enter_tree() -> void:
	var parent: Node = get_parent()
	if parent is LEntity:
		m_parent = parent
		parent.weapons.append(self)
	else:
		pass # TODO: throw error

func activate():
	if m_active:
		return

	m_remaining_cap = capacity
	m_time_until_next_round = rate_of_fire

	m_active = true

func set_target_cell(target_cell: Vector2i):
	m_target_cell = target_cell
	pass

func set_target_entity(target: LEntity):
	m_target_entity = target
	pass

func clear_target():
	m_target_entity = null
	m_target_cell = Vector2i.ZERO

func deactivate():
	m_active = false

func _physics_process(delta: float) -> void:
	if !m_active:
		return

	m_time_until_next_round -= delta

	if type == WeaponType.BURST:
		if m_time_until_next_round <= 0:
			_fire()
			while m_cycle_round(delta):
				_fire()
			out_of_ammo.emit()
			deactivate()
		return

	# Fire
	if type != WeaponType.BEAM && m_time_until_next_round <= 0:
		_fire()
		# Next Round
		if !m_cycle_round(delta):
			out_of_ammo.emit()
			deactivate()

func m_cycle_round(delta: float) -> bool:
	var subtractor: float = 1
	if type == WeaponType.BEAM:
		subtractor = delta

	if m_remaining_cap - subtractor > 0.0:
		m_remaining_cap -= subtractor
		if type != WeaponType.BEAM:
			m_time_until_next_round = rate_of_fire
		return true

	return false

func m_inst_projectile() -> LProjectile:
	var proj: LProjectile = projectile_template.instantiate()
	proj.kill_hit.connect(
		func (projectile: LProjectile, target):
			kill_hit.emit(projectile, target)
	)
	return proj

func _validate_property(property: Dictionary):
	if property.name == "rate_of_fire" || property.name == "capacity":
		match type:
			WeaponType.SALVE:
				pass
			WeaponType.SINGLE_SHOT:
				property.usage |= PROPERTY_USAGE_READ_ONLY
			WeaponType.BEAM:
				if property.name == "rate_of_fire":
					property.usage |= PROPERTY_USAGE_READ_ONLY

func _fire():
	pass
