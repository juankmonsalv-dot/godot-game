class_name TalentNode
extends Resource
## One node of a ship's talent tree (meta progression). Bought with the
## profile's cores and kept as the unlock "talent:<ship>:<id>". Low power on
## purpose: most nodes are a small stat; the last one of each branch gives the
## ship its identity (Arsenal's is a variant of the weapon).
## ShipTalents applies the owned nodes at the start of the run.

enum Branch { HULL, ARSENAL, LOGISTICS }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var branch: Branch = Branch.HULL
## 1..3: a node needs the one before it in its branch.
@export_range(1, 3) var tier: int = 1
@export var cost: int = 10

@export_group("Stats")
@export var max_hp_add: int = 0
## Seconds added to the invulnerability after a hit.
@export var invulnerability_add: float = 0.0
@export var move_speed_multiplier: float = 1.0
@export var damage_multiplier: float = 1.0
@export var attack_speed_multiplier: float = 1.0
## Card energy regeneration (the ship's own multiplier is multiplied by it).
@export var energy_regen_multiplier: float = 1.0
## Money at the start of the run.
@export var start_money: int = 0

@export_group("Weapon")
## Permanent bullet change (weapon variants): not an item.
@export var projectile_modifier: ProjectileModifier

@export_group("Ability")
@export var ability_cooldown_multiplier: float = 1.0
## A number property of the ship's ability, or of its card effects
## (intangible_seconds, radius, seconds...), changed as value * mult + add.
@export var ability_property: StringName = &""
@export var ability_property_add: float = 0.0
@export var ability_property_multiplier: float = 1.0
