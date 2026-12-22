@tool
extends EditorScript

# Run from the Script Editor (open it, then Editor > Run, or Ctrl+Shift+X)
# while the scene that holds the "Navigation" node AND the instanced map_built.tscn
# is the open scene. Re-run it every time the map is re-exported (B in the editor).
#
# For every chunk it makes up to three regions, each on its own navigation layer:
#   ground (layer bit 1)  baked from group "nav_geometry"  (tiles with nav_ground + rocks, trees, buildings)
#   road   (layer bit 2)  baked from group "nav_road"      (tiles with nav_road)
#   water  (layer bit 4)  baked from group "nav_water"     (tiles with nav_water)

# ---- chunk layout ----
const CHUNK_SIZE := Vector2(100.0, 100.0)  # chunk width/depth (edge chunks may be smaller)
const HEX_RADIUS := 11.6                   # a bit more than the hex radius (11.547)
const BAKE_BORDER := 1.0                   # overlap between neighbouring chunks
const BORDER_SIZE := 2.0                   # navmesh border_size, same as before
const CHUNK_Y := 0.0                       # world Y of the chunk nodes
const BAKE_Y_MIN := -2.0                   # local Y where the bake volume starts (just below level 0)
const BAKE_HEIGHT := 12.0                  # level 0 only (floor at 0) plus room for buildings and trees

# ---- navmesh settings shared by every kind ----
const CELL_SIZE := 0.25                    # must match the project's navigation cell size (default 0.25)
const CELL_HEIGHT := 0.25
const MAX_CLIMB := 1.0                     # far below one level (10), so only ramps change level
const MAX_SLOPE := 40.0                    # degrees: allows ramps, not the sides of raised tiles

# ---- one entry per kind of mover ----
# radius/height for road and water are placeholders until carts and ships exist
const KINDS := [
	{"name": "ground", "group": "nav_geometry", "bit": 1, "radius": 0.5, "height": 2.2,
	 "parsed": NavigationMesh.PARSED_GEOMETRY_BOTH},
	{"name": "road", "group": "nav_road", "bit": 2, "radius": 1.0, "height": 2.2,
	 "parsed": NavigationMesh.PARSED_GEOMETRY_MESH_INSTANCES},
	{"name": "water", "group": "nav_water", "bit": 4, "radius": 2.0, "height": 2.2,
	 "parsed": NavigationMesh.PARSED_GEOMETRY_MESH_INSTANCES},
]


func _run() -> void:
	var scene_root := get_scene()
	if scene_root == null:
		push_error("Open the scene with the Navigation node and the map first, then run this script.")
		return

	var nav_parent: Node = scene_root.find_child("Navigation", true, false)
	if nav_parent == null:
		push_error("No node named 'Navigation' found under '%s'." % scene_root.name)
		return

	# all exported map tiles in the open scene
	var tiles := []
	for n in scene_root.find_children("*", "Node3D", true, false):
		if n.is_in_group("map_tile"):
			tiles.append(n)
	if tiles.is_empty():
		push_error("No tiles in group 'map_tile' found. Instance map_built.tscn in this scene (export with B first).")
		return

	# map bounds from the tile positions
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var warned := false
	for t in tiles:
		var p: Vector3 = t.global_position
		lo.x = minf(lo.x, p.x)
		lo.y = minf(lo.y, p.z)
		hi.x = maxf(hi.x, p.x)
		hi.y = maxf(hi.y, p.z)
		# a parent in "nav_geometry" would pull every tile into the ground bake, water included
		if not warned and not t.is_in_group("nav_geometry") and _ancestor_in_group(t, "nav_geometry"):
			warned = true
			push_warning("A parent of the map tiles is in group 'nav_geometry', so tiles without nav_ground (water...) will still be baked as ground. Take that parent out of the group.")
	lo -= Vector2(HEX_RADIUS, HEX_RADIUS)
	hi += Vector2(HEX_RADIUS, HEX_RADIUS)
	var map_size := hi - lo

	# clear previously generated chunks so this is safely re-runnable
	for child in nav_parent.get_children():
		var n := String(child.name)
		if n.begins_with("chunk_") or n.begins_with("ground_") or n.begins_with("road_") or n.begins_with("water_"):
			nav_parent.remove_child(child)
			child.queue_free()

	# NavChunks reads these at runtime, so the numbers are never typed twice
	nav_parent.set_meta("chunk_origin", lo)
	nav_parent.set_meta("chunk_size", CHUNK_SIZE)

	var counts := {"ground": 0, "road": 0, "water": 0}
	var col := 0
	var x := lo.x
	while x < lo.x + map_size.x - 0.001:
		var w := minf(CHUNK_SIZE.x, lo.x + map_size.x - x)
		var row := 0
		var z := lo.y
		while z < lo.y + map_size.y - 0.001:
			var d := minf(CHUNK_SIZE.y, lo.y + map_size.y - z)
			for kind in KINDS:
				if _chunk_has_tiles(tiles, kind["group"], x, z, w, d):
					_make_region(scene_root, nav_parent, kind, col, row, x, z, w, d)
					counts[kind["name"]] += 1
			z += d
			row += 1
		x += w
		col += 1

	print("Chunks generated and baked: ", counts)
	print("Chunk origin ", lo, " chunk size ", CHUNK_SIZE, ". Save the scene (Ctrl+S).")


func _make_region(scene_root: Node, nav_parent: Node, kind: Dictionary, col: int, row: int,
		x: float, z: float, w: float, d: float) -> void:
	var region := NavigationRegion3D.new()
	region.name = "%s_%d_%d" % [kind["name"], col, row]
	region.use_edge_connections = true
	region.navigation_layers = kind["bit"]
	nav_parent.add_child(region)
	region.owner = scene_root
	region.position = Vector3(x, CHUNK_Y, z)

	var navmesh := NavigationMesh.new()
	navmesh.cell_size = CELL_SIZE
	navmesh.cell_height = CELL_HEIGHT
	navmesh.agent_height = kind["height"]
	navmesh.agent_radius = kind["radius"]
	navmesh.agent_max_climb = MAX_CLIMB
	navmesh.agent_max_slope = MAX_SLOPE
	navmesh.border_size = BORDER_SIZE
	navmesh.geometry_parsed_geometry_type = kind["parsed"]
	navmesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	navmesh.geometry_source_group_name = kind["group"]
	navmesh.filter_baking_aabb = AABB(
		Vector3(-BAKE_BORDER, BAKE_Y_MIN, -BAKE_BORDER),
		Vector3(w + BAKE_BORDER * 2.0, BAKE_HEIGHT, d + BAKE_BORDER * 2.0))
	region.navigation_mesh = navmesh

	# baked now so the data is saved into the scene (terrain only;
	# buildings are added later by NavChunks at runtime)
	region.bake_navigation_mesh(false)


# does any map tile of this kind lie in (or just next to) the chunk?
func _chunk_has_tiles(tiles: Array, group: String, x: float, z: float, w: float, d: float) -> bool:
	var rect := Rect2(Vector2(x, z), Vector2(w, d)).grow(HEX_RADIUS + BAKE_BORDER)
	for t in tiles:
		if t.is_in_group(group) and rect.has_point(Vector2(t.global_position.x, t.global_position.z)):
			return true
	return false


func _ancestor_in_group(node: Node, group: String) -> bool:
	var p := node.get_parent()
	while p != null:
		if p.is_in_group(group):
			return true
		p = p.get_parent()
	return false
