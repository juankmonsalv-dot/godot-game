class_name MissionData
extends Resource
## One short daily mission: grow a profile stat by `amount` from the moment the
## mission was handed out. Only gives Núcleos. Lives in a MissionCatalog.

## Saved in the profile: never rename once released.
@export var id: StringName = &""
## Shown in the menu; "%d" is replaced by `amount`.
@export var title: String = ""
## Profile stat that has to grow (ProfileStats ids, e.g. enemies_killed).
@export var stat: StringName = &""
@export_range(1, 100000) var amount: int = 1
@export_range(0, 1000) var cores: int = 3


func get_text() -> String:
	return title % amount if title.contains("%d") else title
