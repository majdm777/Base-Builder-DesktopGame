extends Control

# Called when the node enters the scene tree for the first time.
func _ready() -> void:

	pass# Replace with function body.func _process(delta: float) -> void:
func _process(delta: float) -> void:
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.






func _on_build_stock_pile_button_button_down() -> void:
	BuilderManager.SpawnStockPile()
	pass # Replace with function body.
func _on_build_wood_cutter_button_button_down() -> void:
	BuilderManager.SpawnWoodCutterHut()
	pass # Replace with function body.
func _on_build_stone_cutter_hut_button_down() -> void:
	BuilderManager.SpawnStoneCutterHut()
	pass # Replace with function body.
func _on_build_iron_cutter_hut_button_down() -> void:
	BuilderManager.spawn_ironmine_hut()
	pass # Replace with function body.


func _on_build_mill_button_down() -> void:
	BuilderManager.SpawnMill()
	pass # Replace with function body.
func _on_build_orchard_button_down() -> void:
	BuilderManager.SpawnOrchard()
	pass # Replace with function body.


func _on_build_house_button_down() -> void:
	BuilderManager.SpawnSmallHouse()
	pass # Replace with function body.



func _on_destory_mode_button_down() -> void:
	GameManager.Current_State = GameManager.State.destroying
	pass # Replace with function body.


func _on_build_farm_button_down() -> void:
	BuilderManager.SpawnFarm()
	pass # Replace with function body.


func _on_stone_mine_button_down() -> void:
	BuilderManager.SpawnStoneMine()
	pass # Replace with function body.


func _on_tree_plantation_button_down() -> void:
	BuilderManager.SpawnTreePlantation()
	pass # Replace with function body.


func _on_iron_mine_button_down() -> void:
	BuilderManager.SpawnIronMine()
	pass # Replace with function body.


func _on_church_button_down() -> void:
	BuilderManager.SpawnChurch()
	pass # Replace with function body.

func _on_shop_button_down() -> void:
	BuilderManager.SpawnShop()
	pass # Replace with function body.


func _on_bar_button_down() -> void:
	BuilderManager.SpawnBar()
	pass # Replace with function body.


func _on_build_house_2_button_down() -> void:
	BuilderManager.SpawnMediumHouse()
	pass # Replace with function body.


var enemy : PackedScene = ResourceLoader.load("res://Scenes/Enemies/enemy.tscn")
func _on_enemy_button_down() -> void:
	var temp = enemy.instantiate()
	BuilderManager.map_root.add_child(temp)
	temp.global_position = Vector3(100, 0, 100)
	pass # Replace with function body.


func _on_watch_tower_button_down() -> void:
	BuilderManager.SpawnWatchTower()
	pass # Replace with function body.


func _on_normal_post_button_down() -> void:
	BuilderManager.SpawnPost()
	pass # Replace with function body.

var soldier : PackedScene = ResourceLoader.load("res://Scenes/Soldiers/Knight.tscn")
func _on_soldier_button_down() -> void:
	var temp = soldier.instantiate()
	BuilderManager.map_root.add_child(temp)
	temp.global_position = Vector3(-100, 0, 100)
	pass # Replace with function body.


func _on_barracks_button_down() -> void:
	BuilderManager.SpawnBarracks()
	pass # Replace with function body.


func _on_wood_wall_button_down() -> void:
	BuilderManager.SpawnWoodWall()
	pass # Replace with function body.


func _on_wood_gate_button_down() -> void:
	BuilderManager.SpawnWoodGate()
	pass # Replace with function body.


func _on_stone_wall_button_down() -> void:
	BuilderManager.SpawnStoneWall()
	pass # Replace with function body.


func _on_stone_gate_button_down() -> void:
	BuilderManager.SpawnStoneGate()
	pass # Replace with function body.


func _on_stone_arch_button_down() -> void:
	BuilderManager.SpawnStoneArch()
	pass # Replace with function body.


func _on_stone_corner_tight_button_down() -> void:
	BuilderManager.SpawnTightCorner()
	pass # Replace with function body.


func _on_stone_corner_wide_button_down() -> void:
	BuilderManager.SpawnWideCorner()
	pass # Replace with function body.


func _on_archery_button_down() -> void:
	BuilderManager.SpawnArchery()
	pass # Replace with function body.


func _on_priority_post_button_down() -> void:
	BuilderManager.SpawnPriorityPost()
	pass # Replace with function body.


func _on_range_post_button_down() -> void:
	BuilderManager.SpawnRangePost()
	pass # Replace with function body.

func _on_catapult_tower_button_down() -> void:
	BuilderManager.SpawnCatapultTower()
	pass # Replace with function body.


func _on_hospital_button_down() -> void:
	BuilderManager.SpawnHospital()
	pass # Replace with function body.


func _on_water_mill_button_down() -> void:
	BuilderManager.SpawnWaterMill()
	pass # Replace with function body.


func _on_tower_button_down() -> void:
	BuilderManager.SpawnTower()
	pass # Replace with function body.
