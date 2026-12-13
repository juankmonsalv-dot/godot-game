class_name WaveSpawn
extends Resource
## One line of a floor's timeline: a squad from the catalog, when it first
## appears and how many times it repeats.

@export var squad: SquadData
## Seconds after the wave starts.
@export_range(0.0, 300.0) var start_time: float = 0.0
## How many copies of the squad appear in total.
@export_range(1, 100) var times: int = 1
## Seconds between copies.
@export_range(0.0, 60.0) var interval: float = 2.0


func get_total_enemies() -> int:
	return times * squad.get_size() if squad != null else 0


## Seconds from the wave start until the last copy appears.
func get_last_spawn_time() -> float:
	return start_time + interval * float(times - 1)
