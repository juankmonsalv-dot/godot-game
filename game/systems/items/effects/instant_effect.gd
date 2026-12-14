class_name InstantEffect
extends ItemEffect
## Happens once, the moment the item is picked up (repair, money, minerals).
## The item still counts as owned and shows in the HUD.

## Hull repaired (0 = none).
@export var heal: int = 0
## Repairs the whole hull.
@export var full_heal: bool = false
@export var money: int = 0
@export var minerals: int = 0
@export var color: Color = Color(0.4, 1.0, 0.5, 1.0)


func attach(inventory: ItemInventory) -> void:
	var player: Player = inventory.player
	if player != null and not player.is_dead:
		if full_heal:
			player.heal(player.max_hp)
		elif heal > 0:
			player.heal(heal)
	if money != 0 or minerals != 0:
		# By path, not the GameState identifier: see ScrapField._collect().
		var game_state: Node = inventory.get_node_or_null(^"/root/GameState")
		if game_state != null:
			game_state.call(&"add_loot", money, minerals)
