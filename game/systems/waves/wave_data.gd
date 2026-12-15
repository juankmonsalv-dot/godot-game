class_name WaveData
extends Resource
## One floor = one wave: a timeline of squads from game/data/squads/.
## New floors are new .tres files in game/data/waves/, no code needed.

@export var display_name: String = "Floor"
## Stage of the run (1, 2, 3). Shown on the floor banner.
@export_range(1, 9) var stage: int = 1
## Every regular enemy of this floor appears with this much health (rounded up),
## moves this much faster and hits this much harder (contact and bullets,
## rounded). Bosses keep their own numbers.
@export_range(0.1, 10.0) var enemy_health_multiplier: float = 1.0
@export_range(0.1, 5.0) var enemy_speed_multiplier: float = 1.0
@export_range(0.1, 10.0) var enemy_damage_multiplier: float = 1.0
## Only when DifficultyModifiers.use_floor_curve is on: enemy bullets fly this
## much faster and shooters fire this much more often. Bosses keep their own numbers.
@export_range(0.1, 5.0) var enemy_projectile_speed_multiplier: float = 1.0
@export_range(0.1, 5.0) var enemy_fire_rate_multiplier: float = 1.0
## Only when DifficultyModifiers.use_floor_curve is on: chance that each shooter aims
## where the ship is going instead of where it is (0 = never, 1 = all of them).
@export_range(0.0, 1.0) var enemy_predictive_chance: float = 0.0
@export var spawns: Array[WaveSpawn] = []
## Boss of this floor (empty = none). Defeating it clears the floor: its
## minions and any squad still to come are removed.
@export var boss: BossData
## Seconds after the wave starts when the boss begins to appear.
@export_range(0.0, 300.0) var boss_start_time: float = 0.0
## Enemy bullets created when the floor starts, so dense patterns (spiral
## turrets) never create nodes mid-fight. A boss can ask for more.
@export_range(0, 1000) var projectile_reserve: int = 0
## Floor event fixed to this floor (empty = the EventDirector may pick one).
@export var event: EventData
## False = never a random event on this floor (tutorial floors, set pieces).
@export var allow_random_event: bool = true
## Squads appear on a ring around the target between these distances (pixels).
@export var spawn_radius_min: float = 450.0
@export var spawn_radius_max: float = 600.0
## Chance that each regular enemy of a squad line without its own variant
## comes as one of `affixes` (picked at random). 0 = never.
@export_range(0.0, 1.0) var affix_chance: float = 0.0
@export var affixes: Array[EnemyAffix] = []


## A random variant for one enemy of this floor, or null.
func roll_affix(rng: RandomNumberGenerator) -> EnemyAffix:
	if affix_chance <= 0.0 or affixes.is_empty() or rng.randf() >= affix_chance:
		return null
	return affixes[rng.randi() % affixes.size()]


func has_boss() -> bool:
	return boss != null and boss.scene != null


func get_total_enemies() -> int:
	var total: int = 0
	for spawn: WaveSpawn in spawns:
		total += spawn.get_total_enemies()
	return total


func get_total_squads() -> int:
	var total: int = 0
	for spawn: WaveSpawn in spawns:
		if spawn.has_squads():
			total += spawn.times
	return total


## Seconds from the wave start until the last squad appears.
func get_last_spawn_time() -> float:
	var last: float = 0.0
	for spawn: WaveSpawn in spawns:
		last = maxf(last, spawn.get_last_spawn_time())
	return last
