class_name TalentNode
extends Resource
## One node of a ship's talent tree (meta progression), WoW style: rows that
## open with the cores spent in the branch, nodes with ranks. Each rank is
## bought with `cost` cores and kept as the unlock "talent:<ship>:<id>:<rank>".
## Every stat below is per rank (added or multiplied once per owned rank).
## Low power on purpose; the last row (the capstone) is the ship's own node.
## ShipTalents applies the owned ranks at the start of the run.

enum Branch { HULL, ARSENAL, LOGISTICS }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Picture: assets/textures/talents/<icon>.png (tools/talents/generate_icons.py).
@export var icon: StringName = &""
@export var branch: Branch = Branch.HULL
## Row 1..5 of the branch; it opens with ShipTalents.ROW_REQUIREMENTS cores
## spent in the branch.
@export_range(1, 5) var tier: int = 1
## Column 0..2 of the row (layout only).
@export_range(0, 2) var column: int = 1
@export_range(1, 5) var max_rank: int = 1
## Cores per rank.
@export var cost: int = 2
## Nodes of a ship that share a `choice` exclude each other: buying one gives
## the other back (the two capstones of a branch). Empty = no rival.
@export var choice: StringName = &""

@export_group("Stats")
@export var max_hp_add: int = 0
## Seconds added to the invulnerability after a hit.
@export var invulnerability_add: float = 0.0
@export var move_speed_multiplier: float = 1.0
@export var acceleration_multiplier: float = 1.0
@export var damage_multiplier: float = 1.0
@export var attack_speed_multiplier: float = 1.0
## Card energy regeneration (the ship's own multiplier is multiplied by it).
@export var energy_regen_multiplier: float = 1.0
## Money at the start of the run.
@export var start_money: int = 0

@export_group("Weapon")
## Permanent bullet change (weapon variants): not an item.
@export var projectile_modifier: ProjectileModifier

@export_group("Run")
## Player stats that ShipData does not have (knockback, blast radius...).
@export var stat_modifiers: Array[StatModifier] = []
## Effects with their own logic, the same ones items use. They hang from the
## run's ItemInventory (ShipTalents.attach_effects) but are not items.
@export var effects: Array[ItemEffect] = []

@export_group("Ability")
@export var ability_cooldown_multiplier: float = 1.0
## A number property of the ship's ability, or of its card effects
## (intangible_seconds, radius, seconds...), changed as value * mult + add.
@export var ability_property: StringName = &""
@export var ability_property_add: float = 0.0
@export var ability_property_multiplier: float = 1.0

@export_group("Attachment")
## A number property of the ship's attachments (ShipData.attachments: drones,
## reactor heat, blood rite), changed as value * mult + add before they start.
@export var attachment_property: StringName = &""
@export var attachment_property_add: float = 0.0
@export var attachment_property_multiplier: float = 1.0
