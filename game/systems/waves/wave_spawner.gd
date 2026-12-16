class_name WaveSpawner
extends Node2D
## Plays a WaveData timeline: each WaveSpawn drops a whole squad at one point
## on a ring around the target, and the spawner reports when the wave is cleared.
## Enemies and their bullets are pooled: created once and reused, never freed
## during play. Enemies whose data splits (leeches) drop their children where
## they die; the children count towards the same wave. So do the mines and
## escorts that some enemies drop while alive. Each enemy appears with the
## floor's health, speed and damage multipliers, plus DifficultyModifiers
## (bullet speed, fire rate, predictive aim; neutral unless the Test panel sets them).
## A floor can also bring a boss (WaveData.boss): it counts as one enemy, its
## minions count too, and defeating it ends the floor.
## Items tune every floor through the factors below (slows, extra squads,
## slower enemy bullets, more variants, a repeated timeline) and listen to
## enemy_spawned.
## Floor events (EventDirector) can loop the timeline or skip it
## (TimelineMode), hold wave_cleared until they are done (hold_clear) and end
## the wave themselves (finish_wave). Extra enemies: spawn_enemy_at().

signal wave_started(wave: WaveData)
## The floor rolled its enemy theme (null if the floor has none).
signal theme_rolled(theme: EnemyTheme)
signal squad_spawned(squad: SquadData, position: Vector2)
signal enemy_died(enemy_data: EnemyData, position: Vector2, killed_by_player: bool)
signal wave_cleared(wave: WaveData)
signal boss_spawned(boss: Boss)
signal boss_defeated(boss_data: BossData, position: Vector2)
## Every regular enemy that enters play (squads, splits, drops, minions).
signal enemy_spawned(enemy: Enemy)
## The field was cleared and the timeline starts again (Oleada doble).
## `wave_number` is 2 for the second wave, 3 for the third...
signal wave_repeated(wave: WaveData, wave_number: int)

const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const SPAWN_ATTEMPTS: int = 12
## Golden angle: spreads squad members evenly inside their circle.
const GOLDEN_ANGLE: float = 2.39996323
## Most enemies created ahead when a floor starts (late floors grow the pool).
const MAX_ENEMY_RESERVE: int = 200

## ONCE: the wave's timeline as written. LOOP: starts over when the last squad
## is out (survive events; never with a boss). NONE: no squads and no boss,
## the floor event spawns what it needs.
enum TimelineMode { ONCE, LOOP, NONE }

## Enemies created up front so the first wave does not stutter.
@export var prewarm_count: int = 64
## Play area in global coordinates. When set, squads appear inside it
## (still on the ring around the target). Empty = no limit.
@export var spawn_bounds: Rect2 = Rect2()
## Fixed seed for repeatable waves. 0 = random.
@export var rng_seed: int = 0

var current_wave: WaveData
## Floors roll an enemy theme and add its squads (the run turns it on; tests
## and sandboxes get exactly the squads their wave lists).
var themes_enabled: bool = false
## Enemy theme of the running floor and the threat it may still add.
var current_theme: EnemyTheme
var _theme_budget_left: int = 0
var alive_count: int = 0
var is_running: bool = false
## The boss on the field, if any.
var current_boss: Boss
var timeline_mode: TimelineMode = TimelineMode.ONCE
## While true, an empty field does not emit wave_cleared (a floor event ends
## the floor with finish_wave()). The EventDirector sets it per floor.
var hold_clear: bool = false

@export_group("Item effects")
## Extra speed factor for regular enemies (EMP slows them). Changing it also
## changes the enemies already in play.
@export var enemy_speed_factor: float = 1.0:
	set(value):
		enemy_speed_factor = maxf(0.0, value)
		for enemy: Enemy in get_active_enemies():
			enemy.set_speed_factor(enemy_speed_factor)
## Wait before an enemy's first shot is multiplied by this (Sabotage = 2).
@export var first_shot_delay_factor: float = 1.0
## Chance that each squad comes with a second copy of itself (Gamble = 0.5).
@export_range(0.0, 1.0) var extra_squad_chance: float = 0.0
## Speed of every enemy bullet, bosses included (Inverted gravity = 0.8).
@export var enemy_projectile_speed_factor: float = 1.0:
	set(value):
		enemy_projectile_speed_factor = maxf(0.0, value)
		if _projectiles != null:
			_projectiles.speed_factor = enemy_projectile_speed_factor
