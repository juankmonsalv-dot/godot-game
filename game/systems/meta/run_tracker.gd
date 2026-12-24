class_name RunTracker
extends Node
## Counts what happens in a run into the Profile autoload (kills, bosses,
## floors, items) so milestones can react, and saves at the end of the run.
## Also fills `summary` (RunSummary) for the end-of-run screen, and keeps each
## ship's records (best floor, kills, damage in one run).
## Lives in run.tscn; the profile part does nothing if Profile is missing.
## Contract: docs/architecture/contracts/meta.md

## The last stage's boss fell (once per run). The run may go on afterwards.
signal run_won()

@export var spawner: WaveSpawner
@export var player: Player
@export var inventory: ItemInventory
@export var card_hand: CardHand
## Offered items count as seen in the codex.
@export var item_offer: ItemOffer
## Núcleos per floor / boss / win (default: data/meta/core_rewards.tres).
@export var rewards: CoreRewards
## Daily missions paid at the end of the run (default: data/meta/mission_catalog.tres).
@export var missions: MissionCatalog

const REWARDS_PATH: String = "res://data/meta/core_rewards.tres"

## Bosses beaten in this run: the n-th one closes stage start_stage + n - 1.
var bosses_this_run: int = 0
## Stage the run started on (Game.start_stage when the tracker starts).
var start_stage: int = 1
## Ship of the run (Game.selected_ship), for ship_bosses_<id>. Empty = none.
var ship_id: StringName = &""
## This run so far; complete after finish_run().
var summary := RunSummary.new()
## Núcleos earned in this run (for the run summary).
var cores_earned: int = 0
## Bosses beaten in this run without taking damage during their fight.
var flawless_bosses: int = 0
var won: bool = false
var _boss_fight: bool = false
var _hit_in_boss: bool = false
var _profile: Node
var _state: Node
var _finished: bool = false
var _last_hp: int = -1
var _last_max_hp: int = -1
var _last_money: int = 0
var _last_minerals: int = 0
## summary.time when the hull was last hit.
var _last_hit_time: float = 0.0
## This ship's best depth before this run.
var _depth_before: int = 0


func _ready() -> void:
	_profile = get_node_or_null(^"/root/Profile")
	run_won.connect(_on_run_won)
	_track_summary()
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
		spawner.boss_spawned.connect(_on_boss_fight_started)
	if player != null:
		player.died.connect(_on_player_died)
	if inventory != null:
		inventory.item_added.connect(_on_item_added)
	if item_offer != null:
		item_offer.offered.connect(_on_items_offered)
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


func _process(delta: float) -> void:
	summary.time += delta  # pausable: menus and reward screens do not count


## End of the run (death, a boss key that sends the pilot home, or a win):
## counts it, checks milestones and records once more, saves, and completes
## `summary`. Only the first call counts.
func finish_run(reason: RunSummary.Reason = RunSummary.Reason.DEATH) -> RunSummary:
	if _finished:
		return summary
	_finished = true
	set_process(false)
	if won and reason == RunSummary.Reason.DEATH:
		reason = RunSummary.Reason.VICTORY  # lost past the win: still a win, but keeps its killer
	elif reason != RunSummary.Reason.DEATH:
		summary.killer = &""
	summary.reason = reason
	summary.threat_level = DifficultyModifiers.threat_level
	summary.longest_streak = maxf(summary.longest_streak, summary.time - _last_hit_time)
	if _state != null:
		summary.floor_number = int(_state.get(&"floor_number"))
	if summary.win_floor == 0:
		summary.stage = start_stage + bosses_this_run - (0 if reason == RunSummary.Reason.DEATH else 1)
	if inventory != null:
		summary.items = inventory.items.duplicate()
	if card_hand != null:
		summary.deck = card_hand.collection.duplicate()
	if _profile == null:
		return summary
	_check_records()
	if summary.killer != &"":
		_profile.add_stat(ProfileStats.killed_by(summary.killer))
	_profile.add_stat(ProfileStats.RUNS_FINISHED)
	_profile.check_milestones(snapshot())
	MissionBoard.check(_profile, missions)
	_profile.save_profile()
	return summary


func _track_summary() -> void:
	var game: Node = get_node_or_null(^"/root/Game")
	if game != null:
		summary.ship = game.get(&"selected_ship") as ShipData
		summary.start_stage = maxi(1, int(game.get(&"start_stage")))
	summary.stage = summary.start_stage
	_state = get_node_or_null(^"/root/GameState")
	if _state != null:
		_last_money = int(_state.get(&"money"))
		_last_minerals = int(_state.get(&"minerals"))
		_state.loot_changed.connect(_on_loot_changed)
		_state.floor_changed.connect(_log_floor_start)
	if spawner != null:
		spawner.enemy_spawned.connect(_on_enemy_spawned)
		spawner.boss_spawned.connect(_on_boss_spawned)
		spawner.enemy_died.connect(_count_kill)
		spawner.boss_defeated.connect(_count_boss)
	if player != null:
		_last_hp = player.hp
		_last_max_hp = player.max_hp
		player.hp_changed.connect(_on_hp_changed)
		player.hull_paid.connect(_on_hull_paid)
	if card_hand != null:
		card_hand.card_played.connect(_on_card_played)
		card_hand.card_drawn.connect(_on_card_drawn)
	if _profile != null:
		_profile.milestone_reached.connect(_on_milestone_reached)


