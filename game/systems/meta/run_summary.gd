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


## "mm:ss" (or "h:mm:ss") of the run time.
func time_text() -> String:
	var seconds: int = int(time)
	if seconds >= 3600:
		return "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]
	return "%02d:%02d" % [seconds / 60, seconds % 60]


func is_record(stat: StringName) -> bool:
	return records.has(stat)