## Added to each floor's chance that an enemy comes as a variant (Imán de
## élites = 0.15). Rolled after the floor's own chance.
@export_range(0.0, 1.0) var extra_affix_chance: float = 0.0
## Variants for extra_affix_chance on floors that list none of their own.
@export var extra_affixes: Array[EnemyAffix] = []
## Times the whole timeline plays again once the field is cleared (Oleada
## doble = 1). Only floors without a boss and with a plain (ONCE) timeline.
@export_range(0, 5) var extra_timeline_runs: int = 0

var _target: Node2D
var _pool: Array[Enemy] = []
var _elapsed: float = 0.0
## Per WaveSpawn: how many copies of its squad already appeared.
var _spawned_times: PackedInt32Array = PackedInt32Array()
var _pending_squads: int = 0
var _rng := RandomNumberGenerator.new()
var _projectiles: EnemyProjectilePool
var _boss_pending: bool = false
## Repeats of the timeline still to come this floor (extra_timeline_runs).
var _runs_left: int = 0
var _wave_number: int = 1


func _ready() -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_projectiles = EnemyProjectilePool.new()
	_projectiles.name = &"EnemyProjectiles"
	_projectiles.speed_factor = enemy_projectile_speed_factor
	add_child(_projectiles)
	for i: int in prewarm_count:
		_pool.append(_create_enemy())
	set_process(false)


func start_wave(wave: WaveData, target: Node2D, mode: TimelineMode = TimelineMode.ONCE) -> void:
	stop_wave()
	_roll_theme(wave, mode)
	current_wave = wave
	timeline_mode = mode
	_target = target
	_elapsed = 0.0
	_spawned_times.resize(wave.spawns.size())
	_spawned_times.fill(0)
	_pending_squads = wave.get_total_squads() if mode != TimelineMode.NONE else 0
	alive_count = 0
	_boss_pending = wave.has_boss() and mode == TimelineMode.ONCE
	_runs_left = extra_timeline_runs if mode == TimelineMode.ONCE and not wave.has_boss() \
			and wave.get_total_squads() > 0 else 0
	_wave_number = 1
	var reserve: int = wave.projectile_reserve
	if _boss_pending:
		reserve = maxi(reserve, wave.boss.projectile_reserve)
	_projectiles.reserve(reserve)
	# Enemies too: carriers and mine layers push late floors past the prewarm,
	# and creating them mid-fight stutters. Done once, before the first squad.
	var expected: float = float(wave.get_total_enemies()) * (1.0 + extra_squad_chance)
	_reserve_enemies(mini(ceili(expected), MAX_ENEMY_RESERVE))
	is_running = true
	set_process(true)
	wave_started.emit(wave)
	_process(0.0)


## Ends the wave now: removes enemies (no enemy_died), the boss and the
## squads still to come, then emits wave_cleared. Floor events use it.
func finish_wave() -> void:
	if not is_running:
		return
	hold_clear = false
	_pending_squads = 0
	_boss_pending = false
	_runs_left = 0
	if current_boss != null:
		current_boss.queue_free()
		current_boss = null
	_despawn_enemies()
	alive_count = 0
	set_process(false)
	_check_cleared()


## Points every enemy in play at a new target, and the ones still to come.
## Events use it: enemies go for the core instead of the ship.
func set_target(target: Node2D) -> void:
	_target = target
	for enemy: Enemy in get_active_enemies():
		enemy.set_target(target)
	if is_instance_valid(current_boss):
		current_boss.set_target(target)


## True once every squad of the timeline (and the boss) has appeared.
## With hold_clear, an event checks this plus alive_count to see the field empty.
func is_timeline_done() -> bool:
	return is_running and _pending_squads <= 0 and not _boss_pending


## One enemy of the current wave at `spawn_position` (floor multipliers and
## item factors apply; it counts towards alive_count). For floor events.
func spawn_enemy_at(enemy_data: EnemyData, spawn_position: Vector2, affix: EnemyAffix = null) -> void:
	if is_running and enemy_data != null:
		_spawn_enemy(enemy_data, _clamp_to_bounds(spawn_position), affix)


## A whole squad on the ring around the target, as the timeline does.
func spawn_squad(squad: SquadData) -> void:
	if is_running and squad != null:
		_spawn_squad(squad)


