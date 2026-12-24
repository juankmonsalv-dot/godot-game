class_name CoreRewards
extends Resource
## How many Núcleos (permanent currency) a run gives (data/meta/core_rewards.tres).
## RunTracker pays them straight into the Profile. No item multiplies them.
## Contract: docs/architecture/contracts/meta.md

## Each floor cleared.
@export_range(0, 100) var per_floor: int = 1
## Boss that closes stage n = per_boss[n - 1] (the last value for later stages).
@export var per_boss: PackedInt32Array = PackedInt32Array([3, 5, 8])
## Beating the last stage's boss.
@export_range(0, 1000) var per_win: int = 10
## Added to per_win for each threat level of the run won.
@export_range(0, 100) var per_threat_level: int = 5


func for_boss(stage: int) -> int:
	if per_boss.is_empty():
		return 0
	return per_boss[clampi(stage - 1, 0, per_boss.size() - 1)]
