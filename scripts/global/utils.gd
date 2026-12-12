@tool
class_name Utils
extends RefCounted

const INT_MAX: int = 9223372036854775807
const CARD_IMAGE_FOLDER_PATH: String = "res://assets/images/cards/"
const DEFAULT_CARD_IMAGE: String = "res://assets/default_card_image.png"
const CARD_SCRIPT_PATH: String = "res://scripts/cards/"
const VALUE_CHILD_INDEX: int = 1

const EFFECT_COLOR_TYPES: Dictionary = {
	Enums.CardType.None: Color.WHITE,
	Enums.CardType.Damage: Color.RED,
	Enums.CardType.Defense: Color.GREEN,
	Enums.CardType.Beacon: Color.GOLD,
	Enums.CardType.Guardian: Color.BLUE,
	Enums.CardType.Utility: Color.PURPLE,
}

const RARITY_COLOR: Dictionary = {
	Enums.Rarity.Common: Color.WEB_GRAY,
	Enums.Rarity.Rare: Color.ROYAL_BLUE,
	Enums.Rarity.Epic: Color.PURPLE,
	Enums.Rarity.Legendary: Color.GOLDENROD
}

static func safe_image_to_assets(source: String, save_name: String) -> String:
	var full_path: String = CARD_IMAGE_FOLDER_PATH + save_name.to_lower().to_snake_case() + "_tex.png"
	
	if not FileAccess.file_exists(source):
		print("Error: Source file not found at: ", source)
		return DEFAULT_CARD_IMAGE
		
	if not DirAccess.dir_exists_absolute(CARD_IMAGE_FOLDER_PATH):
		DirAccess.make_dir_recursive_absolute(CARD_IMAGE_FOLDER_PATH)
		
	var error = DirAccess.copy_absolute(source, full_path)
	
	if error == OK:
		
		if Engine.is_editor_hint():
			var fs: EditorFileSystem = EditorInterface.get_resource_filesystem()
			fs.update_file(full_path)
			fs.reimport_files(PackedStringArray([full_path]))
		
		return full_path
	else:
		print("Failed to copy file. Error code: ", error)
		return DEFAULT_CARD_IMAGE

static func get_subclasses(base_class_name: String, include_abstract: bool = false) -> Array[Dictionary]:
	var all_classes: Array[Dictionary] = ProjectSettings.get_global_class_list()
	var base_of: Dictionary = {}
	for class_: Dictionary in all_classes:
		base_of[String(class_["class"])] = String(class_["base"])
	
	var result: Array[Dictionary] = []
	for class_: Dictionary in all_classes:
		if !include_abstract && class_.get("is_abstract", false):
			continue
		var base: String = String(class_["base"])
		while base != "":
			if base == base_class_name:
				result.append(class_)
				break
			base = base_of.get(base, "")
	
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["class"]).naturalnocasecmp_to(String(b["class"])) < 0)
	return result

static func create_card_script(card_name: String, resource_path: String) -> String:
	var full_path: String = CARD_SCRIPT_PATH + card_name.to_snake_case() + "_card.gd"
	
	if not DirAccess.dir_exists_absolute(CARD_SCRIPT_PATH):
		DirAccess.make_dir_recursive_absolute(CARD_SCRIPT_PATH)
	
	var file: FileAccess = FileAccess.open(full_path, FileAccess.WRITE)
	if file == null:
		print("Failed to create card script. Error code: ", FileAccess.get_open_error())
		return ""
	
	var parent_card_class: String = "CardBase"
	
	var new_script_class_name: String = card_name.to_pascal_case()
	
	file.store_string("extends " + parent_card_class + "\nclass_name " + new_script_class_name + "\n\nfunc _init() -> void:\n\tcard_data = preload(\"%s\")\n" % resource_path)
	file.close()
	
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().update_file(full_path)
	
	return full_path

