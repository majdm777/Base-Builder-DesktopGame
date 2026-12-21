class_name HexCell
extends RefCounted

# One hex of the table: up to one tile per level (0, 1, 2).
# An empty slot has terrain == &"".

const LEVELS := 3   # keep equal to HexMap.MAX_LEVEL + 1

var terrain: Array[StringName] = [&"", &"", &""]
var rot: Array[int] = [0, 0, 0]


func has_tile(level: int) -> bool:
	return level >= 0 and level < LEVELS and terrain[level] != &""


func set_tile(level: int, id: StringName, rotation: int) -> void:
	terrain[level] = id
	rot[level] = rotation


func clear_tile(level: int) -> void:
	terrain[level] = &""
	rot[level] = 0


func is_empty() -> bool:
	for level in LEVELS:
		if terrain[level] != &"":
			return false
	return true
