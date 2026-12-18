class_name MilestoneData
extends Resource
## One milestone: when it is reached (condition) and what it gives (unlocks,
## cores). Lives in a MilestoneCatalog; the Profile autoload grants it once and
## saves it. Contract: docs/architecture/contracts/meta.md

## Saved in the profile: never rename once released.
@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
@export var condition: MilestoneCondition
## Unlock ids given when reached, by prefix: "key:<id>" (boss key, shown in the
## menu), "stage:<n>", "item:<id>", "ship:<id>", "card:<id>", "codex:<id>".
## Systems ask Profile.is_unlocked(id); nothing reads them yet.
@export var unlocks: PackedStringArray = PackedStringArray()
## Permanent currency given when reached (name pending: "Núcleos").
@export_range(0, 100000) var cores: int = 0
## Hidden milestones show "???" in menus until reached.
@export var hidden: bool = false
@export var color: Color = Color(1.0, 0.85, 0.3)


func is_met(stats: Dictionary) -> bool:
	return condition != null and condition.is_met(stats)
