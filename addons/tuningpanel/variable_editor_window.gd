@tool
extends Window

const TARGET_EXTENSIONS := ["tres", "res", "tscn", "scn"]
const IGNORED_DIRS := [".godot", "addons", "godot-cpp"]

var _editor_theme: Theme
var _scale: float = 1.0

var _search_edit: LineEdit
var _tree: Tree
var _inspector_vbox: VBoxContainer
var _header_icon: TextureRect
var _header_title: Label
var _header_path: Label
var _save_button: Button
var _status_label: Label

# Cached scan results for instant search filtering
var _all_files_by_ext: Dictionary = {}

# Currently loaded target state
var _current_path: String = ""
var _current_resource: Resource = null
var _current_scene_root: Node = null
var _is_dirty: bool = false


func _init() -> void:
	title = "Project Variable Editor"
	_editor_theme = EditorInterface.get_editor_theme()
	_scale = EditorInterface.get_editor_scale()
	min_size = Vector2i(int(850 * _scale), int(540 * _scale))
	close_requested.connect(hide)
	_build_ui()


# ==============================================================================
# THEME HELPERS (GODOT EDITOR COLORSCHEME + HIDPI)
# ==============================================================================

func _col(color_name: String, fallback: Color = Color(0.2, 0.2, 0.2)) -> Color:
	if _editor_theme and _editor_theme.has_color(color_name, "Editor"):
		return _editor_theme.get_color(color_name, "Editor")
	return fallback


func _font_size(base_px: int) -> int:
	return int(round(base_px * _scale))


func _px(val: int) -> int:
	return int(round(val * _scale))


func _make_panel_style(bg_color: Color, radius: int, padding: int, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.set_corner_radius_all(_px(radius))
	var pad := _px(padding)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	if border_color.a > 0.0:
		sb.border_color = border_color
		sb.set_border_width_all(1)
	return sb


func _get_icon(icon_name: String) -> Texture2D:
	if _editor_theme and _editor_theme.has_icon(icon_name, "EditorIcons"):
		return _editor_theme.get_icon(icon_name, "EditorIcons")
	return null


# ==============================================================================
# UI CONSTRUCTION
# ==============================================================================

func _build_ui() -> void:
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", _make_panel_style(_col("base_color"), 0, 10))
	add_child(bg)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", _px(8))
	bg.add_child(main_vbox)

	# --- TOP BAR ---
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", _px(8))
	main_vbox.add_child(top_bar)

	var rescan_btn := Button.new()
	rescan_btn.text = "Rescan"
	rescan_btn.icon = _get_icon("Reload")
	rescan_btn.pressed.connect(refresh_project)
	top_bar.add_child(rescan_btn)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Filter files..."
	_search_edit.clear_button_enabled = true
	_search_edit.right_icon = _get_icon("Search")
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.text_changed.connect(_on_search_changed)
	top_bar.add_child(_search_edit)

	_status_label = Label.new()
	_status_label.add_theme_color_override("font_color", _col("font_disabled_color"))
	top_bar.add_child(_status_label)

	# --- TWO-PANE SPLIT ---
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = _px(300)
	main_vbox.add_child(split)

	# LEFT PANE: Explorer Panel
	var left_panel := PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(_col("dark_color_2"), 4, 4))
	split.add_child(left_panel)

	_tree = Tree.new()
	_tree.hide_root = true
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_tree.item_selected.connect(_on_tree_item_selected)
	left_panel.add_child(_tree)

	# RIGHT PANE: Inspector Panel
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(_col("dark_color_2"), 4, 10))
	split.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", _px(10))
	right_panel.add_child(right_vbox)

	# Right Header Card
	var header_card := PanelContainer.new()
	header_card.add_theme_stylebox_override("panel", _make_panel_style(_col("dark_color_1"), 4, 10))
	right_vbox.add_child(header_card)

	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", _px(10))
	header_card.add_child(header_hbox)

	_header_icon = TextureRect.new()
	_header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_header_icon.custom_minimum_size = Vector2(_px(24), _px(24))
	header_hbox.add_child(_header_icon)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.add_theme_constant_override("separation", _px(2))
	header_hbox.add_child(title_vbox)

	_header_title = Label.new()
	_header_title.text = "No File Selected"
	_header_title.add_theme_font_size_override("font_size", _font_size(16))
	title_vbox.add_child(_header_title)

	_header_path = Label.new()
	_header_path.text = "Select a .tscn or .tres file from the explorer"
	_header_path.add_theme_font_size_override("font_size", _font_size(12))
	_header_path.add_theme_color_override("font_color", _col("font_disabled_color"))
	title_vbox.add_child(_header_path)

	_save_button = Button.new()
	_save_button.text = "Save Changes"
	_save_button.icon = _get_icon("Save")
	_save_button.disabled = true
	_save_button.pressed.connect(_save_current)
	header_hbox.add_child(_save_button)

	# Scrollable Inspector Body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(scroll)

	_inspector_vbox = VBoxContainer.new()
	_inspector_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_vbox.add_theme_constant_override("separation", _px(10))
	scroll.add_child(_inspector_vbox)


