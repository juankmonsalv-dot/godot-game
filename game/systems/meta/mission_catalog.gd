class_name MissionCatalog
extends Resource
## Every daily mission (data/meta/mission_catalog.tres); MissionBoard picks
## `active_count` of them each day.

@export var missions: Array[MissionData] = []
@export_range(1, 10) var active_count: int = 3


func get_mission(id: StringName) -> MissionData:
	for mission: MissionData in missions:
		if mission != null and mission.id == id:
			return mission
	return null