## Marks a codex entry as seen and notes it in the summary the first time.
func _see(kind: StringName, id: StringName) -> void:
	if _profile == null or id == &"" or CodexCatalog.is_seen(_profile, kind, id):
		return
	CodexCatalog.mark_seen(_profile, kind, id)
	summary.new_entries.append([kind, id])


## Beats this ship's best of a stat: marks them in the summary.
func _check_records() -> void:
	if summary.ship == null or summary.ship.id == &"":
		return
	var values: Dictionary = {
		RunSummary.FLOOR: summary.floor_number,
		RunSummary.KILLS: summary.kills,
		RunSummary.DAMAGE: summary.damage_dealt,
		RunSummary.BEST_HIT: summary.best_hit,
		RunSummary.STREAK: int(summary.longest_streak),
		RunSummary.SCORE: summary.score(),
		RunSummary.DEPTH: summary.depth,
	}
	for stat: StringName in values:
		var id: StringName = ProfileStats.ship_best(summary.ship.id, stat)
		var value: int = values[stat]
		# The depth is saved floor by floor: compare with what it was before.
		var best: int = _depth_before if stat == RunSummary.DEPTH else _profile.get_stat(id)
		summary.previous_best[stat] = best
		if value > 0 and value > best:
			summary.records.append(stat)
			_profile.set_stat_max(id, value)