# ==============================================================================
# PROJECT SCANNING & TREE BUILDING
# ==============================================================================

func refresh_project() -> void:
	_clear_current_target()
	_all_files_by_ext.clear()
	for ext in TARGET_EXTENSIONS:
		_all_files_by_ext[ext] = []

	_scan_dir("res://", _all_files_by_ext)
	_rebuild_tree(_search_edit.text if _search_edit else "")


func _on_search_changed(new_text: String) -> void:
	_rebuild_tree(new_text)


func _rebuild_tree(filter: String) -> void:
	_tree.clear()
	var root := _tree.create_item()
	var query := filter.strip_edges().to_lower()
	var total_shown := 0

	for ext in TARGET_EXTENSIONS:
		var list: Array = _all_files_by_ext.get(ext, [])
		var filtered: Array = []
		for path in list:
			if query.is_empty() or path.to_lower().contains(query):
				filtered.append(path)

		if filtered.is_empty():
			continue

		filtered.sort()
		var category_item := _tree.create_item(root)
		category_item.set_text(0, ".%s (%d)" % [ext, filtered.size()])
		category_item.set_icon(0, _get_icon("Folder"))
		category_item.set_selectable(0, false)

		var file_icon := _get_icon("PackedScene") if ext in ["tscn", "scn"] else _get_icon("Object")

		for file_path in filtered:
			var file_item := _tree.create_item(category_item)
			file_item.set_text(0, file_path.trim_prefix("res://"))
			file_item.set_icon(0, file_icon)
			file_item.set_metadata(0, {"path": file_path, "ext": ext})
			total_shown += 1

	_status_label.text = "%d files" % total_shown


func _scan_dir(path: String, results: Dictionary) -> void:
	var dir := DirAccess.open(path)
	if not dir:
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if dir.current_is_dir():
			if not file_name.begins_with(".") and not (file_name in IGNORED_DIRS):
				_scan_dir(path.path_join(file_name), results)
		else:
			var ext := file_name.get_extension().to_lower()
			if ext in TARGET_EXTENSIONS:
				results[ext].append(path.path_join(file_name))
		file_name = dir.get_next()
	dir.list_dir_end()


# ==============================================================================
# SELECTION & INSPECTOR BUILDING
# ==============================================================================

func _on_tree_item_selected() -> void:
	var selected := _tree.get_selected()
	if not selected:
		return

	var meta = selected.get_metadata(0)
	if typeof(meta) != TYPE_DICTIONARY:
		return

	var path: String = meta["path"]
	var ext: String = meta["ext"]

	_clear_current_target()
	_current_path = path
	_header_title.text = path.get_file()
	_header_path.text = path
	_header_icon.texture = _get_icon("PackedScene") if ext in ["tscn", "scn"] else _get_icon("Object")

	if ext in ["tres", "res"]:
		_current_resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if _current_resource:
			_populate_inspector_for_object(_current_resource, _current_resource.get_class(), "Object")
			_save_button.disabled = false

	elif ext in ["tscn", "scn"]:
		var packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if packed:
			_current_scene_root = packed.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
			_populate_inspector_for_scene(_current_scene_root)
			_save_button.disabled = false


