class_name StarMapEffect
extends ItemEffect
## Star map: the run map shows every node (RunMap.star_map_unlocked). What
## that looks like is up to the map screen.


func attach(inventory: ItemInventory) -> void:
	if inventory == null or not inventory.is_inside_tree():
		return
	for map: Node in inventory.get_tree().get_nodes_in_group(RunMap.GROUP):
		map.set(&"star_map_unlocked", true)
