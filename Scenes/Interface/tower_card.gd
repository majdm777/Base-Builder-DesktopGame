extends PanelContainer

var Tower : Node

const TOWER_CARDS = {
	"archery": "ArcherTower",
	"catapult": "CatapultTower",
	"canon": "Canon Tower",
	"trap": "Trap Tower"
}
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func setup(tower : Node):
	Tower = tower
	var upgrades : Dictionary = Tower.get_upgrades()
	for key in upgrades:
		var scene : PackedScene = upgrades[key]
		if scene == null or not TOWER_CARDS.has(key):
			continue
		var card = $VBoxContainer.get_node(TOWER_CARDS[key])

		# read the costs off the scene's own exports, then throw the instance away
		var obj = scene.instantiate()
		var costs := {"wood": obj.WoodCost, "stone": obj.StoneCost, "iron": obj.IronCost}
		obj.free()

		for resource in costs:
			var label = card.find_child(resource, true, false) as Label
			if label:
				label.text = str(resource) + ": " + str(costs[resource])
	
func update():
	return 

func _on_archery_tower_button_down() -> void:
	Tower._apply_upgrade(Tower.ARCHERYTOWER)
	pass # Replace with function body.


func _on_catapult_upgrade_button_down() -> void:
	Tower._apply_upgrade(Tower.CATAPULTTOWER)
	pass # Replace with function body.


func _on_canon_upgrade_button_down() -> void:
	Tower._apply_upgrade(Tower.CANONTOWER)
	pass # Replace with function body.


func _on_trap_upgrade_button_down() -> void:
	pass # Replace with function body.
