class_name ProfileStats
extends RefCounted
## Stat ids kept in the profile (Profile.get_stat). Counters only grow; "best_"
## stats keep the highest value (Profile.set_stat_max).
## Per-id stats are built with the helpers below.

const RUNS_STARTED: StringName = &"runs_started"
const RUNS_FINISHED: StringName = &"runs_finished"
const ENEMIES_KILLED: StringName = &"enemies_killed"
const BOSSES_KILLED: StringName = &"bosses_killed"
const FLOORS_CLEARED: StringName = &"floors_cleared"
const ITEMS_TAKEN: StringName = &"items_taken"
const BEST_FLOOR: StringName = &"best_floor"
## Runs that beat the last stage's boss.
const RUNS_WON: StringName = &"runs_won"
## Runs that beat the boss of the secret stage.
const TRUE_WINS: StringName = &"true_wins"
## Núcleos earned in runs (floors, bosses, wins), all time.
const CORES_EARNED: StringName = &"cores_earned"


## Bosses killed that closed stage n.
static func stage_boss(stage: int) -> StringName:
	return StringName("stage_boss_%d" % stage)


## Kills of one boss (BossData.id).
static func boss(boss_id: StringName) -> StringName:
	return StringName("boss_%s" % boss_id)


## Bosses killed with one ship (ShipData.id).
static func ship_bosses(ship_id: StringName) -> StringName:
	return StringName("ship_bosses_%s" % ship_id)


## Runs started with one ship (ShipData.id).
static func ship_runs(ship_id: StringName) -> StringName:
	return StringName("ship_runs_%s" % ship_id)


## Runs won with one ship.
static func ship_wins(ship_id: StringName) -> StringName:
	return StringName("ship_wins_%s" % ship_id)


## Highest threat level won with one ship (ThreatLevels).
static func ship_threat(ship_id: StringName) -> StringName:
	return StringName("threat_%s" % ship_id)


## Bosses beaten without taking damage during the fight, with one ship.
static func flawless_boss(ship_id: StringName) -> StringName:
	return StringName("flawless_boss_%s" % ship_id)


## Best value of one run with one ship (RunSummary.FLOOR, KILLS, DAMAGE).
static func ship_best(ship_id: StringName, stat: StringName) -> StringName:
	return StringName("best_%s_%s" % [stat, ship_id])


## Kills of one enemy type (EnemyData.id), by the player.
static func enemy_kills(enemy_id: StringName) -> StringName:
	return StringName("kills_%s" % enemy_id)


## Times one item (ItemData.id) was taken.
static func item_taken(item_id: StringName) -> StringName:
	return StringName("item_%s" % item_id)


## Runs ended by one enemy, boss or hazard (HitSource id).
static func killed_by(source_id: StringName) -> StringName:
	return StringName("killed_by_%s" % source_id)


## Times one card was played.
static func card_played(card_id: StringName) -> StringName:
	return StringName("card_%s" % card_id)
