class_name TileDef
extends Resource

@export var id: StringName = &"grass"   # what the map file stores for this tile
@export var scene: PackedScene
@export var angle_offset := 0.0         # degrees, per-tile calibration
@export var is_ramp := false            # ticks the ramp validity check
@export var buildable := true           # untick for road, water, river, bridge, ramp...
@export var tags: Array[StringName] = []   # what this tile is: &"road", &"water", &"river"... (buildings can require one)
@export_group("Navigation")
@export var nav_ground := true    # citizens can walk on it
@export var nav_road := false     # carts can drive on it
@export var nav_water := false    # ships can sail on it
