class_name ItemPool
extends Resource
## Catalog of the items that can show up during a run.
##
## Drawing works in two steps: first a rarity tier is rolled with the tier
## weights (only tiers that still have items left count), then one item of that
## tier is taken at random. So the weights are the chance of each TIER, no
## matter how many items it has: a big common pool does not make legendaries
## rarer, and adding one legendary does not make legendaries more frequent.

## Default weight of each tier (common, uncommon, rare, legendary).
@export var rarity_weights: PackedFloat32Array = PackedFloat32Array([60.0, 28.0, 10.0, 2.0])
## Optional weights per stage: entry 0 = stage 1, entry 1 = stage 2...
## Stages without an entry use rarity_weights. Each entry has 4 numbers.
@export var stage_rarity_weights: Array[PackedFloat32Array] = []
@export var items: Array[ItemData] = []

## Weights used on `stage` (1-based). Stage 0 or unknown = rarity_weights.
func get_weights(stage: int = 0) -> PackedFloat32Array:
	var index: int = stage - 1
	if index >= 0 and index < stage_rarity_weights.size() and stage_rarity_weights[index].size() > 0:
		return stage_rarity_weights[index]
	return rarity_weights


## Items of one tier, in catalog order.
func get_items_of_rarity(tier: int) -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item: ItemData in items:
		if item != null and item.rarity == tier:
			result.append(item)
	return result


## Picks up to `count` different items, skipping any whose id is in
## `excluded_ids` (items the player already has) and any below `min_rarity`
## (boss rewards ask for rare ones). `stage` chooses the tier weights.
func pick_random(count: int, rng: RandomNumberGenerator, excluded_ids: Array[StringName] = [],
		min_rarity: ItemData.Rarity = ItemData.Rarity.COMMON, stage: int = 0) -> Array[ItemData]:
	var picked: Array[ItemData] = []
	if count <= 0:
		return picked
	var weights: PackedFloat32Array = get_weights(stage)
	var tier_count: int = ItemData.Rarity.size()
	# Candidates grouped by tier (small arrays, rebuilt per call: offers are rare).
	var tiers: Array[Array] = []
	tiers.resize(tier_count)
	for t: int in tier_count:
		tiers[t] = []
	for item: ItemData in items:
		if item == null or item.rarity < min_rarity or excluded_ids.has(item.id):
			continue
		var bucket: Array = tiers[clampi(item.rarity, 0, tier_count - 1)]
		if not bucket.has(item):
			bucket.append(item)
	while picked.size() < count:
		var total: float = 0.0
		for t: int in tier_count:
			if not tiers[t].is_empty():
				total += _weight(weights, t)
		var tier: int = -1
		if total > 0.0:
			var roll: float = rng.randf() * total
			for t: int in tier_count:
				if tiers[t].is_empty():
					continue
				tier = t
				roll -= _weight(weights, t)
				if roll < 0.0:
					break
		else:
			# Every tier left has weight 0: fall back to the lowest one left.
			for t: int in tier_count:
				if not tiers[t].is_empty():
					tier = t
					break
		if tier < 0:
			break
		var bucket: Array = tiers[tier]
		var index: int = rng.randi_range(0, bucket.size() - 1)
		picked.append(bucket[index])
		bucket.remove_at(index)
	return picked


func _weight(weights: PackedFloat32Array, tier: int) -> float:
	return maxf(0.0, weights[tier]) if tier < weights.size() else 0.0
