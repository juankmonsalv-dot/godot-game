class_name ItemData
extends Resource
## One passive item. It lasts the whole run once picked up.
## Balance numbers live in the .tres files of game/data/items/.

## Rarity tiers 1-4. COMMON = simple filler (+5 % damage...), LEGENDARY =
## build-defining. Lower tiers have bigger pools and show up more often.
enum Rarity { COMMON, UNCOMMON, RARE, LEGENDARY }

## Neon color of each rarity tier, used by pickups and the HUD.
const RARITY_COLORS: Array[Color] = [
	Color(0.78, 0.9, 1.0),   # 1 common: pale cyan-white
	Color(0.3, 1.0, 0.45),   # 2 uncommon: neon green
	Color(0.35, 0.6, 1.0),   # 3 rare: electric blue
	Color(1.0, 0.3, 0.85),   # 4 legendary: neon magenta
]
const RARITY_NAMES: Array[String] = ["Común", "Poco común", "Raro", "Legendario"]

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var rarity: Rarity = Rarity.COMMON
## Placeholder art: the pickup and the HUD use this color.
@export var color: Color = Color(0.4, 1.0, 0.8)
@export var stat_modifiers: Array[StatModifier] = []
@export var projectile_modifiers: Array[ProjectileModifier] = []
## Scenes added as children of the ship (weapons with their own logic: laser, drones).
@export var attachments: Array[PackedScene] = []
## Effects with their own logic (shield, card synergies...). The inventory
## attaches them, see ItemEffect.
@export var effects: Array[ItemEffect] = []


static func color_of_rarity(tier: int) -> Color:
	return RARITY_COLORS[clampi(tier, 0, RARITY_COLORS.size() - 1)]


static func name_of_rarity(tier: int) -> String:
	return RARITY_NAMES[clampi(tier, 0, RARITY_NAMES.size() - 1)]


func get_rarity_color() -> Color:
	return color_of_rarity(rarity)


## "Raro (3)": rarity name and tier number shown to the player.
func get_rarity_label() -> String:
	return "%s (%d)" % [name_of_rarity(rarity), rarity + 1]


## Gives the item's effects to the player for the rest of the run.
func apply_to(player: Player) -> void:
	for modifier: StatModifier in stat_modifiers:
		modifier.apply(player)
	for modifier: ProjectileModifier in projectile_modifiers:
		player.add_projectile_modifier(modifier)
	for scene: PackedScene in attachments:
		player.add_child(scene.instantiate())
