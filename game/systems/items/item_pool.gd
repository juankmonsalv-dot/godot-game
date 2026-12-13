class_name ItemPool
extends Resource
## Catalog of the items that can show up during a run.

## Weight of each rarity when drawing items (common, uncommon, rare).
const RARITY_WEIGHTS: Array[float] = [6.0, 3.0, 1.0]

@export var items: Array[ItemData] = []


## Picks up to `count` different items, weighted by rarity, skipping any
## whose id is in `excluded_ids` (items the player already has) and any below
## `min_rarity` (boss rewards ask for rare ones).
func pick_random(count: int, rng: RandomNumberGenerator, excluded_ids: Array[StringName] = [],
		min_rarity: ItemData.Rarity = ItemData.Rarity.COMMON) -> Array[ItemData]:
	var candidates: Array[ItemData] = []
	for item: ItemData in items:
		if item != null and item.rarity >= min_rarity and not excluded_ids.has(item.id) and not candidates.has(item):
			candidates.append(item)
	var picked: Array[ItemData] = []
	while picked.size() < count and not candidates.is_empty():
		var total: float = 0.0
		for item: ItemData in candidates:
			total += RARITY_WEIGHTS[item.rarity]
		var roll: float = rng.randf() * total
		var index: int = candidates.size() - 1
		for i: int in candidates.size():
			roll -= RARITY_WEIGHTS[candidates[i].rarity]
			if roll < 0.0:
				index = i
				break
		picked.append(candidates[index])
		candidates.remove_at(index)
	return picked