func _populate_inspector_for_scene(node: Node) -> void:
	var nodes_to_check: Array[Node] = []
	_collect_nodes(node, nodes_to_check)

	var found_any := false
	for n in nodes_to_check:
		var props := _get_user_variables(n)
		if props.is_empty():
			continue

		found_any = true
		var rel_path := _current_scene_root.get_path_to(n)
		_create_inspector_card(n, "%s  (%s)" % [n.name, n.get_class()], n.get_class(), props, rel_path)

	if not found_any:
		_add_empty_message("No @export variables found in this scene.")


func _populate_inspector_for_object(obj: Object, title_text: String, icon_name: String) -> void:
	var props := _get_user_variables(obj)
	if props.is_empty():
		_add_empty_message("No @export variables found in this resource.")
		return

	_create_inspector_card(obj, title_text, icon_name, props, NodePath(""))


func _create_inspector_card(obj: Object, card_title: String, icon_name: String, props: Array[Dictionary], node_rel_path: NodePath) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_panel_style(_col("dark_color_1"), 4, 0, _col("dark_color_3")))
	_inspector_vbox.add_child(card)

	var card_vbox := VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 0)
	card.add_child(card_vbox)

	# Card Header (matches Godot Inspector category bar)
	var header := PanelContainer.new()
	var header_style := _make_panel_style(_col("prop_category", _col("base_color")), 4, 8)
	header_style.corner_radius_bottom_left = 0
	header_style.corner_radius_bottom_right = 0
	header.add_theme_stylebox_override("panel", header_style)
	card_vbox.add_child(header)

	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", _px(8))
	header.add_child(header_hbox)

	var icon_tex := _get_icon(icon_name)
	if not icon_tex:
		icon_tex = _get_icon("Node")
	if icon_tex:
		var icon_rect := TextureRect.new()
		icon_rect.texture = icon_tex
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.custom_minimum_size = Vector2(_px(18), _px(18))
		header_hbox.add_child(icon_rect)

	var title_lbl := Label.new()
	title_lbl.text = card_title
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", _font_size(14))
	header_hbox.add_child(title_lbl)

	# Jump To button
	var jump_btn := Button.new()
	jump_btn.text = "Jump to"
	jump_btn.icon = _get_icon("ExternalLink")
	jump_btn.tooltip_text = "Open and select in the Godot Editor"
	jump_btn.flat = true
	jump_btn.pressed.connect(func(): _jump_to_target(node_rel_path))
	header_hbox.add_child(jump_btn)

	# Card Body (Property Rows)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 1)
	card_vbox.add_child(body)

	var row_idx := 0
	for prop in props:
		_add_property_row(body, obj, prop, row_idx)
		row_idx += 1


func _jump_to_target(node_rel_path: NodePath) -> void:
	if _current_path.is_empty():
		return

	if _current_resource:
		var res := ResourceLoader.load(_current_path)
		if res:
			EditorInterface.edit_resource(res)
			EditorInterface.select_file(_current_path)
			EditorInterface.get_base_control().get_window().grab_focus()
	elif _current_scene_root:
		EditorInterface.open_scene_from_path(_current_path)
		var edited_root := EditorInterface.get_edited_scene_root()
		if edited_root:
			var target: Node = edited_root if node_rel_path.is_empty() else edited_root.get_node_or_null(node_rel_path)
			if target:
				var sel := EditorInterface.get_selection()
				sel.clear()
				sel.add_node(target)
				EditorInterface.inspect_object(target)
		EditorInterface.get_base_control().get_window().grab_focus()


func _collect_nodes(node: Node, out_list: Array[Node]) -> void:
	out_list.append(node)
	for child in node.get_children():
		_collect_nodes(child, out_list)


func _get_user_variables(obj: Object) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen_names: Dictionary = {}

	for prop in obj.get_property_list():
		var usage: int = prop["usage"]
		var is_script_var := (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0
		var is_editor_visible := (usage & PROPERTY_USAGE_EDITOR) != 0
		if is_script_var and is_editor_visible:
			if not seen_names.has(prop["name"]):
				seen_names[prop["name"]] = true
				result.append(prop)

	var script: Script = obj.get_script()
	if script:
		for prop in script.get_script_property_list():
			var usage: int = prop["usage"]
			var is_editor_visible := (usage & PROPERTY_USAGE_EDITOR) != 0
			var is_group_or_cat := (usage & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_CATEGORY | PROPERTY_USAGE_SUBGROUP)) != 0
			if is_editor_visible and not is_group_or_cat and prop["type"] != TYPE_NIL:
				if not seen_names.has(prop["name"]):
					seen_names[prop["name"]] = true
					result.append(prop)

	return result


