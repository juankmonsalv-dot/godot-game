class_name ItemPool
extends Resource
## Catalog of the items that can show up during a run.
##
## Drawing works in two steps (docs/design/item_rarity.md): first a rarity
## tier is rolled with the tier weights, then one item of that tier is taken
## at random. So the weights are the chance of each TIER, no matter how many
## items it has. If the rolled tier has nothing left, it goes one tier down
## (never below min_rarity); if nothing is left below, it goes up.

const LEGENDARY: int = ItemData.Rarity.LEGENDARY

## Default weight of each tier (filler, upgrade, key, legendary).
@export var rarity_weights: PackedFloat32Array = PackedFloat32Array([60.0, 28.0, 10.0, 2.0])
## Optional weights per stage: entry 0 = stage 1, entry 1 = stage 2...
## Stages without an entry use rarity_weights. Each entry has 4 numbers.
@export var stage_rarity_weights: Array[PackedFloat32Array] = []
## Boss rewards and "Botín de jefe": only key or legendary items.
@export var boss_rarity_weights: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 75.0, 25.0])
@export var items: Array[ItemData] = []
## Item ids (StringName -> true) that never show up in offers: items the
## profile has not unlocked yet (Profile.get_locked_ids("item:")). Set by the
## run when it starts and cleared when it ends; empty = every item is in.
var locked_ids: Dictionary = {}


## Weights used on `stage` (1-based). Stage 0 or unknown = rarity_weights.
func get_weights(stage: int = 0) -> PackedFloat32Array:
	var index: int = stage - 1
	if index >= 0 and index < stage_rarity_weights.size() and stage_rarity_weights[index].size() > 0:
		return stage_rarity_weights[index]
	return rarity_weights


func is_locked(id: StringName) -> bool:
	return locked_ids.has(id)


## Items that can show up now (catalog minus locked_ids), in catalog order.
func get_available_items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item: ItemData in items:
		if item != null and not locked_ids.has(item.id):
			result.append(item)
	return result


## Items of one tier, in catalog order (locked ones included).
func get_items_of_rarity(tier: int) -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item: ItemData in items:
		if item != null and item.rarity == tier:
			result.append(item)
	return result


## Picks up to `count` different items, skipping any whose id is in
## `excluded_ids` (items the player already has), any locked (locked_ids) and
## any below `min_rarity`.
## `stage` chooses the tier weights. At most `max_legendary` legendaries.
func pick_random(count: int, rng: RandomNumberGenerator, excluded_ids: Array[StringName] = [],
		min_rarity: ItemData.Rarity = ItemData.Rarity.FILLER, stage: int = 0,
		max_legendary: int = 1) -> Array[ItemData]:
	return pick_weighted(count, rng, get_weights(stage), excluded_ids, min_rarity, max_legendary)


## Boss reward: key or legendary items (boss_rarity_weights).
func pick_boss(count: int, rng: RandomNumberGenerator, excluded_ids: Array[StringName] = [],
		max_legendary: int = 1) -> Array[ItemData]:
	return pick_weighted(count, rng, boss_rarity_weights, excluded_ids, ItemData.Rarity.KEY, max_legendary)


## Same as pick_random with explicit tier weights.
func pick_weighted(count: int, rng: RandomNumberGenerator, weights: PackedFloat32Array,
		excluded_ids: Array[StringName] = [], min_rarity: int = 0, max_legendary: int = 1) -> Array[ItemData]:
	var picked: Array[ItemData] = []
	if count <= 0:
		return picked
	var tier_count: int = ItemData.Rarity.size()
	var low: int = clampi(min_rarity, 0, tier_count - 1)
	# Candidates grouped by tier (small arrays, built per call: offers are rare).
	var tiers: Array[Array] = []
	tiers.resize(tier_count)
	for t: int in tier_count:
		tiers[t] = []
	for item: ItemData in items:
		if item == null or item.rarity < low or excluded_ids.has(item.id) or locked_ids.has(item.id):
			continue
		var bucket: Array = tiers[clampi(item.rarity, 0, tier_count - 1)]
		if not bucket.has(item):
			bucket.append(item)
	var legendaries_left: int = max_legendary
	while picked.size() < count:
		if legendaries_left <= 0:
			tiers[LEGENDARY].clear()
		var tier: int = _find_tier(_roll_tier(rng, weights, low, tier_count), tiers, low)
		if tier < 0:
			break
		var bucket: Array = tiers[tier]
		var index: int = rng.randi_range(0, bucket.size() - 1)
		picked.append(bucket[index])
		bucket.remove_at(index)
		if tier == LEGENDARY:
			legendaries_left -= 1
	return picked


## Rolls a tier between `low` and the top with `weights`. All zero = `low`.
func _roll_tier(rng: RandomNumberGenerator, weights: PackedFloat32Array, low: int, tier_count: int) -> int:
	var total: float = 0.0
	for t: int in range(low, tier_count):
		total += _weight(weights, t)
	if total <= 0.0:
		return low
	var roll: float = rng.randf() * total
	for t: int in range(low, tier_count):
		roll -= _weight(weights, t)
		if roll < 0.0:
			return t
	return tier_count - 1


## The rolled tier if it has items; else the nearest one below (down to
## `low`), else the nearest one above. -1 when nothing is left.
func _find_tier(rolled: int, tiers: Array[Array], low: int) -> int:
	for t: int in range(rolled, low - 1, -1):
		if not tiers[t].is_empty():
			return t
	for t: int in range(rolled + 1, tiers.size()):
		if not tiers[t].is_empty():
			return t
	return -1


func _weight(weights: PackedFloat32Array, tier: int) -> float:
	return maxf(0.0, weights[tier]) if tier < weights.size() else 0.0
