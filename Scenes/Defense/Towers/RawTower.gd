class_name Tower
extends BuildingDefense

@onready var CATAPULTTOWER = Packed_Scene.CatapultTower
@onready var ARCHERYTOWER = Packed_Scene.ArcheryTower
@onready var CANONTOWER = Packed_Scene.CanonTower
#@onreadt var TRAPTOWER = Packed_Scene.TrapTower
const TOWER_CARD = preload("res://Scenes/Interface/tower_card.tscn")
var tower_card



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	super()
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	super(delta)
	pass


#===================Upgrade Tower==========================

func get_upgrades() -> Dictionary:
	return {
		"archery": ARCHERYTOWER,
		"catapult": CATAPULTTOWER,
		"canon": CANONTOWER,
		#"trap": TRAPTOWER,
	}
func _apply_upgrade(upgrade: PackedScene) -> void:
	print("called")
	# also stops a second click while the swap is happening (spawned is cleared below)
	if upgrade == null or not spawned:
		print("1")
		return

	var new_tower := upgrade.instantiate() as BuildingDefense
	if new_tower == null:
		push_error("Tower: the upgrade scene's root is not a BuildingDefense")
		return

	# materials only (the new scene's own costs), no refund for the raw tower
	if not BuilderManager.Can_Afford(new_tower):
		new_tower.free()
		print("cant afford")
		return
	BuilderManager.charge_object(new_tower)

	# from this moment the raw tower no longer counts as a defense:
	# remaining_spots becomes 0 and it stops shooting
	spawned = false

	# the new tower: same spot, same rotation, solid like a placed building, full health
	new_tower.collision_layer = 1
	new_tower.collision_mask = 1
	get_parent().add_child(new_tower)
	new_tower.global_position = global_position
	new_tower.global_rotation = global_rotation

	# garrisoned soldiers move over. Soldiers still walking here (incoming) are not copied:
	# their target is about to be freed, so they go Idle and pick a post again by themselves.
	_clean_occupants()
	for s in occupants:
		new_tower.occupants.append(s)
		if "current_target" in s:
			s.current_target = new_tower
	occupants.clear()

	# if the new type holds fewer soldiers, the extras are released
	while new_tower.occupants.size() > new_tower.capacity:
		var extra = new_tower.occupants.pop_back()
		if is_instance_valid(extra):
			extra.on_post_lost()

	# quiet removal: give back the storage capacity only (no population, no actor, no soldier release),
	# and no navmesh rebake because the footprint is the same
	ResourceManager._on_despawn_object(self)

	new_tower.runSpawn()
	new_tower.spawned = true
	BuilderManager.select(new_tower)   # the info panel switches to the new tower
	queue_free()


#=========================INFO_PANEL========================================

	
func build_info(container: Control) -> void:
	super(container)
	tower_card = TOWER_CARD.instantiate()
	container.add_child(tower_card)
	tower_card.setup(self)
	pass
 
func update_info() -> void:
	super()
	if is_instance_valid(tower_card):
		tower_card.update()
