class_name StageKeyData
extends Resource
## A boss key: found inside a stage's boss the first time it dies. It ends that
## run and opens the next stage for good (Profile unlocks "key:<id>" and
## "stage:<opens_stage>"). Listed in StageKeyCatalog.
## Contract: docs/architecture/contracts/meta.md

## Saved in the profile as "key:<id>": do not rename.
@export var id: StringName = &""
@export var display_name: String = ""
## What the pilot finds and why it opens the way (shown when it drops).
@export_multiline var description: String = ""
## Stage whose boss drops it.
@export_range(1, 3) var boss_stage: int = 1
## Stage it opens.
@export_range(2, 3) var opens_stage: int = 2
@export var color: Color = Color(0.4, 0.9, 1.0)


func get_unlock_id() -> String:
	return "key:%s" % id


static func stage_unlock_id(stage: int) -> String:
	return "stage:%d" % stage
