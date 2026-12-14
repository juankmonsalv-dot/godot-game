class_name ItemData
extends Resource
## One passive item. It lasts the whole run once picked up.
## Balance numbers live in the .tres files of game/data/items/.

enum Rarity { COMMON, UNCOMMON, RARE }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var rarity: Rarity = Rarity.COMMON
## How many copies a run can hold. Items stack: each copy applies again.
## 0 = no limit; 1 for items that make no sense twice (the laser, a bool...).
@export_range(0, 10) var max_stacks: int = 0
## Placeholder art: the pickup and the HUD use this color.
@export var color: Color = Color(0.4, 1.0, 0.8)
@export var stat_modifiers: Array[StatModifier] = []
@export var projectile_modifiers: Array[ProjectileModifier] = []
## Scenes added as children of the ship (weapons with their own logic: laser, drones).
@export var attachments: Array[PackedScene] = []
## Effects with their own logic (shield, card synergies...). The inventory
## attaches them, see ItemEffect.
@export var effects: Array[ItemEffect] = []


## Gives the item's effects to the player for the rest of the run.
func apply_to(player: Player) -> void:
	for modifier: StatModifier in stat_modifiers:
		modifier.apply(player)
	for modifier: ProjectileModifier in projectile_modifiers:
		player.add_projectile_modifier(modifier)
	for scene: PackedScene in attachments:
		player.add_child(scene.instantiate())
