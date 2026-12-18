class_name RunTracker
extends Node
## Counts what happens in a run into the Profile autoload (kills, bosses,
## floors, items) so milestones can react, and saves at the end of the run.
## Lives in run.tscn; does nothing if Profile is missing.
## Contract: docs/architecture/contracts/meta.md

@export var spawner: WaveSpawner
@export var player: Player
@export var inventory: ItemInventory
## Núcleos per floor / boss / win (default: data/meta/core_rewards.tres).
@export var rewards: CoreRewards
## Daily missions paid at the end of the run (default: data/meta/mission_catalog.tres).
@export var missions: MissionCatalog

const REWARDS_PATH: String = "res://data/meta/core_rewards.tres"

## Bosses beaten in this run: the n-th one closes stage start_stage + n - 1.
var bosses_this_run: int = 0
## Stage the run started on (Game.start_stage when the tracker starts).
var start_stage: int = 1
## Núcleos earned in this run (for the run summary).
var cores_earned: int = 0
## Bosses beaten in this run without taking damage during their fight.
var flawless_bosses: int = 0
var won: bool = false
var ship_id: StringName = &""
var _boss_fight: bool = false
var _hit_in_boss: bool = false
var _last_hp: int = -1
var _profile: Node
var _finished: bool = false


func _ready() -> void:
	_profile = get_node_or_null(^"/root/Profile")
	if _profile == null:
		return
	if rewards == null and ResourceLoader.exists(REWARDS_PATH):
		rewards = load(REWARDS_PATH) as CoreRewards
	if missions == null and ResourceLoader.exists(MissionBoard.CATALOG_PATH):
		missions = load(MissionBoard.CATALOG_PATH) as MissionCatalog
	MissionBoard.refresh(_profile, missions)
	if spawner != null:
		spawner.enemy_died.connect(_on_enemy_died)
		spawner.boss_defeated.connect(_on_boss_defeated)
		spawner.wave_cleared.connect(_on_wave_cleared)
		spawner.boss_spawned.connect(_on_boss_spawned)
	if player != null:
		player.died.connect(_on_player_died)
		player.hp_changed.connect(_on_hp_changed)
	if inventory != null:
		inventory.item_added.connect(_on_item_added)
	var state: Node = get_node_or_null(^"/root/GameState")
	if state != null:
		state.floor_changed.connect(_on_floor_changed)
	_profile.add_stat(ProfileStats.RUNS_STARTED)
	var game: Node = get_node_or_null(^"/root/Game")
	var ship: ShipData = game.get(&"selected_ship") as ShipData if game != null else null
	if game != null:
		start_stage = maxi(1, int(game.get(&"start_stage")))
	if ship != null and ship.id != &"":
		ship_id = ship.id
		_profile.add_stat(ProfileStats.ship_runs(ship.id))


func _exit_tree() -> void:
	if _profile != null:
		_profile.save_if_dirty()  # left to the menu mid-run


## End of the run (death, or a boss key that sends the pilot home): counts it, checks milestones once
## more and saves.
func finish_run() -> void:
	if _finished or _profile == null:
		return
	_finished = true
	_profile.add_stat(ProfileStats.RUNS_FINISHED)
	_profile.check_milestones(snapshot())
	MissionBoard.check(_profile, missions)
	_profile.save_profile()


## The last stage's boss fell: the run is won (+Núcleos, win stats) and ends.
func win_run() -> void:
	if _finished or _profile == null:
		return
	won = true
	_profile.add_stat(ProfileStats.RUNS_WON)
	if ship_id != &"":
		_profile.add_stat(ProfileStats.ship_wins(ship_id))
	_give_cores(rewards.per_win if rewards != null else 0)
	finish_run()


## What this run looks like now, for BuildCondition (Profile.check_milestones).
func snapshot() -> Dictionary:
	var items: Array = []
	if inventory != null:
		for id: StringName in inventory.get_owned_ids():
			items.append(String(id))
	return {"ship": String(ship_id), "won": won, "items": items, "flawless_bosses": flawless_bosses,
			"bosses": bosses_this_run}


## Pays Núcleos into the profile (never multiplied by items).
func _give_cores(amount: int) -> void:
	if amount <= 0:
		return
	cores_earned += amount
	_profile.add_cores(amount)
	_profile.add_stat(ProfileStats.CORES_EARNED, amount)


func _on_enemy_died(_data: EnemyData, _position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player:
		_profile.add_stat(ProfileStats.ENEMIES_KILLED)


func _on_boss_spawned(_boss: Boss) -> void:
	_boss_fight = true
	_hit_in_boss = false


func _on_boss_defeated(boss: BossData, _position: Vector2) -> void:
	bosses_this_run += 1
	var stage: int = start_stage + bosses_this_run - 1
	_profile.add_stat(ProfileStats.BOSSES_KILLED)
	if boss != null:
		_profile.add_stat(ProfileStats.boss(boss.id))
	_profile.add_stat(ProfileStats.stage_boss(stage))
	if _boss_fight and not _hit_in_boss:
		flawless_bosses += 1
		if ship_id != &"":
			_profile.add_stat(ProfileStats.flawless_boss(ship_id))
	_boss_fight = false
	_give_cores(rewards.for_boss(stage) if rewards != null else 0)
	_profile.check_milestones(snapshot())
	_profile.save_if_dirty()


func _on_wave_cleared(_wave: WaveData) -> void:
	_profile.add_stat(ProfileStats.FLOORS_CLEARED)
	_give_cores(rewards.per_floor if rewards != null else 0)


func _on_hp_changed(hp: int, _max_hp: int) -> void:
	if _last_hp >= 0 and hp < _last_hp and _boss_fight:
		_hit_in_boss = true
	_last_hp = hp


func _on_floor_changed(floor_number: int) -> void:
	_profile.set_stat_max(ProfileStats.BEST_FLOOR, floor_number)


func _on_item_added(_item: ItemData) -> void:
	_profile.add_stat(ProfileStats.ITEMS_TAKEN)


func _on_player_died() -> void:
	finish_run()
