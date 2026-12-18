class_name RouteEffect
extends ItemEffect
## Items that change the route, the shop and the treasure/elite places
## (issue #74). The route half goes to every RunMap of the run (group
## RunMap.GROUP), the shop and loot half to the inventory (Shop and run.gd
## read it). Several items add up; multipliers multiply.

@export_group("Route")
## Beacons are captured this many times faster (1.3 = 30 % faster).
@export var beacon_speed_multiplier: float = 1.0
## At the start of every stage this many first portals show their place.
@export_range(0, 3) var stage_reveals: int = 0
## There is always a portal to a shop or a workshop.
@export var guarantee_service: bool = false
## Elite places added to every stage map (the current one too).
@export_range(0, 3) var extra_elites: int = 0
## Decision places added to every stage map; their events always offer a
## curse (Ecos del abismo).
@export_range(0, 3) var extra_decisions: int = 0
## The whole map is visible, but portals whose signal was not decoded lead
## to elites (Ojo del vacío).
@export var void_eye: bool = false

@export_group("Shop and loot")
## Every shop price is multiplied by this (1.1 = 10 % dearer).
@export var shop_price_multiplier: float = 1.0
## One shop item is free this many times per stage.
@export_range(0, 3) var free_shop_items_per_stage: int = 0
## Treasure places offer this many more items to choose from.
@export_range(0, 3) var treasure_bonus_items: int = 0
## Elite places give this many more items to choose from.
@export_range(0, 3) var elite_bonus_items: int = 0
## Every item choice after a wave (normal, elite, boss) shows this many more
## cards (ADN titánico).
@export_range(0, 3) var offer_bonus_items: int = 0


func attach(inventory: ItemInventory) -> void:
	if inventory == null:
		return
	inventory.shop_price_multiplier *= shop_price_multiplier
	inventory.free_shop_items_per_stage += free_shop_items_per_stage
	inventory.treasure_bonus_items += treasure_bonus_items
	inventory.elite_bonus_items += elite_bonus_items
	inventory.offer_bonus_items += offer_bonus_items
	if not inventory.is_inside_tree():
		return
	for node: Node in inventory.get_tree().get_nodes_in_group(RunMap.GROUP):
		var map: RunMap = node as RunMap
		if map != null:
			apply_to_map(map)


## The route part, on its own (tests can call it with a RunMap out of a run).
func apply_to_map(map: RunMap) -> void:
	map.beacon_speed *= beacon_speed_multiplier
	map.stage_reveals += stage_reveals
	if guarantee_service:
		map.guarantee_service = true
		map.ensure_service()
	if extra_elites > 0:
		map.extra_elites += extra_elites
		map.add_elites(extra_elites)
	if extra_decisions > 0:
		map.extra_decisions += extra_decisions
		map.add_decisions(extra_decisions)
	if void_eye:
		map.void_eye = true
		map.star_map_unlocked = true
