class_name HealthComponent
extends Node

signal died
signal health_changed(new_health: float)

const SHIELD_NEGATE_FACTOR: float = 0.2

@export var max_health: float
@export var shield:float = 0
@export var revive_aktiv: bool

@onready var m_health_bar: ProgressBar
var m_health_tween: Tween

var is_invincible: bool = false

var current_health: float:
	set = _set_heath

var m_parent: LEntity

func _ready() -> void:
	m_parent = get_parent()
	current_health = max_health
	if !m_parent:
		return
	m_parent.health_component = self

	call_deferred("m_get_healt_bar")

func apply_damage(amount: float):
	if is_invincible:
		return
	current_health = clampf(current_health - calculate_health_damage(amount), 0, max_health)
	print("D - Shield: %s, Health: %s" % [shield, current_health])

func apply_heal(amount: float):
	current_health = clampf(current_health + amount, 0, max_health)
	print("H - New Health: " + str(current_health))

func damage_shield(amount: float) -> float:
	var blocked_amount: float = minf(shield, amount)
	shield -= blocked_amount
	return blocked_amount

func calculate_health_damage(amount: float) -> float:
	var blocked: float = damage_shield(amount)
	return (amount - blocked) + (blocked - blocked * SHIELD_NEGATE_FACTOR)

func kill():
	current_health = 0.0
	print("D - New Health: " + str(current_health))

func set_reviving(aktiv: bool):
	revive_aktiv = aktiv

func _set_heath(val: float) -> void:
	current_health = val
	health_changed.emit(current_health)

	if m_health_bar:
		if current_health == max_health:
			m_health_bar.visible = false
		else:
			m_health_bar.visible = true
			print(m_health_bar.visible)
			if m_health_tween and m_health_tween.is_running():
					m_health_tween.kill()

			m_health_tween = create_tween()
			m_health_tween.tween_property(m_health_bar, "value", current_health, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if (current_health <= 0):
		if revive_aktiv:
			revive_aktiv = false
			current_health = max_health
			print("Revived: " + str(m_parent))
		else:
			m_parent.path_manager.unregister_entity(m_parent.path_manager_id)
			m_parent.queue_free()
			died.emit()

func m_get_healt_bar():
	m_health_bar = get_node("../HealthBar")
	if m_health_bar:
		m_health_bar.max_value = max_health
		m_health_bar.value = current_health
		m_health_bar.visible = false
