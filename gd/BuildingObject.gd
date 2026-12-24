class_name BuildingObject
extends StaticBody3D
signal building_spawned

@export var Max_Health :float = 100.0
@export_enum("none", "road", "water", "river") var required_tile : String = "none"
var Health : float

@export var WoodCost : int
@export var StoneCost : int
@export var IronCost : int 
@export var GoldCost : float 

@export var PopulationCost : int
@export var IncreasePopcap : bool = false
@export var IncreaseCapAmount := 0


@export var wood_capacity : int = 0
@export var stone_capacity : int = 0
@export var iron_capacity : int = 0
@export var gold_capacity : int = 0
@export var food_capacity : int = 0

var object : Array 
var ActiveBuildableObject : bool
var spawned : bool = false
@export var SpawnActor : bool = false
@export var Actor : PackedScene

const INFO_COMMON := preload("res://Scenes/Interface/info_common.tscn")

@export var display_name : String = "Building"
@export var can_demolish : bool = true     # turn off on the castle
var info_common = Node

var CurrentActor
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Health = Max_Health
	$Area.area_entered.connect(_on_area_area_entered)
	$Area.area_exited.connect(_on_area_area_exited)
	pass # Replace with function body.

var run_once :bool = true
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

func runSpawn():
	if SpawnActor:
		CurrentActor = Actor.instantiate()
		CurrentActor.Hut = self
		await get_tree().create_timer(2).timeout
		get_tree().root.add_child(CurrentActor)
		CurrentActor.global_position = $SpawnPoint.global_position
		var nav_map: RID = CurrentActor.get_world_3d().navigation_map
		var closest_point: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, $SpawnPoint.global_position)
	if IncreasePopcap:
		GameManager.MaxPopulation += IncreaseCapAmount
	ResourceManager._on_spawn_object(self)
	spawned = true
	building_spawned.emit()

func run_despawn():
	if SpawnActor and CurrentActor:
		if CurrentActor.Name:
			GameManager.Workers[CurrentActor.Name] -= 1
			if GameManager.Workers[CurrentActor.Name] < 0:
				GameManager.Workers[CurrentActor.Name] = 0
		CurrentActor.queue_free()
	GameManager.AvlPopulation += PopulationCost
	if IncreaseCapAmount:
		GameManager.MaxPopulation -= IncreaseCapAmount
	ResourceManager._on_despawn_object(self)
	queue_free()

func _on_area_area_entered(area: Area3D) -> void:
	if area.name != "Area":
		return 
	if(ActiveBuildableObject):
		BuilderManager.AbleToBuild = false
		object.append(area)
	pass # Replace with function body.


func _on_area_area_exited(area: Area3D) -> void:
	if ActiveBuildableObject:
		if not object.has(area):
			return  # was never tracked, nothing to remove
		object.erase(area)
		if object.size() <= 0:
			BuilderManager.AbleToBuild = true
			

func _damage(value : int , entity : Node3D) -> bool:
	Health -= value
	if Health <= 0:
		run_despawn()
		return false
	return true

func build_info(container: Control) -> void:
	info_common = INFO_COMMON.instantiate()
	container.add_child(info_common)
	if self is BuildingObject:
		info_common.setup(self)
	else:
		print("NO")

func update_info() -> void:
	if is_instance_valid(info_common):
		info_common.update()

func demolish() -> void:
	var aabb := BuilderManager._building_world_aabb(self)   # capture before it is freed
	run_despawn()
	BuilderManager._handle_navchunk(aabb) 

func _get_SpawnPoint() -> Vector3:
	var sp = get_node_or_null("SpawnPoint")
	return sp.global_position if sp else global_position

func requirement_met() -> bool:
	if required_tile == "none":
		return true
	var shape := get_node("CollisionShape3D") as CollisionShape3D
	return MapGrid.check_requirement(shape, required_tile, get_node_or_null("RequirementMarker"))
