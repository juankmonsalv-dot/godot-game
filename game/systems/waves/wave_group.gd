class_name WaveGroup
extends Resource
## A batch of one enemy type inside a wave.

@export var enemy: EnemyData
@export_range(1, 500) var count: int = 5
## Seconds after the wave starts before this group begins spawning.
@export_range(0.0, 120.0) var start_delay: float = 0.0
## Seconds between each enemy of this group. 0 spawns the whole group at once.
@export_range(0.0, 10.0) var spawn_interval: float = 0.3
