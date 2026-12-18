class_name MilestoneCatalog
extends Resource
## Every milestone of the game (data/meta/milestone_catalog.tres).

@export var milestones: Array[MilestoneData] = []


func get_milestone(id: StringName) -> MilestoneData:
	for milestone: MilestoneData in milestones:
		if milestone != null and milestone.id == id:
			return milestone
	return null


## Milestones met by `stats` that are not in `reached` (id -> anything), in
## catalog order.
func evaluate(stats: Dictionary, reached: Dictionary) -> Array[MilestoneData]:
	var result: Array[MilestoneData] = []
	for milestone: MilestoneData in milestones:
		if milestone == null or reached.has(String(milestone.id)):
			continue
		if milestone.is_met(stats):
			result.append(milestone)
	return result


## Unlock ids starting with `prefix` that some milestone gives and that are
## still locked: the milestone is not in `reached` and the id is not in
## `unlocked` (both id -> anything). Ids no milestone gives are always open.
func get_locked(prefix: String, reached: Dictionary, unlocked: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for milestone: MilestoneData in milestones:
		if milestone == null or reached.has(String(milestone.id)):
			continue
		for unlock_id: String in milestone.unlocks:
			if unlock_id.begins_with(prefix) and not unlocked.has(unlock_id) and not result.has(unlock_id):
				result.append(unlock_id)
	return result
