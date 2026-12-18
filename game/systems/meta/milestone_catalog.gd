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
