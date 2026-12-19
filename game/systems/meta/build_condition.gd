class_name BuildCondition
extends MilestoneCondition
## Build challenge, checked against the run that just ended (or a boss just
## beaten): "end a run holding `min_items` of `items`", optionally with one ship
## or only on a win. Reads stats["_run"] (RunTracker.snapshot(), passed by
## Profile.check_milestones(run)); without it the condition is never met.

## Item ids that count; empty = no item requirement.
@export var items: PackedStringArray = PackedStringArray()
@export_range(0, 20) var min_items: int = 3
## Ship id (ShipData.id) the run must use; empty = any ship.
@export var ship: StringName = &""
@export var require_win: bool = false


func is_met(stats: Dictionary) -> bool:
	var run: Variant = stats.get("_run")
	if not run is Dictionary:
		return false
	var data: Dictionary = run
	if ship != &"" and StringName(str(data.get("ship", ""))) != ship:
		return false
	if require_win and not bool(data.get("won", false)):
		return false
	return _count(data) >= min_items


func get_progress(stats: Dictionary) -> Vector2i:
	return Vector2i(1 if is_met(stats) else 0, 1)


func _count(run: Dictionary) -> int:
	if items.is_empty():
		return min_items
	var owned: Variant = run.get("items", [])
	var count: int = 0
	if owned is Array:
		for id: Variant in owned:
			if items.has(str(id)):
				count += 1
	return count
