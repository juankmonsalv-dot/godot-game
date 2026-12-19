class_name StageKeyCatalog
extends Resource
## The boss keys and the stages they open (game/data/meta/stage_keys.tres).
## Stage 1 is always open; stage n opens once its key is in the profile.
## `profile` arguments are the Profile autoload (or a test copy of it).
## Contract: docs/architecture/contracts/meta.md

const PATH: String = "res://data/meta/stage_keys.tres"
const STAGE_COUNT: int = 3

@export var keys: Array[StageKeyData] = []
## Floors of each stage, for the selection screen ("1-7").
@export var stage_floors: PackedStringArray = ["1-7", "8-14", "15-20"]


static func load_default() -> StageKeyCatalog:
	return load(PATH) as StageKeyCatalog


## The key dropped by the boss of `stage` (null = none, e.g. the last stage).
func for_boss_stage(stage: int) -> StageKeyData:
	for key: StageKeyData in keys:
		if key != null and key.boss_stage == stage:
			return key
	return null


## The key that opens `stage` (null for stage 1).
func for_stage(stage: int) -> StageKeyData:
	for key: StageKeyData in keys:
		if key != null and key.opens_stage == stage:
			return key
	return null


func is_stage_open(profile: Node, stage: int) -> bool:
	if stage <= 1:
		return true
	return profile != null and profile.is_unlocked(StageKeyData.stage_unlock_id(stage))


func has_key(profile: Node, key: StageKeyData) -> bool:
	return profile != null and key != null and profile.is_unlocked(key.get_unlock_id())


## The key to hand out after beating the boss of `stage`: null when that boss
## drops none or the profile already has it (the run then goes on).
func key_to_award(profile: Node, stage: int) -> StageKeyData:
	var key: StageKeyData = for_boss_stage(stage)
	if key == null or has_key(profile, key):
		return null
	return key


## Saves the key and opens its stage.
func award(profile: Node, key: StageKeyData) -> void:
	if profile == null or key == null:
		return
	profile.unlock(key.get_unlock_id())
	profile.unlock(StageKeyData.stage_unlock_id(key.opens_stage))
	profile.save_profile()


## Highest stage the profile can start on.
func highest_open_stage(profile: Node) -> int:
	var best: int = 1
	for stage: int in range(2, STAGE_COUNT + 1):
		if is_stage_open(profile, stage):
			best = stage
	return best


func floors_text(stage: int) -> String:
	return stage_floors[stage - 1] if stage >= 1 and stage <= stage_floors.size() else ""


## First floor number (1-based) of `stage` in a run's floor list (1 if none).
static func first_floor_of_stage(floors: Array[WaveData], stage: int) -> int:
	for i: int in floors.size():
		if floors[i] != null and floors[i].stage == stage:
			return i + 1
	return 1
