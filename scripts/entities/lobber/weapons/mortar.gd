class_name Mortar
extends LWeaponComponent

@export var arc_height: float = 120.0
@export var flight_time: float = 10.0

@export var telegraph_outline_color: Color = Color(1.0, 0.20, 0.20, 0.90)
@export var telegraph_fill_color: Color = Color(1.0, 0.15, 0.15, 0.30)
@export var telegraph_line_width: float = 2.0

var cell_drawer: CellDrawerEx
var m_owned_drawer: CellDrawerEx

func _fire() -> void:
	var proj = m_inst_projectile() as LParabolicArcProjectile

	var player: LPlayer = LPlayer.instance
	assert(player, "No player instance found")

	# TODO: add support for other friendly units
	var target_cell: Vector2i = player.current_cell

	proj.setup_arc(target_cell, global_position, arc_height, flight_time)
	add_child(proj)

	# Telegraph

	var highlight_id: StringName = StringName("mortar_%d" % proj.get_instance_id())
	var highlighted_cells: Array[Vector2i] = []
	highlighted_cells = MapManager.get_bordering_cells(target_cell, proj.area_of_impact)

	cell_drawer = m_resolve_cell_drawer()
	if cell_drawer:
		cell_drawer.set_highlight(highlight_id, highlighted_cells, telegraph_outline_color, telegraph_line_width, telegraph_fill_color)

	proj.impact.connect(
		func():
			if cell_drawer:
				cell_drawer.remove_highlight(highlight_id)
			pass
	)

func m_get_existing_cell_drawer() -> CellDrawerEx:
	if is_instance_valid(cell_drawer):
		return cell_drawer
	if m_parent is Lobber:
		var lobber := m_parent as Lobber
		if is_instance_valid(lobber.m_cell_drawer):
			return lobber.m_cell_drawer
	if is_instance_valid(m_owned_drawer):
		return m_owned_drawer
	return null

func m_resolve_cell_drawer() -> CellDrawerEx:
	var existing: CellDrawerEx = m_get_existing_cell_drawer()
	if existing:
		return existing

	if MapManager.has_map():
		m_owned_drawer = CellDrawerEx.new()
		m_owned_drawer.name = "SwarmTelegraphDrawer"
		m_owned_drawer.z_index = 50
		MapManager.current_map.add_child(m_owned_drawer)
		m_owned_drawer.target_layer = MapManager.current_map
		return m_owned_drawer

	return null
