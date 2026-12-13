class_name ProjectileModifier
extends Resource
## A permanent change to the player's bullets (items use it; cards could too).
## Player.get_projectile_stats() first adds the flat values of every modifier,
## then multiplies, so the order in which modifiers were gained never matters.

@export_group("Added")
@export var damage_flat: int = 0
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

@export_group("Multiplied")
@export var damage_multiplier: float = 1.0
@export var speed_multiplier: float = 1.0
@export var lifetime_multiplier: float = 1.0
@export var size_multiplier: float = 1.0


func apply_flat(stats: ProjectileStats) -> void:
	stats.damage += damage_flat
	stats.pierce += extra_pierce
	stats.count += extra_projectiles
	stats.spread_degrees += spread_degrees
	stats.homing_turn_rate += homing_turn_rate
	stats.fragments += fragments


func apply_multipliers(stats: ProjectileStats) -> void:
	stats.damage = roundi(stats.damage * damage_multiplier)
	stats.speed *= speed_multiplier
	stats.lifetime *= lifetime_multiplier
	stats.size *= size_multiplier
