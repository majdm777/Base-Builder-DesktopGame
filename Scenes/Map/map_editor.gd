extends HexMap

var tile_type: StringName = &"grass"
var place_level := 0
var place_rotation := 0
var ghost: Node3D
var hover = null          # Vector2i or null
var label: Label


func _ready():
	super._ready()        # loads or creates the map and builds it
	var layer = CanvasLayer.new()
	add_child(layer)
	label = Label.new()
	label.position = Vector2(12, 8)
	layer.add_child(label)
	refresh_ghost()
	update_label()


func refresh_ghost():
	if ghost:
		ghost.queue_free()
	var scene = grass_scene
	if tile_type == &"ramp" and ramp_scene != null:
		scene = ramp_scene
	ghost = scene.instantiate()
	add_child(ghost)
	ghost.visible = false


func update_label():
	label.text = "Tile: %s   Level: %d   Rotation: %d\n1 grass | 2 ramp | Q/E level | R rotate (Shift+R back) | LMB place | RMB reset | K save" % [tile_type, place_level, place_rotation]


func _process(_delta):
	hover = pick_hex(get_viewport().get_mouse_position())
	if hover == null:
		ghost.visible = false
		return
	ghost.visible = true
	# raised a little so it doesn't flicker against the tile underneath
	ghost.position = hex_to_world(hover, place_level) + Vector3(0, 0.3, 0)
	var extra := 0.0
	if tile_type == &"ramp":
		extra = ramp_angle_offset
	ghost.rotation.y = place_rotation * deg_to_rad(60.0) + deg_to_rad(extra)


# finds the hex under the mouse, checking the highest level first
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
	c.terrain = tile_type
	c.height = place_level
	c.rotation = place_rotation
	build_cell(coord)


func reset_cell(coord: Vector2i):
	cells[coord] = HexCell.new()
	build_cell(coord)


func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed and hover != null:
		if event.button_index == MOUSE_BUTTON_LEFT:
			place(hover)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			reset_cell(hover)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			tile_type = &"grass"
			refresh_ghost()
		elif event.keycode == KEY_2:
			tile_type = &"ramp"
			refresh_ghost()
		elif event.keycode == KEY_Q:
			place_level = clampi(place_level - 1, 0, MAX_LEVEL)
		elif event.keycode == KEY_E:
			place_level = clampi(place_level + 1, 0, MAX_LEVEL)
		elif event.keycode == KEY_R:
			var step = -1 if event.shift_pressed else 1
			place_rotation = posmod(place_rotation + step, 6)
		elif event.keycode == KEY_K:
			save_map()
		update_label()
