class_name EchoBuild
extends Resource
## A winning build, kept so it can come back as a boss (El Eco): the ship, its
## items and the way it shot. Only plain values, so it fits in the profile.
##     var build: EchoBuild = EchoBuild.capture(ship, player, inventory.get_owned_ids())
## Contract: docs/architecture/contracts/meta.md

## Damage per second of the plain starting ship: a build's power is 1.0 there.
const BASE_DPS: float = 120.0
## Power doubles this many times from the weakest to the strongest Echo.
const POWER_DOUBLINGS: float = 5.0
const MAX_LEVEL: int = 5
const LASER_ITEM: StringName = &"beam_emitter"
const DRONE_ITEM: StringName = &"orbit_missiles"

@export var ship_id: StringName = &""
@export var ship_name: String = ""
@export var design: StringName = &"player"
## ShipAbility.id of the ship.
@export var ability: StringName = &""
@export var item_ids: Array[StringName] = []

@export_group("Ship")
@export var hull: int = 300
@export var shield: int = 0
@export var move_speed: float = 260.0

@export_group("Weapon")
@export var damage: float = 30.0
@export var attack_speed: float = 4.0
@export var count: int = 1
@export var barrels: int = 1
@export var spread_degrees: float = 0.0
@export var rear_shot: bool = false
@export var pierce: int = 0
@export var bounces: int = 0
@export var homing: float = 0.0
@export var fragments: int = 0
@export var chain_jumps: int = 0
@export var charged: bool = false
@export var crit_chance: float = 0.0
@export var crit_multiplier: float = 2.0
## Fires beams instead of bullets.
@export var laser: bool = false
## Some of its shots come from drones.
@export var drones: bool = false
## BulletBehavior kinds, and the one that moves the bullet (empty = straight).
@export var behaviors: Array[StringName] = []
@export var motion: StringName = &""


## The build `player` has right now. `ship` may be null (tests, plain player.tscn).
static func capture(ship: ShipData, player: Player, owned_ids: Array[StringName]) -> EchoBuild:
	var build := EchoBuild.new()
	if ship != null:
		build.ship_id = ship.id
		build.ship_name = ship.display_name
		build.design = ship.design
		build.ability = ship.ability.id if ship.ability != null else &""
	else:
		var body: ShipBody = player.get_node_or_null(^"Body") as ShipBody
		build.design = body.design if body != null else &"player"
		build.ship_id = build.design
		build.ship_name = "tu nave"
	for id: StringName in owned_ids:
		if not build.item_ids.has(id):
			build.item_ids.append(id)
	build.hull = player.max_hp
	build.shield = player.max_shield
	build.move_speed = player.move_speed
	build.attack_speed = player.attack_speed
	var stats: ProjectileStats = player.get_projectile_stats()
	build.damage = stats.damage
	build.count = stats.count
	build.barrels = maxi(1, stats.barrels)
	build.spread_degrees = stats.spread_degrees
	build.rear_shot = stats.rear_shot
	build.pierce = stats.pierce
	build.bounces = stats.bounces
	build.homing = stats.homing_turn_rate
	build.fragments = stats.fragments
	build.chain_jumps = stats.chain_jumps
	build.charged = stats.charge_time > 0.0
	build.crit_chance = stats.crit_chance
	build.crit_multiplier = stats.crit_multiplier
	for behavior: BulletBehavior in stats.behaviors:
		build.behaviors.append(behavior.get_kind())
	build.motion = stats.motion.get_kind() if stats.motion != null else &""
	build.laser = build.item_ids.has(LASER_ITEM)
	build.drones = build.item_ids.has(DRONE_ITEM) or build.ship_id == &"swarm"
	return build


func has_behavior(kind: StringName) -> bool:
	return behaviors.has(kind)


## How many times stronger than the plain starting ship it was.
func get_power() -> float:
	var crit: float = 1.0 + clampf(crit_chance, 0.0, 1.0) * maxf(0.0, crit_multiplier - 1.0)
	var dps: float = damage * attack_speed * float(count * barrels) * crit
	var synergies: int = behaviors.size()
	for has_it: bool in [rear_shot, pierce > 0, bounces > 0, homing > 0.0, fragments > 0, chain_jumps > 0, drones]:
		synergies += 1 if has_it else 0
	return maxf(0.0, dps / BASE_DPS) * (1.0 + 0.12 * float(synergies))


## 0 (barely a build) to 1 (completely broken): how hard its Echo is.
func get_strength() -> float:
	return clampf(log(maxf(1.0, get_power())) / log(2.0) / POWER_DOUBLINGS, 0.0, 1.0)


## The strength in steps, 1 to MAX_LEVEL, to show it.
func get_level() -> int:
	return 1 + roundi(get_strength() * float(MAX_LEVEL - 1))


## Its items, the rarest first. Items that no longer exist are left out.
func get_items() -> Array[ItemData]:
	var items: Array[ItemData] = []
	for entry: Dictionary in CodexCatalog.get_entries(CodexCatalog.ITEM):
		if item_ids.has(entry["id"]):
			items.append(entry["resource"] as ItemData)
	items.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.rarity > b.rarity)
	return items


func to_dict() -> Dictionary:
	var dict: Dictionary = {}
	for field: String in _fields():
		var value: Variant = get(field)
		if value is Array:
			dict[field] = (value as Array).map(func(id: StringName) -> String: return String(id))
		else:
			dict[field] = String(value) if value is StringName else value
	return dict


## Null when the data is not a build this version can fight.
static func from_dict(dict: Dictionary) -> EchoBuild:
	var build := EchoBuild.new()
	for field: String in build._fields():
		if not dict.has(field):
			continue
		var value: Variant = dict[field]
		match typeof(build.get(field)):
			TYPE_ARRAY:
				if value is Array:
					var ids: Array[StringName] = []
					for id: Variant in value:
						ids.append(StringName(str(id)))
					build.set(field, ids)
			TYPE_STRING, TYPE_STRING_NAME:
				build.set(field, str(value))
			_:
				if value is float or value is int or value is bool:
					build.set(field, value)  # JSON numbers are floats; the field's type converts them
	if build.ship_id == &"" or not ShipDesigns.has_design(build.design):
		return null
	return build


func _fields() -> PackedStringArray:
	var names := PackedStringArray()
	for property: Dictionary in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_STORAGE:
			names.append(property.name)
	return names