# ==============================================================================
# PROPERTY EDITORS
# ==============================================================================

func _add_property_row(parent: VBoxContainer, obj: Object, prop: Dictionary, row_idx: int) -> void:
	var row_bg := PanelContainer.new()
	var bg_col := _col("dark_color_1") if row_idx % 2 == 0 else _col("dark_color_2")
	row_bg.add_theme_stylebox_override("panel", _make_panel_style(bg_col, 0, 6))
	parent.add_child(row_bg)

	var prop_name: String = prop["name"]
	var prop_type: int = prop["type"]
	var prop_hint: int = prop["hint"]
	var hint_string: String = prop["hint_string"]
	var current_val = obj.get(prop_name)

	# Arrays get a full-width collapsible container
	if prop_type == TYPE_ARRAY:
		var arr: Array = current_val if current_val is Array else []
		row_bg.add_child(_create_array_editor(obj, prop_name, arr))
		return

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _px(12))
	row_bg.add_child(row)

	var label := Label.new()
	label.text = prop_name.capitalize()
	label.tooltip_text = prop_name
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_stretch_ratio = 0.35
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(label)

	var editor_control := _create_value_editor(
		prop_type,
		prop_hint,
		hint_string,
		current_val,
		func(new_val):
			obj.set(prop_name, new_val)
			_mark_dirty()
	)

	if editor_control:
		editor_control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		editor_control.size_flags_stretch_ratio = 0.65
		row.add_child(editor_control)


func _create_value_editor(val_type: int, prop_hint: int, hint_string: String, current_val, on_change: Callable) -> Control:
	match val_type:
		TYPE_BOOL:
			var cb := CheckBox.new()
			cb.text = "On" if bool(current_val) else "Off"
			cb.button_pressed = bool(current_val)
			cb.toggled.connect(func(v: bool):
				cb.text = "On" if v else "Off"
				on_change.call(v)
			)
			return cb

		TYPE_INT:
			if prop_hint == PROPERTY_HINT_ENUM:
				var opt := OptionButton.new()
				var entries := hint_string.split(",")
				for i in range(entries.size()):
					var parts := entries[i].split(":")
					var enum_name := parts[0]
					var enum_val := int(parts[1]) if parts.size() > 1 else i
					opt.add_item(enum_name, enum_val)
				var sel_idx := opt.get_item_index(int(current_val))
				if sel_idx >= 0:
					opt.select(sel_idx)
				opt.item_selected.connect(func(idx: int): on_change.call(opt.get_item_id(idx)))
				return opt
			else:
				var spin := SpinBox.new()
				spin.step = 1
				spin.min_value = -1_000_000
				spin.max_value = 1_000_000
				spin.value = int(current_val) if current_val != null else 0
				spin.value_changed.connect(func(v: float): on_change.call(int(v)))
				return spin

		TYPE_FLOAT:
			var spin := SpinBox.new()
			spin.step = 0.01
			spin.min_value = -1_000_000.0
			spin.max_value = 1_000_000.0
			spin.value = float(current_val) if current_val != null else 0.0
			spin.value_changed.connect(func(v: float): on_change.call(v))
			return spin

		TYPE_STRING, TYPE_STRING_NAME:
			var le := LineEdit.new()
			le.text = str(current_val) if current_val != null else ""
			le.text_changed.connect(func(t: String):
				on_change.call(StringName(t) if val_type == TYPE_STRING_NAME else t)
			)
			return le

		TYPE_COLOR:
			var cp := ColorPickerButton.new()
			cp.color = current_val if current_val is Color else Color.WHITE
			cp.custom_minimum_size.x = _px(80)
			cp.color_changed.connect(func(c: Color): on_change.call(c))
			return cp

		TYPE_VECTOR2:
			var v2: Vector2 = current_val if current_val is Vector2 else Vector2.ZERO
			return _create_vector_editor(v2, 2, on_change)

		TYPE_VECTOR3:
			var v3: Vector3 = current_val if current_val is Vector3 else Vector3.ZERO
			return _create_vector_editor(v3, 3, on_change)

		TYPE_OBJECT:
			# 1. Resource picker (Godot native EditorResourcePicker)
			if prop_hint == PROPERTY_HINT_RESOURCE_TYPE or current_val is Resource:
				var picker := EditorResourcePicker.new()
				picker.base_type = hint_string if not hint_string.is_empty() else "Resource"
				if current_val is Resource:
					picker.edited_resource = current_val
				picker.resource_changed.connect(func(res: Resource): on_change.call(res))
				return picker

			# 2. Scene Node reference selector (e.g. @export var map: TileMapLayer)
			if _current_scene_root and (prop_hint == PROPERTY_HINT_NODE_TYPE or current_val is Node):
				return _create_node_selector(hint_string, current_val, on_change)

			var fallback_lbl := Label.new()
			fallback_lbl.text = str(current_val) if current_val != null else "<null>"
			fallback_lbl.add_theme_color_override("font_color", _col("font_disabled_color"))
			return fallback_lbl

		_:
			var le := LineEdit.new()
			le.text = var_to_str(current_val)
			le.tooltip_text = "Type: %s (Press Enter to apply)" % type_string(val_type)
			le.text_submitted.connect(func(t: String):
				var parsed = str_to_var(t)
				if parsed != null:
					on_change.call(parsed)
			)
			return le


