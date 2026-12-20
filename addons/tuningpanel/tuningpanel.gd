@tool
extends EditorPlugin

const VariableEditorWindow = preload("res://addons/tuningpanel/variable_editor_window.gd")

var _toolbar_button: Button
var _editor_window: Window


func _enter_tree() -> void:
	_toolbar_button = Button.new()
	_toolbar_button.text = "Variables"
	_toolbar_button.tooltip_text = "Open Project Variable Editor"
	_toolbar_button.pressed.connect(_on_toolbar_button_pressed)

	# Adds the button to the top editor toolbar
	add_control_to_container(EditorPlugin.CONTAINER_TOOLBAR, _toolbar_button)


func _exit_tree() -> void:
	if _toolbar_button:
		remove_control_from_container(EditorPlugin.CONTAINER_TOOLBAR, _toolbar_button)
		_toolbar_button.queue_free()

	if _editor_window:
		_editor_window.queue_free()


func _on_toolbar_button_pressed() -> void:
	if not is_instance_valid(_editor_window):
		_editor_window = VariableEditorWindow.new()
		EditorInterface.get_base_control().add_child(_editor_window)

	_editor_window.refresh_project()
	_editor_window.popup_centered(Vector2i(950, 620))
