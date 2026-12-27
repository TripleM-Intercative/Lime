extends Node

@export var subviewport: SubViewport
@export var texturerect: TextureRect

func _ready() -> void:
	texturerect.texture = subviewport.get_texture()