func _count_kill(data: EnemyData, _position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player and not _finished:
		summary.kills += 1
		summary.log_floor(&"floor_kills", 1)
		if data != null:
			summary.log_kill(data.id)


func _count_boss(boss: BossData, _position: Vector2) -> void:
	if not _finished:
		summary.bosses.append(boss.display_name if boss != null else "Jefe")


func _on_enemy_spawned(enemy: Enemy) -> void:
	if enemy.data != null:
		_see(CodexCatalog.ENEMY, enemy.data.id)
	# Boss floors keep "boss:<id>" (_on_boss_spawned), whatever its escort is.
	if spawner.current_theme != null and not _finished and not spawner.current_wave.has_boss():
		summary.log_theme(spawner.current_theme.id)
	if not enemy.damaged.is_connected(_add_damage):
		enemy.damaged.connect(_add_damage)


func _on_boss_spawned(boss: Boss) -> void:
	if boss.data != null:
		_see(CodexCatalog.BOSS, boss.data.id)
		if not _finished:
			summary.log_theme(StringName("boss:%s" % boss.data.id))
	var last: Array[int] = [boss.health]
	boss.health_changed.connect(func(health: int, _max_health: int) -> void:
		if health < last[0]:
			_add_damage(last[0] - health)
		last[0] = health)


func _add_damage(amount: int) -> void:
	if not _finished:
		summary.damage_dealt += amount
		summary.best_hit = maxi(summary.best_hit, amount)
		summary.log_floor(&"floor_damage_dealt", amount)


func _log_floor_start(floor_number: int) -> void:
	if not _finished:
		summary.begin_floor(floor_number)


## Hull given up as a price (Cultista) is not a hit: it keeps a boss flawless.
func _on_hull_paid(amount: int) -> void:
	_last_hp -= amount


func _on_hp_changed(hp: int, max_hp: int) -> void:
	if hp < _last_hp and max_hp == _last_max_hp and not _finished:  # not a ship or item changing max hp
		summary.damage_taken += _last_hp - hp
		summary.log_floor(&"floor_damage_taken", _last_hp - hp)
		summary.longest_streak = maxf(summary.longest_streak, summary.time - _last_hit_time)
		_last_hit_time = summary.time
		summary.killer = HitSource.current()
		if _boss_fight:
			_hit_in_boss = true
	_last_hp = hp
	_last_max_hp = max_hp


func _on_loot_changed(money: int, minerals: int) -> void:
	if not _finished:
		summary.money_earned += maxi(0, money - _last_money)
		summary.minerals_earned += maxi(0, minerals - _last_minerals)
	_last_money = money
	_last_minerals = minerals


func _on_card_played(card: CardData, _slot: int) -> void:
	if not _finished:
		summary.cards_played += 1
		if card != null:
			summary.cards_by_id[card.id] = int(summary.cards_by_id.get(card.id, 0)) + 1
			if _profile != null:
				_profile.add_stat(ProfileStats.card_played(card.id))


## A drawn card counts as seen in the codex.
func _on_card_drawn(card: CardData, _slot: int) -> void:
	if card != null:
		_see(CodexCatalog.CARD, card.id)


func _on_milestone_reached(milestone: MilestoneData) -> void:
	if not summary.milestones.has(milestone):
		summary.milestones.append(milestone)


## The last stage's boss fell: counts the win (+Núcleos, win stats) and saves
## it without ending the run. Only the first call counts.
func record_win() -> void:
	if _finished or won or _profile == null:
		return
	won = true
	_profile.add_stat(ProfileStats.RUNS_WON)
	if ship_id != &"":
		_profile.add_stat(ProfileStats.ship_wins(ship_id))
	_give_cores(rewards.per_win if rewards != null else 0)
	_profile.check_milestones(snapshot())
	_profile.save_if_dirty()
	run_won.emit()


## The ship keeps jumping after winning on `win_floor`: from here on the run
## counts depth, and its bosses close no stage.
func start_endless(win_floor: int) -> void:
	summary.stage = start_stage + bosses_this_run - 1
	summary.win_floor = win_floor
	if _profile != null and ship_id != &"":
		_depth_before = _profile.get_stat(ProfileStats.ship_best(ship_id, RunSummary.DEPTH))


## The boss of the secret stage fell. True the first time ever on this profile
## (and always in test mode, which shows the prize but does not count).
func record_true_win() -> bool:
	if _finished or summary.true_ending:
		return false
	summary.true_ending = true
	if _profile == null:
		return false
	var game: Node = get_node_or_null(^"/root/Game")
	if game != null and bool(game.get(&"is_test_mode")):
		return true
	var is_first: bool = _profile.get_stat(ProfileStats.TRUE_WINS) == 0
	_profile.add_stat(ProfileStats.TRUE_WINS)
	_profile.save_if_dirty()
	return is_first


## Threat levels: extra Núcleos, and the ship's highest level won. Test mode
## does not count.
func _on_run_won() -> void:
	var game: Node = get_node_or_null(^"/root/Game")
	if summary.ship == null or (game != null and bool(game.get(&"is_test_mode"))):
		return
	var level: int = DifficultyModifiers.threat_level
	var open_now: int = ThreatLevels.highest_open(_profile, summary.ship)
	if level > 0:
		_give_cores(rewards.per_threat_level * level if rewards != null else 0)
		_profile.set_stat_max(ProfileStats.ship_threat(ship_id), level)
	var open_after: int = ThreatLevels.highest_open(_profile, summary.ship)
	# The ship's first win opens level 1 (it was counted just before this).
	if open_after > open_now or int(_profile.get_stat(ProfileStats.ship_wins(ship_id))) == 1:
		summary.threat_opened = open_after
	_profile.save_if_dirty()


## Counts the win and ends the run.
func win_run() -> void:
	record_win()
	finish_run(RunSummary.Reason.VICTORY)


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
	summary.cores = cores_earned
	_profile.add_cores(amount)
	_profile.add_stat(ProfileStats.CORES_EARNED, amount)


func _on_enemy_died(data: EnemyData, _position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player:
		_profile.add_stat(ProfileStats.ENEMIES_KILLED)
		if data != null:
			_profile.add_stat(ProfileStats.enemy_kills(data.id))


func _on_boss_fight_started(_boss: Boss) -> void:
	_boss_fight = true
	_hit_in_boss = false


func _on_boss_defeated(boss: BossData, _position: Vector2) -> void:
	bosses_this_run += 1
	var stage: int = start_stage + bosses_this_run - 1
	_profile.add_stat(ProfileStats.BOSSES_KILLED)
	if boss != null:
		_profile.add_stat(ProfileStats.boss(boss.id))
	if summary.win_floor == 0:
		_profile.add_stat(ProfileStats.stage_boss(stage))
	if _boss_fight and not _hit_in_boss:
		flawless_bosses += 1
		if ship_id != &"":
			_profile.add_stat(ProfileStats.flawless_boss(ship_id))
	_boss_fight = false
	_give_cores(rewards.for_boss(stage) if rewards != null else 0)
	_profile.check_milestones(snapshot())
	if ship_id != &"":
		_profile.add_stat(ProfileStats.ship_bosses(ship_id))
	_profile.save_if_dirty()


func _on_wave_cleared(_wave: WaveData) -> void:
	_profile.add_stat(ProfileStats.FLOORS_CLEARED)
	_give_cores(rewards.per_floor if rewards != null else 0)




func _on_floor_changed(floor_number: int) -> void:
	_profile.set_stat_max(ProfileStats.BEST_FLOOR, floor_number)
	if summary.win_floor > 0 and not _finished:
		summary.depth = floor_number - summary.win_floor
		if ship_id != &"":
			_profile.set_stat_max(ProfileStats.ship_best(ship_id, RunSummary.DEPTH), summary.depth)
		_profile.save_if_dirty()


func _on_item_added(item: ItemData) -> void:
	_profile.add_stat(ProfileStats.ITEMS_TAKEN)
	if item != null:
		if not _finished:
			summary.log_item(item)
		_profile.add_stat(ProfileStats.item_taken(item.id))
		_see(CodexCatalog.ITEM, item.id)


func _on_items_offered(items: Array[ItemData]) -> void:
	for item: ItemData in items:
		if item != null and not SecretSignal.is_fragment(item):
			_see(CodexCatalog.ITEM, item.id)


func _on_player_died() -> void:
	finish_run()
