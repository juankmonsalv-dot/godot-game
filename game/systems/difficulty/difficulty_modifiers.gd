class_name DifficultyModifiers
extends RefCounted
## Global difficulty knobs on top of each floor's numbers (issue #63).
## Neutral by default: the game plays exactly as the floors say. The Test-mode
## debug panel (Modificadores tab) changes them and calls reset() when it
## closes, so they never leak into a normal run. Read by WaveSpawner when an
## enemy appears: changes reach the enemies that appear afterwards.

## True = predictive aim, bullet speed and fire rate follow each floor's curve
## (WaveData.enemy_predictive_chance, enemy_projectile_speed_multiplier,
## enemy_fire_rate_multiplier). False = the three values below, on every floor.
static var use_floor_curve: bool = false
## Chance (0-1) that each shooter aims where the ship is going.
static var predictive_chance: float = 0.0
static var projectile_speed: float = 1.0
static var fire_rate: float = 1.0
## Multipliers on top of the floor's own health, speed and damage multipliers.
static var enemy_health: float = 1.0
static var enemy_speed: float = 1.0
static var enemy_damage: float = 1.0
## Added to WaveSpawner.extra_squad_chance (more squads; past 100 %, second squads).
static var extra_squad_chance: float = 0.0
## Threat level of the run being played (0 = normal). The run sets it when it
## starts and clears it when it ends; ThreatLevels holds the rules.
static var threat_level: int = 0


static func reset() -> void:
	use_floor_curve = false
	predictive_chance = 0.0
	projectile_speed = 1.0
	fire_rate = 1.0
	enemy_health = 1.0
	enemy_speed = 1.0
	enemy_damage = 1.0
	extra_squad_chance = 0.0
	threat_level = 0


static func get_predictive_chance(wave: WaveData) -> float:
	if use_floor_curve or wave.own_curve:
		return wave.enemy_predictive_chance
	if ThreatLevels.is_active(ThreatLevels.PREDICTIVE_AIM):
		return maxf(predictive_chance, wave.enemy_predictive_chance)
	return predictive_chance


static func get_projectile_speed(wave: WaveData) -> float:
	if use_floor_curve or wave.own_curve:
		return wave.enemy_projectile_speed_multiplier
	return projectile_speed * _threat_curve(wave.enemy_projectile_speed_multiplier)


static func get_fire_rate(wave: WaveData) -> float:
	if use_floor_curve or wave.own_curve:
		return wave.enemy_fire_rate_multiplier
	return fire_rate * _threat_curve(wave.enemy_fire_rate_multiplier)


## The floor's own multiplier under threat, never below 1: the curve's first
## floors are slower than a normal run, and threat must not make them easier.
static func _threat_curve(floor_multiplier: float) -> float:
	return maxf(1.0, floor_multiplier) if ThreatLevels.is_active(ThreatLevels.FLOOR_CURVE) else 1.0
