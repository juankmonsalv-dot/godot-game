class_name ProjectileModifier
extends Resource
## A permanent change to the player's bullets (items use it; cards could too).
## Player.get_projectile_stats() first adds the flat values of every modifier,
## then multiplies, so the order in which modifiers were gained never matters.

@export_group("Added")
@export var damage_flat: float = 0.0
## Extra enemies each bullet goes through.
@export var extra_pierce: int = 0
## Extra bullets per shot.
@export var extra_projectiles: int = 0
## Degrees added between neighbouring bullets of a shot.
@export var spread_degrees: float = 0.0
## Degrees per second a bullet turns toward the nearest enemy.
@export var homing_turn_rate: float = 0.0
## Fragments released on every enemy hit.
@export var fragments: int = 0
## Extra parallel barrels: each one fires the whole fan again, side by side.
@export var extra_barrels: int = 0
## Every bullet is also fired backwards.
@export var rear_shot: bool = false
## Wall bounces per bullet.
@export var bounces: int = 0
## Enemies an electric arc jumps to after each hit.
@export var chain_jumps: int = 0
## Seconds without shooting that charge the next shot (several add up).
@export var charge_time: float = 0.0
## Chance (0-1) that a bullet hit is critical (Módulo crítico).
@export var crit_chance: float = 0.0
## Random deviation of each shot, ± degrees (Tormenta de plomo).
@export var inaccuracy_degrees: float = 0.0
## Bonus damage per unit of extra bullet speed over the ship's base speed:
## 1.0 = +10 % damage for every +10 % speed (Balas cinéticas).
@export var kinetic_ratio: float = 0.0
## Bullet behaviours (orbit, boomerang, mine...). How they combine with each
## other is decided in BulletSynergies.
@export var behaviors: Array[BulletBehavior] = []

@export_group("Multiplied")
@export var damage_multiplier: float = 1.0
@export var speed_multiplier: float = 1.0
@export var lifetime_multiplier: float = 1.0
@export var size_multiplier: float = 1.0
## Damage against enemy variants (Overcharged, Kamikaze, Titan...).
@export var affix_damage_multiplier: float = 1.0


func apply_flat(stats: ProjectileStats) -> void:
	stats.damage += damage_flat
	stats.pierce += extra_pierce
	stats.count += extra_projectiles
	stats.spread_degrees += spread_degrees
	stats.homing_turn_rate += homing_turn_rate
	stats.fragments += fragments
	stats.barrels += extra_barrels
	stats.rear_shot = stats.rear_shot or rear_shot
	stats.bounces += bounces
	stats.chain_jumps += chain_jumps
	stats.charge_time += charge_time
	stats.crit_chance += crit_chance
	stats.inaccuracy_degrees += inaccuracy_degrees
	stats.kinetic_ratio += kinetic_ratio
	for behavior: BulletBehavior in behaviors:
		if behavior != null and stats.find_behavior(behavior.get_kind()) == null:
			stats.behaviors.append(behavior)


func apply_multipliers(stats: ProjectileStats) -> void:
	stats.damage *= damage_multiplier
	stats.speed *= speed_multiplier
	stats.lifetime *= lifetime_multiplier
	stats.size *= size_multiplier
	stats.affix_damage_multiplier *= affix_damage_multiplier