static func create_float_input_field(text: String, on_value_changed: Callable) -> HBoxContainer:
	var container: HBoxContainer = HBoxContainer.new()
	var input_text: Label = Label.new()
	var input_field: SpinBox = SpinBox.new()
	
	input_text.text = text
	input_field.min_value = 0
	input_field.max_value = INT_MAX
	input_field.step = 0.1
	
	input_field.value_changed.connect(on_value_changed)
	
	container.add_child(input_text)
	container.add_child(input_field)
	
	return container

static func create_bool_input_field(text: String, on_value_changed: Callable) -> HBoxContainer:
	var container: HBoxContainer = HBoxContainer.new()
	var checkbox: CheckBox = CheckBox.new()
	var input_text: Label = Label.new()
	
	input_text.text = text
	checkbox.toggled.connect(on_value_changed)
	
	container.add_child(input_text)
	container.add_child(checkbox)
	
	return container
	
	
static func create_dropdown_input_with_enum(options: Dictionary	, text: String, on_value_changed: Callable) -> VBoxContainer:
	var container: VBoxContainer = VBoxContainer.new()
	var dropdown: OptionButton = OptionButton.new()
	var input_text: Label = Label.new()
	
	input_text.text = text
	dropdown.item_selected.connect(on_value_changed)
	
	for option in options.keys():
		dropdown.add_item(option)
	
	container.add_child(input_text)
	container.add_child(dropdown)
	
	return container

static func create_dropdown_input_with_subclasses(base_class: Script, text: String, on_value_changed: Callable, selected_script: Script = null, allow_none: bool = true) -> VBoxContainer:
	var container: VBoxContainer = VBoxContainer.new()
	var input_text: Label = Label.new()
	var dropdown: OptionButton = OptionButton.new()
	
	input_text.text = text
	
	if allow_none:
		dropdown.add_item("None")
		dropdown.set_item_metadata(0, "")
	
	var subclasses: Array[Dictionary] = get_subclasses(base_class.get_global_name())
	for subclass: Dictionary in subclasses:
		var idx: int = dropdown.item_count
		dropdown.add_item(String(subclass["class"]))
		dropdown.set_item_metadata(idx, String(subclass["path"]))
	
	if selected_script != null:
		for i: int in dropdown.item_count:
			if dropdown.get_item_metadata(i) == selected_script.resource_path:
				dropdown.select(i)
				break
	
	dropdown.item_selected.connect(func(index: int):
		var path: String = dropdown.get_item_metadata(index)
		var chosen_script: Script = load(path) if path != "" else null
		on_value_changed.call(chosen_script))
	
	container.add_child(input_text)
	container.add_child(dropdown)
	return container

static func create_switch_input(left_text: String, right_text: String, on_value_changed: Callable, initial_value: bool = false) -> HBoxContainer:
	var container: HBoxContainer = HBoxContainer.new()
	var left_label: Label = Label.new()
	var switch: CheckButton = CheckButton.new()
	var right_label: Label = Label.new()
	
	left_label.text = left_text
	right_label.text = right_text
	switch.set_pressed_no_signal(initial_value)
	switch.toggled.connect(on_value_changed)
	
	switch.ready.connect(func():
		switch.add_theme_icon_override("unchecked", switch.get_theme_icon("checked_mirrored")))
	
	container.add_child(left_label)
	container.add_child(switch)
	container.add_child(right_label)
	return container

static func create_int_input_field(text: String, on_value_changed: Callable) -> HBoxContainer:
	var container: HBoxContainer = HBoxContainer.new()
	var input_text: Label = Label.new()
	var input_field: SpinBox = SpinBox.new()
	
	input_text.text = text
	input_field.min_value = 0
	input_field.max_value = INT_MAX
	input_field.step = 1
	
	input_field.value_changed.connect(on_value_changed)
	
	container.add_child(input_text)
	container.add_child(input_field)
	
	return container
	
static func get_mouse_velocity(event: InputEvent, delta: float) -> Vector2:
	if event is InputEventMouseMotion:
		return event.relative / delta
	else:
		return Vector2.ZERO

static func chance(probability: float = 0.5) -> bool:
		return randf() < probability
