class_name MilestoneCondition
extends Resource
## When a milestone is reached. Base class: subclasses read the profile's
## stats (Dictionary stat id -> int). Contract: docs/architecture/contracts/meta.md


## True once the milestone should be granted.
func is_met(_stats: Dictionary) -> bool:
	return false


## Progress for menus: x = current, y = goal (goal 0 = no bar).
func get_progress(_stats: Dictionary) -> Vector2i:
	return Vector2i.ZERO
