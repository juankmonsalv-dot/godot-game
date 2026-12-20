class_name RunSummary
extends RefCounted
## What happened in one run, filled by RunTracker and shown by RunSummaryScreen
## when the run ends (death, a boss key or a win).
## Contract: docs/architecture/contracts/meta.md

enum Reason { DEATH, KEY, VICTORY }

## Stat names that can be a new record (keys of `records`).
const FLOOR: StringName = &"floor"
const KILLS: StringName = &"kills"
const DAMAGE: StringName = &"damage"

var reason: Reason = Reason.DEATH
var ship: ShipData
var start_stage: int = 1
var stage: int = 1
var floor_number: int = 0
## Seconds of play (pauses and menus do not count).
var time: float = 0.0
var kills: int = 0
## Display names of the bosses beaten, in order.
var bosses: PackedStringArray = []
var damage_dealt: int = 0
var damage_taken: int = 0
var cards_played: int = 0
var money_earned: int = 0
var minerals_earned: int = 0
## Núcleos (permanent currency) earned in this run.
var cores: int = 0
var items: Array[ItemData] = []
## Stats (FLOOR, KILLS, DAMAGE) that beat this ship's best this run.
var records: Array[StringName] = []
var milestones: Array[MilestoneData] = []
## Per-floor telemetry, one entry per floor played, in order (floor_numbers[i]
## is its number). Filled by RunTracker; drawn as bars by the report.
var floor_numbers: PackedInt32Array = []
var floor_kills: PackedInt32Array = []
var floor_damage_dealt: PackedInt32Array = []
var floor_damage_taken: PackedInt32Array = []
## This ship's best FLOOR / KILLS / DAMAGE before this run (stat -> int).
var previous_best: Dictionary = {}


## "mm:ss" (or "h:mm:ss") of the run time.
func time_text() -> String:
	var seconds: int = int(time)
	if seconds >= 3600:
		return "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]
	return "%02d:%02d" % [seconds / 60, seconds % 60]


func is_record(stat: StringName) -> bool:
	return records.has(stat)


## The ship's best for `stat` before this run (0 if none).
func best_before(stat: StringName) -> int:
	return int(previous_best.get(stat, 0))


## Starts the telemetry entry of a new floor (one entry per floor number).
func begin_floor(number: int) -> void:
	if not floor_numbers.is_empty() and floor_numbers[floor_numbers.size() - 1] == number:
		return
	floor_numbers.append(number)
	floor_kills.append(0)
	floor_damage_dealt.append(0)
	floor_damage_taken.append(0)


## Adds to the current floor's telemetry (`field`: floor_kills,
## floor_damage_dealt or floor_damage_taken). Opens floor 1 if none yet.
func log_floor(field: StringName, amount: int) -> void:
	if floor_numbers.is_empty():
		begin_floor(maxi(1, floor_number))
	var values: PackedInt32Array = get(field)
	values[values.size() - 1] += amount
	set(field, values)
