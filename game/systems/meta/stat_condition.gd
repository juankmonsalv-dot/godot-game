class_name StatCondition
extends MilestoneCondition
## Met when a profile stat reaches a value, e.g. stage_boss_1 >= 1.
## Stat ids: docs/architecture/contracts/meta.md

@export var stat: StringName = &""
@export_range(1, 1000000) var target: int = 1


func is_met(stats: Dictionary) -> bool:
	return int(stats.get(String(stat), 0)) >= target


func get_progress(stats: Dictionary) -> Vector2i:
	return Vector2i(mini(int(stats.get(String(stat), 0)), target), target)
