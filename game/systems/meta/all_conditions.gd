class_name AllConditions
extends MilestoneCondition
## Met when every child condition is met (e.g. beat a boss AND with a ship).

@export var conditions: Array[MilestoneCondition] = []


func is_met(stats: Dictionary) -> bool:
	for condition: MilestoneCondition in conditions:
		if condition == null or not condition.is_met(stats):
			return false
	return not conditions.is_empty()


func get_progress(stats: Dictionary) -> Vector2i:
	var done: int = 0
	for condition: MilestoneCondition in conditions:
		if condition != null and condition.is_met(stats):
			done += 1
	return Vector2i(done, conditions.size())