## Removes every active enemy and enemy bullet without emitting enemy_died.
func stop_wave() -> void:
	is_running = false
	_runs_left = 0
	set_process(false)
	_boss_pending = false
	if current_boss != null:
		current_boss.queue_free()
		current_boss = null
	_despawn_enemies()
	alive_count = 0
	_projectiles.clear()


## Regular enemies in play right now (bosses not included). Builds an array:
## for effects that run now and then, not every frame.
func get_active_enemies() -> Array[Enemy]:
	var enemies: Array[Enemy] = []
	for child: Node in get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active:
			enemies.append(enemy)
	return enemies


## Hits every enemy in play, and the boss if `include_boss`, as if the player
## shot them (kills count, leeches split). With `lethal` false it never takes
## an enemy below 1 health. Radiation uses it.
func damage_all_enemies(amount: int, include_boss: bool = true, lethal: bool = true) -> void:
	if not is_running or amount <= 0:
		return
	for enemy: Enemy in get_active_enemies():
		var hit: int = amount if lethal else mini(amount, enemy.health - 1)
		if hit > 0:
			enemy.take_damage(hit)
	if include_boss and is_instance_valid(current_boss) and current_boss.is_fighting:
		current_boss.apply_damage(amount)


## The pool every enemy and boss bullet comes from (events change how it is
## drawn or listen to where shots come from).
func get_projectile_pool() -> EnemyProjectilePool:
	return _projectiles


## Enemy bullets currently in flight.
func get_projectile_count() -> int:
	return _projectiles.active_count


func _process(delta: float) -> void:
	_elapsed += delta
	var spawns: Array[WaveSpawn] = current_wave.spawns
	if timeline_mode == TimelineMode.NONE:
		spawns = []
	for i: int in spawns.size():
		var spawn: WaveSpawn = spawns[i]
		# Cheap checks first: has_squads() builds an array, keep it off most frames.
		if _spawned_times[i] >= spawn.times or _elapsed < spawn.start_time:
			continue
		if not spawn.has_squads():
			continue
		var due: int = spawn.times
		if spawn.interval > 0.0:
			due = mini(spawn.times, int((_elapsed - spawn.start_time) / spawn.interval) + 1)
		while _spawned_times[i] < due:
			_spawn_squad(_themed(spawn.pick_squad(_rng)))
			var extra_chance: float = extra_squad_chance + DifficultyModifiers.extra_squad_chance
			if extra_chance > 0.0 and _rng.randf() < extra_chance:
				_spawn_squad(spawn.pick_squad(_rng))
			_spawned_times[i] += 1
			_pending_squads -= 1
	if _boss_pending and _elapsed >= current_wave.boss_start_time:
		_boss_pending = false
		_spawn_boss(current_wave.boss)
	if _pending_squads <= 0 and not _boss_pending:
		if timeline_mode == TimelineMode.LOOP and current_wave.get_total_squads() > 0:
			# Survive: the timeline starts over right after its last squad.
			_elapsed = 0.0
			_spawned_times.fill(0)
			_pending_squads = current_wave.get_total_squads()
			return
		set_process(false)
		_check_cleared()


## Picks the floor's theme and threat budget (regular timeline floors only).
func _roll_theme(wave: WaveData, mode: TimelineMode) -> void:
	current_theme = null
	_theme_budget_left = 0
	if not themes_enabled or mode != TimelineMode.ONCE or wave.has_boss() or wave.get_total_squads() == 0:
		return
	current_theme = ThemeCatalog.pick_theme(wave.stage, _rng)
	var floor_number: int = 1
	var state: Node = get_node_or_null(^"/root/GameState")
	if state != null:
		floor_number = int(state.get(&"floor_number"))
	_theme_budget_left = ThemeCatalog.budget_for(wave.stage, floor_number)
	theme_rolled.emit(current_theme)


## Sometimes swaps a timeline squad for one of the floor's theme, within budget.
func _themed(squad: SquadData) -> SquadData:
	if current_theme == null or _theme_budget_left <= 0 or _rng.randf() >= ThemeCatalog.THEME_CHANCE:
		return squad
	var themed: SquadData = ThemeCatalog.pick_squad(current_theme, _theme_budget_left, _rng)
	if themed == null:
		return squad
	_theme_budget_left -= EnemyTheme.squad_threat(themed)
	return themed


