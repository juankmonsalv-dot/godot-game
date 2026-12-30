class_name ShipData
extends Resource
## One playable ship (class): base stats, starting weapon, own ability and
## starting deck. ShipLoadout.apply() puts it on the run's Player, CardHand and
## ItemInventory. Adding a ship = a new .tres in data/ships/ + a line in
## data/ships/ship_catalog.tres. Damage numbers use the ×3 scale (Balance.DAMAGE_UNIT).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## One line each, shown on the selection screen.
@export var advantage: String = ""
@export var disadvantage: String = ""
@export var weapon_name: String = ""

@export_group("Look")
## Pixel art design (ShipDesigns.PLAYER_IDS).
@export var design: StringName = &"player"
@export var color: Color = Color(0.35, 0.85, 1.0)

@export_group("Stats")
@export var max_hp: int = 300
@export var move_speed: float = 260.0
@export var acceleration: float = 1700.0
## Per bullet (or per laser tick). The starting standard ship had 3.0.
@export var damage: float = 30.0
## Shots (or laser ticks) per second.
@export var attack_speed: float = 4.0
@export var projectile_speed: float = 780.0
@export var projectile_lifetime: float = 1.4
@export var projectile_size: float = 1.0
## Seconds without taking damage after a hit.
@export var invulnerability_time: float = 0.5

## Critical hits: chance (0-1) and damage multiplier.
@export var crit_chance: float = 0.05
@export var crit_multiplier: float = 2.0

@export_group("Weapon")
## Permanent bullet changes of the hull (Tanque: double barrel). Not items.
@export var projectile_modifiers: Array[ProjectileModifier] = []
## Items owned from the start (Láser: Láser continuo). They count as owned.
@export var starting_items: Array[ItemData] = []
## Scenes added as children of the Player for the whole run (Enjambre: its drones). Not items.
@export var attachments: Array[PackedScene] = []
## Damage per second of the attachments next to the ship's own (1.35 = +135 %),
## only for the bar of the selection screen.
@export var support_damage_ratio: float = 0.0

@export_group("Cards")
@export var starter_deck: CardPool
## Card energy regenerates this much faster (0.75 = 25 % slower).
## Rare cards of this ship: they join the run's reward pool only when flying
## it, once the profile unlocks them ("card:<id>"; test mode = always).
@export var signature_cards: Array[CardData] = []
@export_range(0.25, 3.0, 0.05) var energy_regen_multiplier: float = 1.0
@export var ability: ShipAbility

@export_group("Talents")
## Talent tree (meta progression): 3 branches of 5 rows. ShipTalents.
@export var talents: Array[TalentNode] = []
## Owned talents that change the attachments; only filled in the run's copy
## (ShipTalents.apply_to_ship), applied by ShipLoadout.
var attachment_talents: Array[TalentNode] = []

@export_group("Unlock")
## False = locked until unlock_hint is met (meta progression, not built yet).
## False = never playable. Otherwise a milestone that gives "ship:<id>" locks
## the ship until reached (ShipCatalog.is_open).
@export var unlocked_by_default: bool = true
@export var unlock_hint: String = ""
