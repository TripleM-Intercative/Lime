## Props are non grid bound entities like projectiles, drops etc.
# They use classic godot collision shapes instead of cell checks
class_name LProp
extends Area2D

func _ready() -> void:
	area_entered.connect(_on_collide)

func _on_collide(_other: Area2D) -> void:
	pass