func _spawn_squad(squad: SquadData) -> void:
	var center: Vector2 = _pick_spawn_position()
	var total: int = squad.get_size()
	var index: int = 0
	for member: SquadMember in squad.members:
		for n: int in member.count:
			# Sunflower layout: even spacing for any squad size.
			var radius: float = squad.spread * sqrt((float(index) + 0.5) / float(total))
			var offset: Vector2 = Vector2.from_angle(float(index) * GOLDEN_ANGLE) * radius
			var affix: EnemyAffix = member.affix if member.affix != null else _roll_affix()
			_spawn_enemy(member.enemy, _clamp_to_bounds(center + offset), affix)
			index += 1
	squad_spawned.emit(squad, center)


func _spawn_boss(boss_data: BossData) -> void:
	var boss: Boss = boss_data.scene.instantiate() as Boss
	if boss == null:
		push_error("WaveSpawner: boss scene of '%s' is not a Boss" % boss_data.id)
		return
	boss.setup(boss_data, _target, _projectiles, spawn_bounds)
	boss.minions_requested.connect(_on_minions_requested)
	boss.defeated.connect(_on_boss_defeated)
	add_child(boss)
	var spawn_position: Vector2 = boss.clamp_to_arena(_pick_spawn_position(), boss_data.arena_margin)
	boss.start(spawn_position)
	current_boss = boss
	alive_count += 1
	boss_spawned.emit(boss)


func _spawn_enemy(enemy_data: EnemyData, spawn_position: Vector2, affix: EnemyAffix = null) -> void:
	var enemy: Enemy = _pool.pop_back() if not _pool.is_empty() else _create_enemy()
	enemy.move_bounds = spawn_bounds
	enemy.activate(enemy_data, _target, spawn_position, _projectiles,
			current_wave.enemy_health_multiplier * DifficultyModifiers.enemy_health,
			current_wave.enemy_speed_multiplier * DifficultyModifiers.enemy_speed,
			current_wave.enemy_damage_multiplier * DifficultyModifiers.enemy_damage, affix)
	_apply_difficulty(enemy)
	if enemy_speed_factor != 1.0:
		enemy.set_speed_factor(enemy_speed_factor)
	if first_shot_delay_factor != 1.0:
		enemy.delay_first_shot(first_shot_delay_factor)
	alive_count += 1
	enemy_spawned.emit(enemy)


## Predictive aim, bullet speed and fire rate (DifficultyModifiers, issue #63).
func _apply_difficulty(enemy: Enemy) -> void:
	var fire_rate: float = DifficultyModifiers.get_fire_rate(current_wave)
	var projectile_speed: float = DifficultyModifiers.get_projectile_speed(current_wave)
	var chance: float = DifficultyModifiers.get_predictive_chance(current_wave)
	var predictive: bool = chance > 0.0 and _rng.randf() < chance
	if predictive or fire_rate != 1.0 or projectile_speed != 1.0:
		enemy.set_difficulty(fire_rate, projectile_speed, predictive)


## The floor's own variant roll, then the items' extra chance.
## Set by EventDirector for the floor's event: this variant appears with
## this chance on any enemy that has none.
var event_affix: EnemyAffix
var event_affix_chance: float = 0.0


func _roll_affix() -> EnemyAffix:
	if event_affix != null and _rng.randf() < event_affix_chance:
		return event_affix
	var affix: EnemyAffix = current_wave.roll_affix(_rng)
	if affix != null or extra_affix_chance <= 0.0:
		return affix
	var choices: Array[EnemyAffix] = current_wave.affixes if not current_wave.affixes.is_empty() else extra_affixes
	if choices.is_empty() or _rng.randf() >= extra_affix_chance:
		return null
	return choices[_rng.randi() % choices.size()]


## A random point on the ring around the target, inside spawn_bounds if set.
func _pick_spawn_position() -> Vector2:
	var center: Vector2 = _target.global_position if is_instance_valid(_target) else global_position
	var point: Vector2 = center
	for attempt: int in SPAWN_ATTEMPTS:
		point = center + Vector2.from_angle(_rng.randf() * TAU) * _random_radius()
		if not spawn_bounds.has_area() or spawn_bounds.has_point(point):
			return point
	# Target is in a tight corner: spawn toward the middle of the play area.
	var inward: Vector2 = center.direction_to(spawn_bounds.get_center())
	return _clamp_to_bounds(center + inward.rotated(_rng.randf_range(-0.5, 0.5)) * _random_radius())


func _random_radius() -> float:
	return _rng.randf_range(current_wave.spawn_radius_min, current_wave.spawn_radius_max)


