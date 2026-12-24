class_name HexMap
extends Node3D

@export var tiles: Array[TileDef] = []
var tile_lookup := {}   # id -> TileDef
@export var map_width := 32         # size for a NEW map (or a resize, see below)
@export var map_height := 32
@export var resize_to_export_size := false   # tick once to grow/crop the saved map, then untick

const MAX_LEVEL := 2
const TILE_WIDTH := 20.0        # across the flats (x direction)
const SIZE := 11.547005         # hex radius = TILE_WIDTH / sqrt(3)
const LEVEL_HEIGHT := 10.0      # one level = tile thickness
const MAP_PATH := "res://maps/map.json"
const FORMAT_VERSION := 2       # v1 = one tile per hex, v2 = one tile per level per hex
const DIRS = [Vector2i(1,0), Vector2i(1,-1), Vector2i(0,-1),
			  Vector2i(-1,0), Vector2i(-1,1), Vector2i(0,1)]

var cells := {}   # Vector2i(q, r) -> HexCell
var nodes := {}   # Vector3i(q, r, level) -> spawned tile node


func _ready():
	if tiles.is_empty():
		push_error("Add at least one TileDef to the Tiles array")
		return
	for t in tiles:
		tile_lookup[t.id] = t

	var want_w = map_width
	var want_h = map_height
	if load_map():   # this sets map_width/map_height from the file
		if resize_to_export_size and (want_w != map_width or want_h != map_height):
			resize_map(want_w, want_h)
			save_map()
	else:
		new_map(want_w, want_h)
		save_map()
	check_map()
	build_map()


# ---------- DATA ----------

# pointy-top, rectangular map: grid (col, row) -> axial (q, r)
func offset_to_axial(col: int, row: int) -> Vector2i:
	return Vector2i(col - floori(row / 2.0), row)


# a brand new hex starts with the first palette tile on level 0
func make_default_cell() -> HexCell:
	var c := HexCell.new()
	c.set_tile(0, tiles[0].id, 0)
	return c


func new_map(w: int, h: int):
	cells.clear()
	map_width = w
	map_height = h
	for row in h:
		for col in w:
			cells[offset_to_axial(col, row)] = make_default_cell()


# grows or crops the map; existing cells keep their data
func resize_map(w: int, h: int):
	var keep := {}
	for row in h:
		for col in w:
			var coord = offset_to_axial(col, row)
			keep[coord] = true
			if not cells.has(coord):
				cells[coord] = make_default_cell()
	for coord in cells.keys():
		if not keep.has(coord):
			cells.erase(coord)
	map_width = w
	map_height = h
	print("Resized to ", w, "x", h)


func save_map():
	var data := {"version": FORMAT_VERSION, "width": map_width, "height": map_height, "cells": {}}
	for coord in cells:
		var c: HexCell = cells[coord]
		var slots := {}
		for level in HexCell.LEVELS:
			if c.has_tile(level):
				slots[str(level)] = {"terrain": String(c.terrain[level]), "rotation": c.rot[level]}
		data["cells"]["%d,%d" % [coord.x, coord.y]] = {"tiles": slots}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://maps"))
	var f = FileAccess.open(MAP_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	print("Map saved")


func load_map() -> bool:
	if not FileAccess.file_exists(MAP_PATH):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		print("Saved map is unreadable, starting a new one")
		return false
	var version := int(parsed.get("version", 0))
	if version != 1 and version != FORMAT_VERSION:
		print("Saved map is an unknown format, starting a new one")
		return false

	cells.clear()
	map_width = int(parsed["width"])
	map_height = int(parsed["height"])
	for key in parsed["cells"]:
		var p = key.split(",")
		var d = parsed["cells"][key]
		var cell := HexCell.new()
		if version == 1:
			# old format: one tile per hex, its height becomes its level slot
			var level := clampi(int(d["height"]), 0, MAX_LEVEL)
			cell.set_tile(level, StringName(d["terrain"]), int(d.get("rotation", 0)))
		else:
			for lv in d["tiles"]:
				var level := int(lv)
				if level < 0 or level > MAX_LEVEL:
					continue
				var t = d["tiles"][lv]
				cell.set_tile(level, StringName(t["terrain"]), int(t.get("rotation", 0)))
		cells[Vector2i(int(p[0]), int(p[1]))] = cell
	print("Loaded map ", map_width, "x", map_height, " (format v", version, ")")
	if version == 1:
		print("Converted from format v1, it will be saved as v2 on the next save (K)")
	return true


func check_map():
	var a = hex_to_world(Vector2i(0, 0), 0)
	var d_east = a.distance_to(hex_to_world(Vector2i(1, 0), 0))
	var d_se = a.distance_to(hex_to_world(Vector2i(0, 1), 0))
	print("hexes: ", cells.size(), "  neighbor distances: ", d_east, " / ", d_se, "  (both should be 20)")


# ---------- BUILDER ----------

func build_map():
	for n in nodes.values():
		n.queue_free()
	nodes.clear()
	for coord in cells:
		build_cell(coord)


# rebuilds every level of one hex
func build_cell(coord: Vector2i):
	for level in HexCell.LEVELS:
		build_tile(coord, level)


# rebuilds one slot: removes the old node, spawns a new one if the slot has a tile
func build_tile(coord: Vector2i, level: int):
	var key := Vector3i(coord.x, coord.y, level)
	if nodes.has(key):
		nodes[key].queue_free()
		nodes.erase(key)

	var cell: HexCell = cells[coord]
	if not cell.has_tile(level):
		return

	var def: TileDef = tile_lookup.get(cell.terrain[level])
	if def == null:
		def = tiles[0]   # unknown type in the file: fall back to the first tile

	var tile = def.scene.instantiate()
	add_child(tile)
	tile.position = hex_to_world(coord, level)
	tile.rotation.y = cell.rot[level] * deg_to_rad(60.0) + deg_to_rad(def.angle_offset)
	nodes[key] = tile


# pointy-top layout; matches the model (20 wide across the flats along x)
func hex_to_world(coord: Vector2i, level: int) -> Vector3:
	var x = TILE_WIDTH * (coord.x + coord.y / 2.0)
	var z = SIZE * 1.5 * coord.y
	return Vector3(x, level * LEVEL_HEIGHT, z) + map_offset()

func world_to_hex(p: Vector3) -> Vector2i:
	p = p - map_offset()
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



func map_offset() -> Vector3:
	return -Vector3(TILE_WIDTH * 0.5 * (map_width - 1) + TILE_WIDTH * 0.25,
					0.0,
					SIZE * 0.75 * (map_height - 1))
