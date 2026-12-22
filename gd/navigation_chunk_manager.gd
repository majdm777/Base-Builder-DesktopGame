extends Node

# Autoload "NavChunks".
#
# When a building is placed or removed:
#   await NavChunks.rebake_affected_chunks(building_aabb)
#
# building_aabb is in world space. Only the GROUND regions are rebaked,
# since buildings stand on ground (road and water regions never change at runtime).
# The chunk layout (origin and size) is read from the Navigation node, where
# chunk_grid_generator.gd stores it, so the numbers are never typed twice.

var map_min := Vector2.ZERO
var chunk_size := Vector2(100.0, 100.0)

var navigation_node: Node
var chunks: Dictionary = {}          # Vector2i -> NavigationRegion3D (ground regions only)
var _baking: Dictionary = {}         # Vector2i -> bool, chunks currently baking
var _pending: Dictionary = {}        # Vector2i -> bool, another bake was requested mid-bake

func _ready() -> void:
	navigation_node = get_tree().current_scene.find_child("Navigation", true, false)
	if navigation_node == null:
		push_error("NavChunks: no node named 'Navigation' found under the current scene.")
		return
	if navigation_node.has_meta("chunk_origin") and navigation_node.has_meta("chunk_size"):
		map_min = navigation_node.get_meta("chunk_origin")
		chunk_size = navigation_node.get_meta("chunk_size")
	else:
		push_error("NavChunks: the Navigation node has no chunk_origin/chunk_size, run chunk_grid_generator.gd again.")
		return
	for child in navigation_node.get_children():
		if child is NavigationRegion3D and child.name.begins_with("ground_"):
			var parts := child.name.trim_prefix("ground_").split("_")
			var coord := Vector2i(int(parts[0]), int(parts[1]))
			chunks[coord] = child
			child.bake_finished.connect(_on_chunk_bake_finished.bind(coord))

func _world_to_chunk_coord(world_pos: Vector3) -> Vector2i:
	var col := int(floor((world_pos.x - map_min.x) / chunk_size.x))
	var row := int(floor((world_pos.z - map_min.y) / chunk_size.y))
	return Vector2i(col, row)

func rebake_affected_chunks(building_aabb: AABB) -> void:
	var min_coord := _world_to_chunk_coord(building_aabb.position)
	var max_coord := _world_to_chunk_coord(building_aabb.position + building_aabb.size)

	# Sequential on purpose: a building spanning multiple chunks waits for
	# each chunk's bake in turn rather than firing them all in parallel.
	for col in range(min_coord.x, max_coord.x + 1):
		for row in range(min_coord.y, max_coord.y + 1):
			await _bake_chunk_and_wait(Vector2i(col, row))

func _bake_chunk_and_wait(coord: Vector2i) -> void:
	if not chunks.has(coord):
		return
	var region: NavigationRegion3D = chunks[coord]

	if _baking.get(coord, false):
		# Already baking - mark that another pass is needed once it's done,
		# then wait for that follow-up bake (not the one already in flight,
		# which may not include the geometry change we're here for).
		_pending[coord] = true
		await region.bake_finished
		if _baking.get(coord, false):
			await region.bake_finished
		return

	_baking[coord] = true
	region.bake_navigation_mesh(true)  # async, off the main thread
	await region.bake_finished

func _on_chunk_bake_finished(coord: Vector2i) -> void:
	_baking[coord] = false
	if _pending.get(coord, false):
		_pending[coord] = false
		_baking[coord] = true
		chunks[coord].bake_navigation_mesh(true)
