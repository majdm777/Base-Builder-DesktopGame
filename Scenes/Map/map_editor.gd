extends HexMap

var selected: TileDef
var selected_index := 0
var place_level := 0
var place_rotation := 0
var ghost: Node3D
var hover = null          # Vector2i or null
var label: Label
var panel: PanelContainer
var buttons: Array[Button] = []
var warn_mat: StandardMaterial3D


func _ready():
	super._ready()
	if tiles.is_empty():
		return
	make_warn_mat()
	build_ui()
	select_tile(0)
	mark_ramps()


# ---------- PALETTE ----------

func build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)

	label = Label.new()
	label.position = Vector2(230, 8)
	layer.add_child(label)

	panel = PanelContainer.new()
	panel.position = Vector2(8, 8)
	layer.add_child(panel)

	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(200, 400)
	panel.add_child(scroll)

	var box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	var group = ButtonGroup.new()
	for i in tiles.size():
		var b = Button.new()
		b.text = ("%d  " % (i + 1) if i < 9 else "") + String(tiles[i].id)
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE   # so keys never get eaten by buttons
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(select_tile.bind(i))
		box.add_child(b)
		buttons.append(b)


func select_tile(i: int):
	selected_index = clampi(i, 0, tiles.size() - 1)
	selected = tiles[selected_index]
	buttons[selected_index].set_pressed_no_signal(true)
	refresh_ghost()
	update_label()


func refresh_ghost():
	if ghost:
		ghost.queue_free()
	ghost = selected.scene.instantiate()
	add_child(ghost)
	ghost.visible = false


func update_label():
	label.text = "Tile: %s   Level: %d   Rotation: %d\nClick palette or 1-9 | Z / X prev / next | Q/E level | R rotate (Shift+R back) | LMB place | RMB reset | K save" % [selected.id, place_level, place_rotation]


# ---------- HOVER / PLACE ----------

func _process(_delta):
	if ghost == null:
		return
	var m = get_viewport().get_mouse_position()
	if panel.get_global_rect().has_point(m):
		hover = null
	else:
		hover = pick_hex(m)
	if hover == null:
		ghost.visible = false
		return
	ghost.visible = true
	ghost.position = hex_to_world(hover, place_level) + Vector3(0, 0.3, 0)
	ghost.rotation.y = place_rotation * deg_to_rad(60.0) + deg_to_rad(selected.angle_offset)


func pick_hex(mouse_pos: Vector2):
	var cam = get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from = cam.project_ray_origin(mouse_pos)
	var dir = cam.project_ray_normal(mouse_pos)
	for level in range(MAX_LEVEL, -1, -1):
		var plane_y = to_global(Vector3(0, level * LEVEL_HEIGHT, 0)).y
		var hit = Plane(Vector3.UP, plane_y).intersects_ray(from, dir)
		if hit == null:
			continue
		var coord = world_to_hex(to_local(hit))
		if cells.has(coord) and cells[coord].height == level:
			return coord
	return null


func place(coord: Vector2i):
	var c: HexCell = cells[coord]
	c.terrain = selected.id
	c.height = place_level
	c.rotation = place_rotation
	build_cell(coord)
	mark_ramps()


func reset_cell(coord: Vector2i):
	cells[coord] = HexCell.new()
	build_cell(coord)
	mark_ramps()


# ---------- RED WARNING ON BAD RAMPS ----------

func make_warn_mat():
	warn_mat = StandardMaterial3D.new()
	warn_mat.albedo_color = Color(1, 0, 0, 0.45)
	warn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	warn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func ramp_is_valid(coord: Vector2i) -> bool:
	var c: HexCell = cells[coord]
	var up = coord + DIRS[c.rotation]
	return cells.has(up) and cells[up].height == c.height + 1


func mark_ramps():
	for coord in cells:
		var c: HexCell = cells[coord]
		var def = tile_lookup.get(c.terrain)
		var bad = def != null and def.is_ramp and not ramp_is_valid(coord)
		for mi in nodes[coord].find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = warn_mat if bad else null


# ---------- INPUT ----------

func _unhandled_input(event):
	if selected == null:
		return
	if event is InputEventMouseButton and event.pressed and hover != null:
		if event.button_index == MOUSE_BUTTON_LEFT:
			place(hover)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			reset_cell(hover)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k = event.keycode
		if k >= KEY_1 and k <= KEY_9:
			if k - KEY_1 < tiles.size():
				select_tile(k - KEY_1)
		elif k == KEY_Z:
			select_tile(posmod(selected_index - 1, tiles.size()))
		elif k == KEY_X:
			select_tile(posmod(selected_index + 1, tiles.size()))
		elif k == KEY_Q:
			place_level = clampi(place_level - 1, 0, MAX_LEVEL)
		elif k == KEY_E:
			place_level = clampi(place_level + 1, 0, MAX_LEVEL)
		elif k == KEY_R:
			place_rotation = posmod(place_rotation + (-1 if event.shift_pressed else 1), 6)
		elif k == KEY_K:
			save_map()
		update_label()
