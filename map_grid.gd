extends Node

# Add as an Autoload named "MapGrid" (Project Settings > Autoload).
# It reads the exported tiles (group "map_tile") and answers one question:
# "can a building stand on this footprint, and at what height?"

const TILE_WIDTH := 20.0
const SIZE := 11.547005
const LEVEL_HEIGHT := 10.0
const SAMPLE_STEP := 4.0     # footprint sample spacing, well below the hex size
const EDGE_INSET := 0.1      # keeps edge samples from landing in a neighbouring hex

# Vector2i(q, r) -> {"level": int, "y": float, "buildable": bool}   (top tile of each hex)
var top := {}
var _offset := Vector3.ZERO
var _built := false
var _warned := false


# true when the exported map is in the scene
func has_map() -> bool:
	if not _built:
		rebuild()
	return _built


# call again if the map scene is replaced or re-exported while the game runs
func rebuild() -> void:
	top.clear()
	_built = false
	var tiles := get_tree().get_nodes_in_group("map_tile")
	if tiles.is_empty():
		return

	# The map's world offset comes from any one tile: its position minus
	# where its coord/level would sit with no offset.
	var first: Node3D = tiles[0]
	_offset = first.global_position - _raw(first.get_meta("coord"), int(first.get_meta("level", 0)))

	for t in tiles:
		var coord: Vector2i = t.get_meta("coord")
		var level := int(t.get_meta("level", 0))
		if not t.has_meta("buildable") and not _warned:
			_warned = true
			push_warning("MapGrid: tiles have no 'buildable' meta, re-export the map with B. Treating them as buildable.")
		if top.has(coord) and top[coord]["level"] >= level:
			continue
		top[coord] = {
			"level": level,
			"y": t.global_position.y,
			"buildable": bool(t.get_meta("buildable", true)) and level == 0,   # buildings: level 0 only
			"tags": t.get_meta("tags", [])}
	_built = true


# ok = every hex under the footprint has a buildable top tile, all on the same level
# y  = world height of the tile under the footprint's centre (where the building should sit),
#      reported even when ok is false; has_y is false only when no tile is under the footprint at all
func check_footprint(shape_node: CollisionShape3D) -> Dictionary:
	var fail := {"ok": false, "y": 0.0, "has_y": false}
	if not has_map() or shape_node == null or shape_node.shape == null:
		return fail

	var local_aabb := shape_node.shape.get_debug_mesh().get_aabb()
	var xf := shape_node.global_transform
	var scale := xf.basis.get_scale()
	var nx := maxi(1, ceili(local_aabb.size.x * scale.x / SAMPLE_STEP))
	var nz := maxi(1, ceili(local_aabb.size.z * scale.z / SAMPLE_STEP))
	var cy := local_aabb.position.y + local_aabb.size.y * 0.5
	var x0 := local_aabb.position.x + EDGE_INSET
	var z0 := local_aabb.position.z + EDGE_INSET
	var w := maxf(local_aabb.size.x - EDGE_INSET * 2.0, 0.0)
	var d := maxf(local_aabb.size.z - EDGE_INSET * 2.0, 0.0)

	var ok := true
	var level := -1
	var highest_y := 0.0
	var found := false
	for i in nx + 1:
		for j in nz + 1:
			var lp := Vector3(x0 + w * float(i) / nx, cy, z0 + d * float(j) / nz)
			var info = top.get(world_to_hex(xf * lp))
			if info == null:
				ok = false
				continue
			if not found or info["y"] > highest_y:
				highest_y = info["y"]
				found = true
			if not info["buildable"]:
				ok = false
			if level == -1:
				level = info["level"]
			elif info["level"] != level:
				ok = false

	# the building sits at the height of the tile under its centre, even when blocked
	var c := local_aabb.get_center()
	var centre = top.get(world_to_hex(xf * Vector3(c.x, cy, c.z)))
	if centre != null:
		return {"ok": ok, "y": centre["y"], "has_y": true}
	return {"ok": ok, "y": highest_y, "has_y": found}


# ---------- tile requirements (building must be next to a road, river...) ----------

const DIRS := [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
			   Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


func hex_has_tag(coord: Vector2i, tag: String) -> bool:
	var info = top.get(coord)
	return info != null and tag in info["tags"]


# With a marker: the hex under the marker must have the tag (the marker turns with the building).
# Without one: a hex touching the footprint must have the tag.
func check_requirement(shape_node: CollisionShape3D, tag: String, marker: Node3D = null) -> bool:
	if not has_map():
		return true
	if marker != null:
		return hex_has_tag(world_to_hex(marker.global_position), tag)
	var footprint := _footprint_hexes(shape_node)
	for coord in footprint:
		for dir in DIRS:
			var n: Vector2i = coord + dir
			if not footprint.has(n) and hex_has_tag(n, tag):
				return true
	return false


# every hex under the building's collision shape, as a set
func _footprint_hexes(shape_node: CollisionShape3D) -> Dictionary:
	var result := {}
	if shape_node == null or shape_node.shape == null:
		return result
	var local_aabb := shape_node.shape.get_debug_mesh().get_aabb()
	var xf := shape_node.global_transform
	var scale := xf.basis.get_scale()
	var nx := maxi(1, ceili(local_aabb.size.x * scale.x / SAMPLE_STEP))
	var nz := maxi(1, ceili(local_aabb.size.z * scale.z / SAMPLE_STEP))
	var cy := local_aabb.position.y + local_aabb.size.y * 0.5
	var x0 := local_aabb.position.x + EDGE_INSET
	var z0 := local_aabb.position.z + EDGE_INSET
	var w := maxf(local_aabb.size.x - EDGE_INSET * 2.0, 0.0)
	var d := maxf(local_aabb.size.z - EDGE_INSET * 2.0, 0.0)
	for i in nx + 1:
		for j in nz + 1:
			var lp := Vector3(x0 + w * float(i) / nx, cy, z0 + d * float(j) / nz)
			result[world_to_hex(xf * lp)] = true
	return result


# ---------- hex math (same as HexMap, offset taken from the exported tiles) ----------

func _raw(coord: Vector2i, level: int) -> Vector3:
	return Vector3(TILE_WIDTH * (coord.x + coord.y / 2.0), level * LEVEL_HEIGHT, SIZE * 1.5 * coord.y)


func world_to_hex(p: Vector3) -> Vector2i:
	p = p - _offset
	var q = (sqrt(3.0) / 3.0 * p.x - p.z / 3.0) / SIZE
	var r = (2.0 / 3.0 * p.z) / SIZE
	var s = -q - r
	var rq = roundf(q)
	var rr = roundf(r)
	var rs = roundf(s)
	var dq = absf(rq - q)
	var dr = absf(rr - r)
	var ds = absf(rs - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(int(rq), int(rr))
