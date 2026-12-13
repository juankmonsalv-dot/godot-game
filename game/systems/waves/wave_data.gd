class_name WaveData
extends Resource
## One floor = one wave. Create new floors as .tres files in game/data/waves/.

@export var display_name: String = "Floor"
@export var groups: Array[WaveGroup] = []
## Enemies appear on a ring around the target between these distances (pixels).
@export var spawn_radius_min: float = 450.0
@export var spawn_radius_max: float = 600.0


func get_total_enemies() -> int:
	var total: int = 0
	for group: WaveGroup in groups:
		total += group.count
	return total
