@tool
extends EditorPlugin

const EXTENSION_PATH := "res://bin/lime_extension.gdextension"

enum CMakePass { NONE = 0, MAKEFILE, BUILD }

var source_dir: String
var build_dir: String

var button: Button
var _stdio: FileAccess
var _stderr: FileAccess
var _process_pid: int = -1
var _current_pass: CMakePass = CMakePass.NONE


func _enter_tree() -> void:
	source_dir = ProjectSettings.globalize_path("res://")
	if source_dir.length() > 3 && source_dir.ends_with("/"):
		source_dir = source_dir.trim_suffix("/")
	build_dir = source_dir

	button = Button.new()
	button.text = "Build Lime Extension"
	button.tooltip_text = "Compile the Lime C++ GDExtension"
	button.pressed.connect(_on_build_lime_button_pressed)
	add_control_to_container(CONTAINER_TOOLBAR, button)
	set_process(false)


func _exit_tree() -> void:
	set_process(false)
	_stdio = null
	_stderr = null
	_process_pid = -1
	_current_pass = CMakePass.NONE
	if button:
		remove_control_from_container(CONTAINER_TOOLBAR, button)
		button.queue_free()
		button = null


func _on_build_lime_button_pressed() -> void:
	if source_dir.is_empty() || build_dir.is_empty():
		push_error("[Lime] source_dir and build_dir must be set before building.")
		return

	button.disabled = true
	set_process(true)
	_make_worker()


func _process(_delta: float) -> void:
	if _process_pid == -1:
		set_process(false)
		return

	_drain_pipes()

	if !OS.is_process_running(_process_pid):
		_drain_pipes()
		var exit_code := OS.get_process_exit_code(_process_pid)
		match _current_pass:
			CMakePass.NONE:
				_build_finished(exit_code)
			CMakePass.MAKEFILE:
				if exit_code == 0:
					_build_worker()
				else:
					_build_finished(exit_code)
			CMakePass.BUILD:
				_build_finished(exit_code)


func _drain_pipes() -> void:
	if _stdio:
		while _stdio.get_length() > 0:
			var output := _stdio.get_line()
			if !output.is_empty():
				_build_log("[Lime] " + output)
	if _stderr:
		while _stderr.get_length() > 0:
			var err_output := _stderr.get_line()
			if !err_output.is_empty():
				_build_log("[Lime] " + err_output)


func _make_worker() -> void:
	_current_pass = CMakePass.MAKEFILE
	_run_and_log("cmake", PackedStringArray(["-S", source_dir, "-B", build_dir]))


func _build_worker() -> void:
	_current_pass = CMakePass.BUILD
	_run_and_log("cmake", PackedStringArray(["--build", build_dir]))


func _run_and_log(exe: String, args: PackedStringArray) -> void:
	_build_log("[Lime] " + exe + " " + " ".join(args))

	var info := OS.execute_with_pipe(exe, args, false)
	if info.is_empty():
		push_error("[Lime] Failed to start process: " + exe)
		_build_finished(-1)
		return

	_stdio = info.get("stdio") as FileAccess
	_stderr = info.get("stderr") as FileAccess
	_process_pid = info.get("pid", -1)
	if _process_pid == -1:
		_build_finished(-1)


func _build_log(line: String) -> void:
	print(line)


func _build_finished(exit_code: int) -> void:
	_stdio = null
	_stderr = null
	_process_pid = -1
	_current_pass = CMakePass.NONE
	set_process(false)
	if button:
		button.disabled = false

	if exit_code == 0:
		print("[Lime] Build succeeded.")
		if Engine.is_editor_hint():
			var status: GDExtensionManager.LoadStatus
			if GDExtensionManager.is_extension_loaded(EXTENSION_PATH):
				status = GDExtensionManager.reload_extension(EXTENSION_PATH)
			else:
				status = GDExtensionManager.load_extension(EXTENSION_PATH)
			if status == GDExtensionManager.LOAD_STATUS_OK:
				print("[Lime] Extension loaded.")
			else:
				push_warning("[Lime] Extension reload returned status: %d" % status)
	else:
		push_error("[Lime] Build failed.")
