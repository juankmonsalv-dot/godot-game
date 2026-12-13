extends Node
## Manual test (F6): the real run, starting with the items of `starting_items`
## already picked up, so floor effects and the economy show from floor 1.
## Edit the list in the inspector to try other combinations.

@export var starting_items: Array[ItemData] = []
## Money to start with (Interés compuesto pays 10 % of it each floor).
@export var starting_money: int = 100

@onready var _inventory: ItemInventory = $Run/ItemInventory


func _ready() -> void:
	# The run already reset GameState in its own _ready (children go first).
	GameState.add_loot(starting_money, 0)
	for item: ItemData in starting_items:
		_inventory.add_item(item)