func _clamp_to_bounds(point: Vector2) -> Vector2:
	if not spawn_bounds.has_area():
		return point
	return point.clamp(spawn_bounds.position, spawn_bounds.end)


## Makes sure at least `count` pooled enemies exist (free or in play).
func _reserve_enemies(count: int) -> void:
	var existing: int = _pool.size() + alive_count
	while existing < count:
		_pool.append(_create_enemy())
		existing += 1


func _create_enemy() -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	add_child(enemy)
	enemy.died.connect(_on_enemy_died)
	enemy.spawn_requested.connect(_on_enemy_spawn_requested)
	enemy.heal_requested.connect(_on_enemy_heal_requested)
	return enemy


func _on_enemy_died(enemy: Enemy, killed_by_player: bool) -> void:
	var enemy_data: EnemyData = enemy.data
	var death_position: Vector2 = enemy.global_position
	# Children first, and before the parent goes back to the pool: the wave can
	# never look cleared in between, and the parent node is not reused for them.
	if killed_by_player and is_running and enemy_data.splits():
		_spawn_split(enemy_data, death_position)
	_pool.append(enemy)
	alive_count -= 1
	enemy_died.emit(enemy_data, death_position, killed_by_player)
	_check_cleared()


## Drops `split_count` children evenly around the death point.
func _spawn_split(parent: EnemyData, center: Vector2) -> void:
	_spawn_ring(parent.split_into, parent.split_count, center, parent.radius)


## `count` enemies evenly spaced on a circle of `radius` around `center`.
func _spawn_ring(enemy_data: EnemyData, count: int, center: Vector2, radius: float) -> void:
	var start_angle: float = _rng.randf() * TAU
	for i: int in count:
		var offset: Vector2 = Vector2.from_angle(start_angle + TAU * float(i) / float(count)) * radius
		_spawn_enemy(enemy_data, _clamp_to_bounds(center + offset))


## Carriers and mine layers: deferred, the enemy asks during a physics step.
func _on_enemy_spawn_requested(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if enemy_data != null and count > 0:
		_spawn_from_enemy.call_deferred(enemy_data, count, center)


func _spawn_from_enemy(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if not is_running:
		return
	if count == 1:
		_spawn_enemy(enemy_data, _clamp_to_bounds(center))
	else:
		_spawn_ring(enemy_data, count, center, enemy_data.radius * 2.5)


func _on_enemy_heal_requested(source: Enemy, center: Vector2, radius: float, amount: int) -> void:
	var radius_squared: float = radius * radius
	for child: Node in get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy != source and enemy.is_active \
				and enemy.global_position.distance_squared_to(center) <= radius_squared:
			if source.data.heal_as_shield:
				enemy.grant_shield(amount, source.data.shield_grant_cap)
			else:
				enemy.heal(amount)


func _on_minions_requested(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if enemy_data != null and count > 0:
		# Deferred: the boss may ask in the middle of a physics step.
		_spawn_minions.call_deferred(enemy_data, count, center)


func _spawn_minions(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if is_running and current_boss != null:
		_spawn_ring(enemy_data, count, center, enemy_data.radius * 2.0)


## The boss ends the floor: its minions and the squads still to come go away.
func _on_boss_defeated(boss: Boss) -> void:
	if boss != current_boss:
		return
	current_boss = null  # It frees itself after its death burst.
	var boss_position: Vector2 = boss.global_position
	_pending_squads = 0
	_runs_left = 0
	set_process(false)
	_despawn_enemies()
	alive_count = 0
	boss_defeated.emit(boss.data, boss_position)
	_check_cleared()


func _despawn_enemies() -> void:
	for child: Node in get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active:
			enemy.despawn()
			_pool.append(enemy)


func _check_cleared() -> void:
	if is_running and _pending_squads <= 0 and not _boss_pending and alive_count <= 0 \
			and not hold_clear:
		if _runs_left > 0:
			_repeat_timeline()
			return
		is_running = false
		_projectiles.clear()
		wave_cleared.emit(current_wave)


## Oleada doble: the field is empty, the same timeline starts again.
func _repeat_timeline() -> void:
	_runs_left -= 1
	_wave_number += 1
	_elapsed = 0.0
	_spawned_times.fill(0)
	_pending_squads = current_wave.get_total_squads()
	set_process(true)
	wave_repeated.emit(current_wave, _wave_number)
