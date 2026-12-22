class_name ShipTalents
extends RefCounted
## Talent trees on the profile, WoW style: 3 branches of 5 rows, nodes with
## ranks. A row opens with ROW_REQUIREMENTS cores spent in its branch, and a
## ship takes at most CAP cores in all (a whole tree costs far more: go deep in
## one branch, a little in the others). Saved as Profile unlocks
## "talent:<ship id>:<node id>:<rank>". Free reset. `profile` is the Profile
## autoload (Node, so tests can pass their own).

const PREFIX: String = "talent:"
## Cores a ship can put in its tree.
const CAP: int = 80
## Cores spent in the branch to open row n (index n - 1).
const ROW_REQUIREMENTS: PackedInt32Array = [0, 10, 20, 30, 40]
const ROWS: int = 5
## Old tree (3 nodes per branch, ids ending in _1/_2/_3): cost by tier, refunded.
const LEGACY_COSTS: Dictionary = {"1": 5, "2": 10, "3": 20}


static func unlock_id(ship: ShipData, node: TalentNode, rank: int = 1) -> String:
	return "%s%s:%s:%d" % [PREFIX, ship.id, node.id, rank]


static func get_rank(profile: Node, ship: ShipData, node: TalentNode) -> int:
	if profile == null or node == null:
		return 0
	var rank: int = 0
	while rank < node.max_rank and profile.is_unlocked(unlock_id(ship, node, rank + 1)):
		rank += 1
	return rank