func _create_node_selector(expected_class: String, current_val, on_change: Callable) -> OptionButton:
	var opt := OptionButton.new()
	opt.add_item("<Empty>")
	opt.set_item_metadata(0, null)

	var all_nodes: Array[Node] = []
	_collect_nodes(_current_scene_root, all_nodes)

	var selected_idx := 0
	var item_idx := 1
	for n in all_nodes:
		if not expected_class.is_empty() and not n.is_class(expected_class):
			continue
		var rel := str(_current_scene_root.get_path_to(n))
		opt.add_item("%s (%s)" % [n.name, rel])
		opt.set_item_metadata(item_idx, n)
		if n == current_val:
			selected_idx = item_idx
		item_idx += 1

	opt.select(selected_idx)
	opt.item_selected.connect(func(idx: int): on_change.call(opt.get_item_metadata(idx)))
	return opt


func _create_array_editor(obj: Object, prop_name: String, arr: Array) -> VBoxContainer:
	var wrapper := VBoxContainer.new()
	wrapper.add_theme_constant_override("separation", _px(6))

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", _px(8))
	wrapper.add_child(header)

	var toggle_btn := Button.new()
	toggle_btn.flat = true
	toggle_btn.text = "%s  (Array, Size %d)" % [prop_name.capitalize(), arr.size()]
	toggle_btn.icon = _get_icon("GuiTreeArrowDown")
	toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(toggle_btn)

	var add_btn := Button.new()
	add_btn.text = "Add Element"
	add_btn.icon = _get_icon("Add")
	header.add_child(add_btn)

	var items_box := VBoxContainer.new()
	items_box.add_theme_constant_override("separation", _px(4))
	wrapper.add_child(items_box)

	var rebuild_items := func(rebuild_fn: Callable):
		for c in items_box.get_children():
			c.queue_free()

		var cur_arr: Array = obj.get(prop_name)
		toggle_btn.text = "%s  (Array, Size %d)" % [prop_name.capitalize(), cur_arr.size()]

		var elem_builtin := cur_arr.get_typed_builtin()
		var elem_class := str(cur_arr.get_typed_class_name())

		for i in range(cur_arr.size()):
			var idx := i
			var item_row := HBoxContainer.new()
			item_row.add_theme_constant_override("separation", _px(8))
			items_box.add_child(item_row)

			var spacer := Control.new()
			spacer.custom_minimum_size.x = _px(16)
			item_row.add_child(spacer)

			var idx_lbl := Label.new()
			idx_lbl.text = "[%d]" % idx
			idx_lbl.custom_minimum_size.x = _px(36)
			idx_lbl.add_theme_color_override("font_color", _col("font_disabled_color"))
			item_row.add_child(idx_lbl)

			var val = cur_arr[idx]
			var val_type := elem_builtin if elem_builtin != TYPE_NIL else typeof(val)
			var hint := PROPERTY_HINT_RESOURCE_TYPE if (val_type == TYPE_OBJECT and ClassDB.is_parent_class(elem_class, "Resource")) else PROPERTY_HINT_NONE

			var ed := _create_value_editor(val_type, hint, elem_class, val, func(new_v):
				var a: Array = obj.get(prop_name)
				a[idx] = new_v
				obj.set(prop_name, a)
				_mark_dirty()
			)
			ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_row.add_child(ed)

			var rm_btn := Button.new()
			rm_btn.icon = _get_icon("Remove")
			rm_btn.tooltip_text = "Remove element"
			rm_btn.flat = true
			rm_btn.pressed.connect(func():
				var a: Array = obj.get(prop_name)
				a.remove_at(idx)
				obj.set(prop_name, a)
				_mark_dirty()
				rebuild_fn.call(rebuild_fn)
			)
			item_row.add_child(rm_btn)

	toggle_btn.pressed.connect(func():
		items_box.visible = not items_box.visible
		toggle_btn.icon = _get_icon("GuiTreeArrowDown") if items_box.visible else _get_icon("GuiTreeArrowRight")
	)

	add_btn.pressed.connect(func():
		var a: Array = obj.get(prop_name)
		a.append(_default_value_for_type(a.get_typed_builtin()))
		obj.set(prop_name, a)
		_mark_dirty()
		items_box.visible = true
		toggle_btn.icon = _get_icon("GuiTreeArrowDown")
		rebuild_items.call(rebuild_items)
	)

	rebuild_items.call(rebuild_items)
	return wrapper


