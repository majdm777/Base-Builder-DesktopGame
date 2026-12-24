class_name Tower
extends BuildingDefense

@onready var CATAPULTTOWER = Packed_Scene.CatapultTower
@onready var ARCHERYTOWER = Packed_Scene.ArcheryTower
#@onready var CANONTOWER = Packed_Scene.CanonTower
#@onreadt var TRAPTOWER = Packed_Scene.TrapTower
const TOWER_CARD = preload("res://Scenes/Interface/tower_card.tscn")
var tower_card
const COSTS := [
	{"name": "archery", "wood": 10, "stone": 6, "iron": 3},
	{"name": "catapult", "wood": 6, "stone": 10, "iron": 3},
	{"name": "canon", "wood": 3, "stone": 6, "iron": 10},
	{"name": "trap", "wood": 10, "stone": 3, "iron": 6},
]


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	super()
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	super(delta)
	pass


func _apply_upgrade(upgrade : PackedScene):
	pass
	
	
# _INFO=PANEL
	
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
