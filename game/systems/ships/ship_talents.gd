class_name ShipTalents
extends RefCounted
## Talent trees on the profile: which nodes a ship owns, buying them with
## cores, the free reset, and putting the owned nodes on the run's ship.
## Saved as Profile unlocks "talent:<ship id>:<node id>". `profile` is the
## Profile autoload (Node, so tests can pass their own).

const PREFIX: String = "talent:"


static func unlock_id(ship: ShipData, node: TalentNode) -> String:
	return "%s%s:%s" % [PREFIX, ship.id, node.id]


static func is_owned(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	return profile != null and profile.is_unlocked(unlock_id(ship, node))


## The node of `branch` and `tier`, or null.
static func get_tier_node(ship: ShipData, branch: int, tier: int) -> TalentNode:
	for node: TalentNode in ship.talents:
		if node != null and node.branch == branch and node.tier == tier:
			return node
	return null


static func get_owned(profile: Node, ship: ShipData) -> Array[TalentNode]:
	var owned: Array[TalentNode] = []
	if ship == null:
		return owned
	for node: TalentNode in ship.talents:
		if node != null and is_owned(profile, ship, node):
			owned.append(node)
	return owned


## Not owned yet, the node before it in its branch is, and there are cores.
static func can_buy(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	if profile == null or node == null or is_owned(profile, ship, node):
		return false
	if not is_reachable(profile, ship, node):
		return false
	return profile.get_cores() >= node.cost


## The previous node of the branch is owned (tier 1 always is reachable).
static func is_reachable(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	if node.tier <= 1:
		return true
	var previous: TalentNode = get_tier_node(ship, node.branch, node.tier - 1)
	return previous == null or is_owned(profile, ship, previous)


static func buy(profile: Node, ship: ShipData, node: TalentNode) -> bool:
	if not can_buy(profile, ship, node):
		return false
	if not profile.spend_cores(node.cost):
		return false
	profile.unlock(unlock_id(ship, node))
	profile.save_if_dirty()
	return true


## Cores spent on the ship's tree.
static func get_spent(profile: Node, ship: ShipData) -> int:
	var spent: int = 0
	for node: TalentNode in get_owned(profile, ship):
		spent += node.cost
	return spent


## Free reset: every node back, every core back. Returns the cores refunded.
static func reset(profile: Node, ship: ShipData) -> int:
	var refund: int = 0
	for node: TalentNode in get_owned(profile, ship):
		refund += node.cost
		profile.relock(unlock_id(ship, node))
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
		copy.damage *= node.damage_multiplier
		copy.attack_speed *= node.attack_speed_multiplier
		copy.energy_regen_multiplier *= node.energy_regen_multiplier
		if node.projectile_modifier != null:
			copy.projectile_modifiers.append(node.projectile_modifier)
		if ability != null:
			ability.cooldown *= node.ability_cooldown_multiplier
			if node.ability_property != &"":
				_tweak_ability(ability, node)
	return copy


static func _tweak_ability(ability: ShipAbility, node: TalentNode) -> void:
	var targets: Array[Object] = [ability]
	if ability is CardEffectsAbility:
		for effect: CardEffect in (ability as CardEffectsAbility).effects:
			targets.append(effect)
	for target: Object in targets:
		if target == null:
			continue
		var value: Variant = target.get(node.ability_property)
		if value is float or value is int:
			var changed: float = float(value) * node.ability_property_multiplier + node.ability_property_add
			target.set(node.ability_property, roundi(changed) if value is int else changed)
			return