func _default_value_for_type(t: int):
	match t:
		TYPE_BOOL: return false
		TYPE_INT: return 0
		TYPE_FLOAT: return 0.0
		TYPE_STRING: return ""
		TYPE_STRING_NAME: return &""
		TYPE_VECTOR2: return Vector2.ZERO
		TYPE_VECTOR3: return Vector3.ZERO
		TYPE_COLOR: return Color.WHITE
		TYPE_OBJECT: return null
		_: return 0


func _create_vector_editor(vec, dims: int, on_change: Callable) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", _px(6))
	var axes := ["X", "Y", "Z"]
	var colors := [
		_col("property_color_x", Color(0.95, 0.45, 0.45)),
		_col("property_color_y", Color(0.45, 0.9, 0.55)),
		_col("property_color_z", Color(0.45, 0.7, 0.98)),
	]
	var state := [vec]

	for i in range(dims):
		var axis_idx := i
		var axis_label := Label.new()
		axis_label.text = axes[axis_idx]
		axis_label.add_theme_color_override("font_color", colors[axis_idx])
		box.add_child(axis_label)

		var spin := SpinBox.new()
		spin.step = 0.01
		spin.min_value = -1_000_000.0
		spin.max_value = 1_000_000.0
		spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spin.value = vec[axis_idx]
		spin.value_changed.connect(func(v: float):
			var updated = state[0]
			updated[axis_idx] = v
			state[0] = updated
			on_change.call(updated)
		)
		box.add_child(spin)
	return box


func _add_empty_message(msg: String) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", _col("font_disabled_color"))
	_inspector_vbox.add_child(lbl)


# ==============================================================================
# SAVING & CLEANUP
# ==============================================================================

func _mark_dirty() -> void:
	if not _is_dirty:
		_is_dirty = true
		_save_button.text = "Save Changes *"


func _save_current() -> void:
	if _current_path.is_empty():
		return

	var err := OK
	if _current_resource:
		err = ResourceSaver.save(_current_resource, _current_path)
	elif _current_scene_root:
		var packed := PackedScene.new()
		err = packed.pack(_current_scene_root)
		if err == OK:
			err = ResourceSaver.save(packed, _current_path)

	if err == OK:
		_is_dirty = false
		_save_button.text = "Save Changes"
		_status_label.text = "Saved %s" % _current_path.get_file()
		EditorInterface.get_resource_filesystem().scan()
	else:
		_status_label.text = "Save error (%d)" % err


func _clear_current_target() -> void:
	for child in _inspector_vbox.get_children():
		child.queue_free()

	if is_instance_valid(_current_scene_root):
		_current_scene_root.queue_free()

	_current_scene_root = null
	_current_resource = null
	_current_path = ""
	_is_dirty = false
	_save_button.text = "Save Changes"
	_save_button.disabled = true
