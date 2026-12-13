class_name WaveData
extends Resource
## One floor = one wave: a timeline of squads from game/data/squads/.
## New floors are new .tres files in game/data/waves/, no code needed.

@export var display_name: String = "Floor"
@export var spawns: Array[WaveSpawn] = []
## Boss of this floor (empty = none). Defeating it clears the floor: its
## minions and any squad still to come are removed.
@export var boss: BossData
## Seconds after the wave starts when the boss begins to appear.
@export_range(0.0, 300.0) var boss_start_time: float = 0.0
## Squads appear on a ring around the target between these distances (pixels).
@export var spawn_radius_min: float = 450.0
@export var spawn_radius_max: float = 600.0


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
		if spawn.squad != null and spawn.squad.get_size() > 0:
			total += spawn.times
	return total


## Seconds from the wave start until the last squad appears.
func get_last_spawn_time() -> float:
	var last: float = 0.0
	for spawn: WaveSpawn in spawns:
		last = maxf(last, spawn.get_last_spawn_time())
	return last
