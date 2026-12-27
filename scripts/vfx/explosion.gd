class_name Explosion
extends Node2D

signal finished

@export var duration := 6.0           # Gesamtdauer (Brandfleck + Glut)
@export var streak_delay := 0.3       # Feuerzungen starten erst unter dem Feuerball
@export var free_when_done := true

@onready var _back: TextureRect = $Back
@onready var _front: TextureRect = $Front
@onready var _streaks: GPUParticles2D = $Streaks
@onready var _sparks: GPUParticles2D = get_node_or_null("Sparks")

var _t := 0.0
var _mats: Array[ShaderMaterial] = []

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("player_up"):
		play()

func _ready() -> void:
	# Jede Instanz braucht eigene Materialien, sonst teilen sich alle Explosionen dieselbe Zeit.
	for rect in [_back, _front]:
		var m := (rect.material as ShaderMaterial).duplicate() as ShaderMaterial
		rect.material = m
		_mats.append(m)
	visible = false
	set_process(false)


func play() -> void:
	_t = 0.0
	_apply_time()
	visible = true
	set_process(true)
	_streaks.emitting = false
	await get_tree().create_timer(streak_delay).timeout
	_streaks.restart()
	if _sparks:
		_sparks.restart()


func _process(delta: float) -> void:
	_t += delta
	_apply_time()
	if _t >= duration:
		set_process(false)
		visible = false
		finished.emit()
		if free_when_done:
			queue_free()


func _apply_time() -> void:
	for m in _mats:
		m.set_shader_parameter("t", _t)
