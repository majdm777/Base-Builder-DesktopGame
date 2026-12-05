class_name TileDef
extends Resource

@export var id: StringName = &"grass"   # what the map file stores for this tile
@export var scene: PackedScene
@export var angle_offset := 0.0         # degrees, per-tile calibration
@export var is_ramp := false            # ticks the ramp validity check
