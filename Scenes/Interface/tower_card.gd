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
	for cost in Tower.COSTS:
		var card = $VBoxContainer.get_node(TOWER_CARDS[cost["name"]])
		for resource in ["wood", "stone", "iron"]:
			var label = card.find_child(resource, true, false) as Label
			if label:
				label.text =str(resource) + ": " + str(cost[resource])
	pass
	
func update():
	return 

func _on_archery_tower_button_down() -> void:
	pass # Replace with function body.


func _on_catapult_upgrade_button_down() -> void:
	pass # Replace with function body.


func _on_canon_upgrade_button_down() -> void:
	pass # Replace with function body.


func _on_trap_upgrade_button_down() -> void:
	pass # Replace with function body.
