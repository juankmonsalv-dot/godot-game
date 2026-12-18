class_name RunTracker
extends Node
## Counts what happens in a run into the Profile autoload (kills, bosses,
## floors, items) so milestones can react, and saves at the end of the run.
## Lives in run.tscn; does nothing if Profile is missing.
## Contract: docs/architecture/contracts/meta.md

@export var spawner: WaveSpawner
@export var player: Player
@export var inventory: ItemInventory

## Bosses beaten in this run: the n-th one closes stage start_stage + n - 1.
var bosses_this_run: int = 0
## Stage the run started on (Game.start_stage when the tracker starts).
var start_stage: int = 1
## Ship of the run (Game.selected_ship), for ship_bosses_<id>. Empty = none.
var ship_id: StringName = &""
var _profile: Node
var _finished: bool = false


func _ready() -> void:
	_profile = get_node_or_null(^"/root/Profile")
	if _profile == null:
		return
	if spawner != null:
		spawner.enemy_died.connect(_on_enemy_died)
		spawner.boss_defeated.connect(_on_boss_defeated)
		spawner.wave_cleared.connect(_on_wave_cleared)
	if player != null:
		player.died.connect(_on_player_died)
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
	_profile.check_milestones()
	_profile.save_profile()


func _on_enemy_died(_data: EnemyData, _position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player:
		_profile.add_stat(ProfileStats.ENEMIES_KILLED)


func _on_boss_defeated(boss: BossData, _position: Vector2) -> void:
	bosses_this_run += 1
	_profile.add_stat(ProfileStats.BOSSES_KILLED)
	if boss != null:
		_profile.add_stat(ProfileStats.boss(boss.id))
	_profile.add_stat(ProfileStats.stage_boss(start_stage + bosses_this_run - 1))
	if ship_id != &"":
		_profile.add_stat(ProfileStats.ship_bosses(ship_id))
	_profile.save_if_dirty()


func _on_wave_cleared(_wave: WaveData) -> void:
	_profile.add_stat(ProfileStats.FLOORS_CLEARED)


func _on_floor_changed(floor_number: int) -> void:
	_profile.set_stat_max(ProfileStats.BEST_FLOOR, floor_number)


func _on_item_added(_item: ItemData) -> void:
	_profile.add_stat(ProfileStats.ITEMS_TAKEN)


func _on_player_died() -> void:
	finish_run()
