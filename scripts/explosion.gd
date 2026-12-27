@tool
extends Node2D

@export_range(0.0, 1.0) var progress: float = 0.45:
	set(value):
		progress = value
		_update_shaders()

@export var duration: float = 0.75
@export var auto_play: bool = true
@export var randomize_seed_on_play: bool = true
@export var queue_free_when_done: bool = true

@onready var layers: Array[ColorRect] = [
	$ShockwaveLayer,
	$SmokeCloudLayer,
	$StreaksLayer,
	$CoreFireLayer
]

func _ready() -> void:
	_update_shaders()
	if not Engine.is_editor_hint() and auto_play:
		play()

func play(custom_seed: float = -1.0) -> void:
	if custom_seed >= 0.0:
		_set_seed(custom_seed)
	elif randomize_seed_on_play:
		_set_seed(randf_range(0.0, 100.0))

	progress = 0.0
	var tween := create_tween()
	tween.tween_property(self, "progress", 1.0, duration).set_trans(Tween.TRANS_LINEAR)
	if queue_free_when_done and not Engine.is_editor_hint():
		tween.tween_callback(queue_free)

func _set_seed(new_seed: float) -> void:
	for i in layers.size():
		if layers[i] and layers[i].material is ShaderMaterial:
			layers[i].material.set_shader_parameter("seed", new_seed + i * 3.7)

func _update_shaders() -> void:
	if not is_inside_tree():
		return
	for layer in [get_node_or_null("ShockwaveLayer"), get_node_or_null("SmokeCloudLayer"), get_node_or_null("StreaksLayer"), get_node_or_null("CoreFireLayer")]:
		if layer and layer.material is ShaderMaterial:
			layer.material.set_shader_parameter("progress", progress)