static func is_owned(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	return get_rank(profile, ship, node) > 0


static func is_maxed(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	return get_rank(profile, ship, node) >= node.max_rank


## The nodes of `branch` and row `tier`, by column.
static func get_row(ship: ShipData, branch: int, tier: int) -> Array[TalentNode]:
	var row: Array[TalentNode] = []
	for node: TalentNode in ship.talents:
		if node != null and node.branch == branch and node.tier == tier:
			row.append(node)
	row.sort_custom(func(a: TalentNode, b: TalentNode) -> bool: return a.column < b.column)
	return row


## The first node of `branch` and row `tier`, or null.
static func get_tier_node(ship: ShipData, branch: int, tier: int) -> TalentNode:
	var row: Array[TalentNode] = get_row(ship, branch, tier)
	return row[0] if not row.is_empty() else null


## One entry per owned rank (a node with 2 ranks is in the list twice), so
## the stats stack by rank.
static func get_owned(profile: Node, ship: ShipData) -> Array[TalentNode]:
	var owned: Array[TalentNode] = []
	if ship == null:
		return owned
	for node: TalentNode in ship.talents:
		if node == null:
			continue
		for rank: int in get_rank(profile, ship, node):
			owned.append(node)
	return owned


## Ranks in the whole tree (for the "x/y" on the ship card).
static func get_max_ranks(ship: ShipData) -> int:
	var total: int = 0
	for node: TalentNode in ship.talents:
		if node != null:
			total += node.max_rank
	return total


## Cores the whole tree would cost (more than CAP on purpose).
static func get_full_cost(ship: ShipData, branch: int = -1) -> int:
	var total: int = 0
	for node: TalentNode in ship.talents:
		if node != null and (branch < 0 or node.branch == branch):
			total += node.cost * node.max_rank
	return total


## Cores spent on the ship's tree (or only in `branch`).
static func get_spent(profile: Node, ship: ShipData, branch: int = -1) -> int:
	var spent: int = 0
	for node: TalentNode in get_owned(profile, ship):
		if branch < 0 or node.branch == branch:
			spent += node.cost
	return spent


static func row_requirement(tier: int) -> int:
	return ROW_REQUIREMENTS[clampi(tier - 1, 0, ROW_REQUIREMENTS.size() - 1)]


## Its row is open: enough cores spent in the branch.
static func is_reachable(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	return get_spent(profile, ship, node.branch) >= row_requirement(node.tier)


## The owned node that excludes `node` (same `choice`), or null.
static func get_owned_rival(profile: Node, ship: ShipData, node: TalentNode) -> TalentNode:
	if node.choice == &"":
		return null
	for other: TalentNode in ship.talents:
		if other != null and other != node and other.choice == node.choice and is_owned(profile, ship, other):
			return other
	return null


## Cores that come back when `node` replaces its rival.
static func _rival_refund(profile: Node, ship: ShipData, node: TalentNode) -> int:
	var rival: TalentNode = get_owned_rival(profile, ship, node)
	return rival.cost * get_rank(profile, ship, rival) if rival != null else 0


## Next rank fits under CAP.
static func fits_cap(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	return get_spent(profile, ship) - _rival_refund(profile, ship, node) + node.cost <= CAP


## The branch keeps every owned row open without the last rank of `node`:
## each owned row needs its requirement spent in the rows above it.
static func can_refund_rank(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	if profile == null or node == null or not is_owned(profile, ship, node):
		return false
	var by_row: PackedInt32Array = []
	by_row.resize(ROWS + 1)
	for owned: TalentNode in get_owned(profile, ship):
		if owned.branch == node.branch:
			by_row[owned.tier] += owned.cost
	by_row[node.tier] -= node.cost
	var above: int = 0
	for tier: int in range(1, ROWS + 1):
		if by_row[tier] > 0 and above < row_requirement(tier):
			return false
		above += by_row[tier]
	return true


## Gives back the last rank of `node` and its cores (free, like the reset).
static func refund_rank(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	if not can_refund_rank(profile, ship, node):
		return false
	profile.relock(unlock_id(ship, node, get_rank(profile, ship, node)))
	profile.add_cores(node.cost)
	profile.save_if_dirty()
	return true


## A rank left, its row open, room under CAP, and the cores to pay.
static func can_buy(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	if profile == null or node == null or is_maxed(profile, ship, node):
		return false
	if not is_reachable(profile, ship, node) or not fits_cap(profile, ship, node):
		return false
	return profile.get_cores() + _rival_refund(profile, ship, node) >= node.cost


## Buys the next rank of `node`. An owned rival (`choice`) is given back first.
static func buy(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	if not can_buy(profile, ship, node):
		return false
	var rank: int = get_rank(profile, ship, node) + 1
	var rival: TalentNode = get_owned_rival(profile, ship, node)
	if rival != null:
		profile.add_cores(_rival_refund(profile, ship, node))
		for owned: int in range(get_rank(profile, ship, rival), 0, -1):
			profile.relock(unlock_id(ship, rival, owned))
	if not profile.spend_cores(node.cost):
		return false
	profile.unlock(unlock_id(ship, node, rank))
	profile.save_if_dirty()
	return true


## Free reset: every rank back, every core back. Returns the cores refunded.
static func reset(profile: Node, ship: ShipData) -> int:
	var refund: int = 0
	for node: TalentNode in ship.talents:
		if node == null:
			continue
		for rank: int in range(get_rank(profile, ship, node), 0, -1):
			refund += node.cost
			profile.relock(unlock_id(ship, node, rank))
	if refund > 0:
		profile.add_cores(refund)
		profile.save_if_dirty()
	return refund


## Old tree unlocks ("talent:<ship>:<node>", no rank) are taken back and their
## cores refunded. Returns the cores refunded.
static func refund_legacy(profile: Node) -> int:
	if profile == null:
		return 0
	var refund: int = 0
	for unlock: String in profile.get_unlocks(PREFIX):
		var parts: PackedStringArray = unlock.split(":")
		if parts.size() != 3:
			continue
		refund += int(LEGACY_COSTS.get(parts[2].get_slice("_", parts[2].get_slice_count("_") - 1), 0))
		profile.relock(unlock)
	if refund > 0:
		profile.add_cores(refund)
	profile.save_if_dirty()
	return refund


static func get_start_money(nodes: Array[TalentNode]) -> int:
	var money: int = 0
	for node: TalentNode in nodes:
		money += node.start_money
	return money


## Stats of the ship with its nodes (a copy: the catalog .tres stays as it is).
static func apply_to_ship(ship: ShipData, nodes: Array[TalentNode]) -> ShipData:
	if nodes.is_empty():
		return ship
	var copy: ShipData = ship.duplicate() as ShipData
	copy.projectile_modifiers = ship.projectile_modifiers.duplicate()
	var ability: ShipAbility = null
	if ship.ability != null:
		ability = ship.ability.duplicate() as ShipAbility
		if ability is CardEffectsAbility:
			var effects: Array[CardEffect] = []
			for effect: CardEffect in (ability as CardEffectsAbility).effects:
				effects.append(effect.duplicate() as CardEffect if effect != null else null)
			(ability as CardEffectsAbility).effects = effects
	copy.ability = ability
	for node: TalentNode in nodes:
		copy.max_hp += node.max_hp_add
		copy.invulnerability_time += node.invulnerability_add
		copy.move_speed *= node.move_speed_multiplier
		copy.acceleration *= node.acceleration_multiplier
		copy.damage *= node.damage_multiplier
		copy.attack_speed *= node.attack_speed_multiplier
		copy.energy_regen_multiplier *= node.energy_regen_multiplier
		if node.projectile_modifier != null:
			copy.projectile_modifiers.append(node.projectile_modifier)
		if node.attachment_property != &"":
			copy.attachment_talents.append(node)
		if ability != null:
			ability.cooldown *= node.ability_cooldown_multiplier
			if node.ability_property != &"":
				_tweak_ability(ability, node)
	return copy


## The half of the nodes that needs the run: player stats and item-like effects
## (one per owned rank). Call it after ShipLoadout.apply().
static func attach_effects(nodes: Array[TalentNode], inventory: ItemInventory) -> void:
	if inventory == null or inventory.player == null:
		return
	for node: TalentNode in nodes:
		for modifier: StatModifier in node.stat_modifiers:
			modifier.apply(inventory.player)
		for effect: ItemEffect in node.effects:
			if effect != null:
				effect.attach(inventory)


## Changes a new attachment before it enters the tree (ShipLoadout).
static func tweak_attachment(attachment: Node, nodes: Array[TalentNode]) -> void:
	for node: TalentNode in nodes:
		_change_number(attachment, node.attachment_property, node.attachment_property_multiplier,
				node.attachment_property_add)


static func _tweak_ability(ability: ShipAbility, node: TalentNode) -> void:
	var targets: Array[Object] = [ability]
	if ability is CardEffectsAbility:
		for effect: CardEffect in (ability as CardEffectsAbility).effects:
			targets.append(effect)
	for target: Object in targets:
		if _change_number(target, node.ability_property, node.ability_property_multiplier,
				node.ability_property_add):
			return


## False when `target` has no number called `property`.
static func _change_number(target: Object, property: StringName, multiplier: float, add: float) -> bool:
	if target == null:
		return false
	var value: Variant = target.get(property)
	if not (value is float or value is int):
		return false
	var changed: float = float(value) * multiplier + add
	target.set(property, roundi(changed) if value is int else changed)
	return true
