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
const BEST_HIT: StringName = &"best_hit"
## Longest time without losing hull, in whole seconds.
const STREAK: StringName = &"streak"
const SCORE: StringName = &"score"
## Endless floors reached after a win.
const DEPTH: StringName = &"depth"

## Score needed for each rank, best first.
const RANKS: Array = [["S", 60000], ["A", 35000], ["B", 18000], ["C", 7000], ["D", 0]]

var reason: Reason = Reason.DEATH
var ship: ShipData
var start_stage: int = 1
var stage: int = 1
var floor_number: int = 0
## Floor whose boss won the run, if the ship kept jumping (0 = it did not), and
## how many floors past it the run got.
var win_floor: int = 0
var depth: int = 0
## The boss of the secret stage fell.
var true_ending: bool = false
## Threat level played (0 = normal) and the one this run opened (0 = none).
var threat_level: int = 0
var threat_opened: int = 0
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
## Stats (FLOOR, KILLS, DAMAGE, BEST_HIT, STREAK, SCORE) that beat this ship's best this run.
var records: Array[StringName] = []
var milestones: Array[MilestoneData] = []
## Per-floor telemetry, one entry per floor played, in order (floor_numbers[i]
## is its number). Filled by RunTracker; drawn as bars by the report.
var floor_numbers: PackedInt32Array = []
var floor_kills: PackedInt32Array = []
var floor_damage_dealt: PackedInt32Array = []
var floor_damage_taken: PackedInt32Array = []
## Theme id of each floor, or "boss:<id>" on boss floors (empty = unknown).
var floor_themes: Array[StringName] = []
## Items taken on each floor (one Array of ItemData per floor).
var floor_items: Array[Array] = []
## Enemy id -> how many the player destroyed.
var kills_by_enemy: Dictionary = {}
## Same, floor by floor (one Dictionary per floor).
var floor_enemies: Array[Dictionary] = []
## Every card owned at the end (copies repeat).
var deck: Array[CardData] = []
## What dealt the last blow (HitSource id; empty = unknown or not a death).
var killer: StringName = &""
## Biggest single hit dealt.
var best_hit: int = 0
## Longest time without losing hull (seconds).
var longest_streak: float = 0.0
## Card id -> times played.
var cards_by_id: Dictionary = {}
## Codex entries seen for the first time: [kind, id].
var new_entries: Array[Array] = []
## This ship's best of each stat before this run (stat -> int).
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


## The i-th floor played was one of the endless ones.
func is_endless_floor(index: int) -> bool:
	return win_floor > 0 and floor_numbers[index] > win_floor


## Starts the telemetry entry of a new floor (one entry per floor number).
func begin_floor(number: int) -> void:
	if not floor_numbers.is_empty() and floor_numbers[floor_numbers.size() - 1] == number:
		return
	floor_numbers.append(number)
	floor_kills.append(0)
	floor_damage_dealt.append(0)
	floor_damage_taken.append(0)
	floor_themes.append(&"")
	floor_items.append([])
	floor_enemies.append({})


## Adds to the current floor's telemetry (`field`: floor_kills,
## floor_damage_dealt or floor_damage_taken). Opens floor 1 if none yet.
func log_floor(field: StringName, amount: int) -> void:
	if floor_numbers.is_empty():
		begin_floor(maxi(1, floor_number))
	var values: PackedInt32Array = get(field)
	values[values.size() - 1] += amount
	set(field, values)


## Notes the theme (or "boss:<id>") of the current floor.
func log_theme(theme_id: StringName) -> void:
	if theme_id == &"":
		return
	if floor_numbers.is_empty():
		begin_floor(maxi(1, floor_number))
	floor_themes[floor_themes.size() - 1] = theme_id


## Notes an item taken on the current floor.
func log_item(item: ItemData) -> void:
	if floor_numbers.is_empty():
		begin_floor(maxi(1, floor_number))
	floor_items[floor_items.size() - 1].append(item)


## Counts a kill of a known enemy, in the run and on the current floor.
func log_kill(enemy_id: StringName) -> void:
	kills_by_enemy[enemy_id] = int(kills_by_enemy.get(enemy_id, 0)) + 1
	if floor_numbers.is_empty():
		begin_floor(maxi(1, floor_number))
	var floor_kinds: Dictionary = floor_enemies[floor_enemies.size() - 1]
	floor_kinds[enemy_id] = int(floor_kinds.get(enemy_id, 0)) + 1


## Stage of the i-th floor played: each boss floor closes one.
func stage_of(index: int) -> int:
	var at_stage: int = start_stage
	for i: int in index:
		if String(floor_themes[i]).begins_with("boss:"):
			at_stage += 1
	return at_stage


## The `count` most destroyed enemies, as [id, kills], most first. `from`: one floor's
## Dictionary (floor_enemies) instead of the whole run.
func top_kills(count: int, from: Dictionary = kills_by_enemy) -> Array[Array]:
	var list: Array[Array] = []
	for id: StringName in from:
		list.append([id, int(from[id])])
	list.sort_custom(func(a: Array, b: Array) -> bool:
		return a[1] > b[1] if a[1] != b[1] else String(a[0]) < String(b[0]))
	return list.slice(0, count)


## Points of the run: how far, how many, how clean. Winning gives a big bonus.
func score() -> int:
	var perfect: int = 0
	for i: int in floor_numbers.size():
		if floor_damage_taken[i] == 0 and floor_kills[i] > 0:
			perfect += 1
	var points: int = floor_number * 1000 + kills * 50 + damage_dealt / 40 + bosses.size() * 3000 + perfect * 500
	if reason == Reason.VICTORY:
		points += 15000
	return points


## Letter for score(): S, A, B, C or D.
func rank() -> String:
	return rank_for(score())


static func rank_for(points: int) -> String:
	for entry: Array in RANKS:
		if points >= int(entry[1]):
			return entry[0]
	return "D"
