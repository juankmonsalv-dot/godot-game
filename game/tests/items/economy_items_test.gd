extends SceneTree
## Automatic checks for the economy, floor effect and risk items: scrap drops
## and the magnet, loot multipliers, compound interest, EMP, radiation, fear,
## inverted gravity, sabotage, glass cannon, frenzy, gamble and bounties, plus
## a timing check with 200 enemies on the field.
## Run: godot --headless --path game -s res://tests/items/economy_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const ORBITER: EnemyData = preload("res://data/enemies/orbiter.tres")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const ITEMS_DIR: String = "res://data/items/"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	await _test_scrap_and_magnet()
	await _test_loot_items()
	await _test_compound_interest()
	await _test_emp()
	await _test_radiation()
	await _test_fear()
	await _test_spawner_tuning()
	await _test_glass_cannon_and_frenzy()
	await _test_gamble()
	await _test_bounty()
	await _test_load_with_200_enemies()
	print("Economy items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _seconds(time: float) -> void:
	var end: int = Time.get_ticks_msec() + int(time * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _game_state() -> Node:
	return root.get_node(^"GameState")


## A small run: player in the middle, spawner, scrap field and inventory.
func _new_run() -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var player: Player = PLAYER_SCENE.instantiate()
	world.add_child(player)
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 8
	spawner.rng_seed = 7
	world.add_child(spawner)
	var scrap := ScrapField.new()
	scrap.target = player
	world.add_child(scrap)
	var inventory := ItemInventory.new()
	inventory.player = player
	inventory.spawner = spawner
	inventory.scrap_field = scrap
	world.add_child(inventory)
	_game_state().call(&"reset")
	return {"world": world, "player": player, "spawner": spawner, "scrap": scrap, "inventory": inventory}


func _end_run(run: Dictionary) -> void:
	(run.spawner as WaveSpawner).stop_wave()
	(run.world as Node).queue_free()
	await _frames(2)


func _add(run: Dictionary, item_id: String) -> void:
	var item: Variant = load(ITEMS_DIR + item_id + ".tres")
	(run.inventory as ItemInventory).add_item(item)


## A floor of `times` copies of a squad of `count` enemies, `interval` apart.
func _wave(enemy_data: EnemyData, count: int, times: int = 1, interval: float = 0.0) -> WaveData:
	var member := SquadMember.new()
	member.enemy = enemy_data
	member.count = count
	var squad := SquadData.new()
	squad.members.append(member)
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	spawn.times = times
	spawn.interval = interval
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	return wave


func _start(run: Dictionary, wave: WaveData) -> void:
	(run.spawner as WaveSpawner).start_wave(wave, run.player)


func _test_catalog() -> void:
	var ids: Array[String] = ["scrap_magnet", "mining_contract", "compound_interest", "boss_loot",
			"emp_pulse", "radiation", "fear", "inverted_gravity", "sabotage",
			"glass_cannon", "frenzy", "gamble", "bounty_hunter"]
	var pool: Variant = load(ITEMS_DIR + "item_pool.tres")
	var in_pool: int = 0
	for entry: Variant in pool.items:
		if ids.has(String(entry.id)):
			in_pool += 1
	_check(in_pool == ids.size(), "the item pool offers the 13 new items (%d)" % in_pool)


func _test_scrap_and_magnet() -> void:
	var run: Dictionary = _new_run()
	var scrap: ScrapField = run.scrap
	var player: Player = run.player
	scrap.drop(player.global_position + Vector2(600.0, 0.0), 3)
	await _seconds(0.5)
	_check(scrap.get_count() == 3 and int(_game_state().get(&"money")) == 0, "far scrap stays on the floor without a magnet")
	scrap.drop(player.global_position + Vector2(4.0, 0.0), 1)
	await _frames(3)
	_check(int(_game_state().get(&"money")) == 1, "flying over scrap picks it up (+1)")
	_add(run, "scrap_magnet")
	_check(scrap.magnet, "Imán de chatarra turns the magnet on")
	await _seconds(1.5)
	_check(scrap.get_count() == 0 and int(_game_state().get(&"money")) == 4, "with the magnet far scrap flies in (money %d)" % int(_game_state().get(&"money")))
	await _end_run(run)


func _test_loot_items() -> void:
	var run: Dictionary = _new_run()
	var inventory: ItemInventory = run.inventory
	var player: Player = run.player
	_add(run, "mining_contract")
	_check(player.max_hp == 4 * Balance.HULL_UNIT and is_equal_approx(inventory.minerals_multiplier, 1.5),
			"Contrato minero: -60 max hull (%d), minerals x1.5" % player.max_hp)
	_add(run, "boss_loot")
	_check(inventory.boss_bonus_items == 1, "Botín de jefe: one free item after each boss")
	await _end_run(run)


func _test_compound_interest() -> void:
	var run: Dictionary = _new_run()
	_add(run, "compound_interest")
	_game_state().call(&"add_loot", 105, 0)
	_start(run, _wave(ORBITER, 1))
	await _frames(2)
	_check(int(_game_state().get(&"money")) == 115, "Interés compuesto: 105 -> 115 when the floor starts (%d)" % int(_game_state().get(&"money")))
	await _end_run(run)


func _test_emp() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var effect := EmpPulseEffect.new()
	effect.duration = 0.4
	var item := ItemData.new()
	item.id = &"emp_test"
	item.effects.append(effect)
	(run.inventory as ItemInventory).add_item(item)
	_start(run, _wave(ORBITER, 3, 2, 0.2))
	await _frames(1)
	var first: Enemy = spawner.get_active_enemies()[0]
	_check(is_equal_approx(spawner.enemy_speed_factor, 0.7) and is_equal_approx(first._speed_scale, 0.7),
			"EMP: enemies 30 % slower when the floor starts")
	await _seconds(0.3)
	var late_slowed: bool = true
	for enemy: Enemy in spawner.get_active_enemies():
		late_slowed = late_slowed and is_equal_approx(enemy._speed_scale, 0.7)
	_check(spawner.get_active_enemies().size() == 6 and late_slowed, "EMP: squads arriving during the pulse are slow too")
	await _seconds(0.3)
	var restored: bool = is_equal_approx(spawner.enemy_speed_factor, 1.0)
	for enemy: Enemy in spawner.get_active_enemies():
		restored = restored and is_equal_approx(enemy._speed_scale, 1.0)
	_check(restored, "EMP: normal speed again after the pulse")
	var real: Variant = load(ITEMS_DIR + "emp_pulse.tres")
	_check(is_equal_approx(real.effects[0].speed_factor, 0.7) and is_equal_approx(real.effects[0].duration, 5.0),
			"EMP item: -30 % for 5 s")
	await _end_run(run)


func _test_radiation() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var effect := RadiationEffect.new()
	effect.interval = 0.1
	var item := ItemData.new()
	item.id = &"radiation_test"
	item.effects.append(effect)
	(run.inventory as ItemInventory).add_item(item)
	_start(run, _wave(TURRET, 3))
	await _frames(1)
	var enemy: Enemy = spawner.get_active_enemies()[0]
	var start_health: int = enemy.health
	await _seconds(0.15)
	_check(enemy.health == start_health - 30, "Radiación: enemies lose health over time (%d -> %d)" % [start_health, enemy.health])
	await _seconds(0.6)
	_check(enemy.is_active and enemy.health == 1, "Radiación: never finishes them off (health %d)" % enemy.health)
	await _end_run(run)


func _test_fear() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	_add(run, "fear")
	_start(run, _wave(ORBITER, 4, 2, 0.1))
	await _frames(1)
	var first_ok: bool = spawner.get_active_enemies().size() == 4
	for enemy: Enemy in spawner.get_active_enemies():
		first_ok = first_ok and enemy.max_health == 45 and enemy.health == 45
	_check(first_ok, "Miedo: the first squad appears with half health (90 -> 45)")
	await _seconds(0.2)
	var full: int = 0
	for enemy: Enemy in spawner.get_active_enemies():
		if enemy.max_health == 90:
			full += 1
	_check(full == 4, "Miedo: the next squad has full health (%d of 4)" % full)
	await _end_run(run)


func _test_spawner_tuning() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	_add(run, "inverted_gravity")
	_add(run, "sabotage")
	_check(is_equal_approx(spawner.enemy_projectile_speed_factor, 0.8), "Gravedad invertida: enemy bullets x0.8")
	_start(run, _wave(TURRET, 4))
	await _frames(1)
	var delayed: bool = true
	var minimum: float = 2.0 * (TURRET.fire_windup + 0.5 * TURRET.fire_interval) - 0.05
	for enemy: Enemy in spawner.get_active_enemies():
		delayed = delayed and enemy._fire_cooldown >= minimum
	_check(delayed, "Sabotaje: turrets wait twice as long for their first shot")
	# A bullet fired through the pool flies at 80 % speed.
	var pool: EnemyProjectilePool = spawner.get_node(^"EnemyProjectiles")
	pool.fire(Vector2(5000.0, 5000.0), Vector2.RIGHT, 100.0, 1, 1.0, Color.WHITE)
	var slowest: float = INF
	for child: Node in pool.get_children():
		var bullet: EnemyProjectile = child as EnemyProjectile
		if bullet != null and bullet.visible and bullet.global_position.x >= 5000.0:
			var before: Vector2 = bullet.global_position
			await _frames(1)
			slowest = bullet.global_position.distance_to(before) * float(Engine.physics_ticks_per_second)
			break
	_check(absf(slowest - 80.0) < 2.0, "Gravedad invertida: a 100 px/s bullet flies at %.0f px/s" % slowest)
	await _end_run(run)


func _test_glass_cannon_and_frenzy() -> void:
	var run: Dictionary = _new_run()
	var player: Player = run.player
	_add(run, "glass_cannon")
	_check(player.max_hp == 2 * Balance.HULL_UNIT and player.get_projectile_stats().damage == 60,
			"Cañón de cristal: x2 damage (%d), half hull (%d)" % [player.get_projectile_stats().damage, player.max_hp])
	await _end_run(run)
	run = _new_run()
	player = run.player
	var base: float = player.attack_speed
	_add(run, "frenzy")
	_check(is_equal_approx(player.attack_speed, base), "Modo frenesí: no bonus at full hull")
	player.take_damage(player.max_hp - Balance.HULL_UNIT)
	_check(is_equal_approx(player.attack_speed, base * 1.8), "Modo frenesí: +80 %% at one block of hull (%.1f)" % player.attack_speed)
	player.heal(9999)
	_check(is_equal_approx(player.attack_speed, base), "Modo frenesí: bonus gone after healing")
	await _end_run(run)


func _test_gamble() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var inventory: ItemInventory = run.inventory
	_add(run, "gamble")
	_check(is_equal_approx(inventory.money_multiplier, 2.0) and is_equal_approx((run.scrap as ScrapField).value_multiplier, 2.0),
			"Apuesta: floor money and scrap x2")
	_start(run, _wave(ORBITER, 2, 40, 0.0))
	await _frames(1)
	var count: int = spawner.alive_count
	_check(count > 80 and count < 160, "Apuesta: about 50 %% more enemies (%d instead of 80)" % count)
	await _end_run(run)


func _test_bounty() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var scrap: ScrapField = run.scrap
	_add(run, "bounty_hunter")
	_start(run, _wave(TURRET, 6))
	await _frames(1)
	var marked: Array[Enemy] = []
	for enemy: Enemy in spawner.get_active_enemies():
		if enemy.is_marked:
			marked.append(enemy)
	_check(marked.size() == 1, "Cazarrecompensas: one enemy is marked (%d)" % marked.size())
	if marked.size() == 1:
		marked[0].global_position = (run.player as Player).global_position + Vector2(800.0, 0.0)
		marked[0].take_damage(99)
		_check(scrap.get_count() == 10, "Cazarrecompensas: the marked enemy drops 10 scrap (%d)" % scrap.get_count())
	await _end_run(run)
	# A new floor marks again, and a mark from an aborted floor never pays.
	run = _new_run()
	spawner = run.spawner
	_add(run, "bounty_hunter")
	_start(run, _wave(TURRET, 3))
	await _frames(1)
	_start(run, _wave(TURRET, 3))
	await _frames(1)
	var marks: int = 0
	for enemy: Enemy in spawner.get_active_enemies():
		if enemy.is_marked:
			marks += 1
	_check(marks == 1, "Cazarrecompensas: exactly one mark after a new floor (%d)" % marks)
	await _end_run(run)


func _test_load_with_200_enemies() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	for id: String in ["emp_pulse", "radiation", "fear", "bounty_hunter", "inverted_gravity", "sabotage", "scrap_magnet"]:
		_add(run, id)
	_start(run, _wave(TURRET, 25, 8, 0.0))
	await _frames(2)
	var enemies: int = spawner.get_active_enemies().size()
	var started: int = Time.get_ticks_usec()
	spawner.damage_all_enemies(1, true, false)
	spawner.enemy_speed_factor = 0.7
	spawner.enemy_speed_factor = 1.0
	var spent_ms: float = float(Time.get_ticks_usec() - started) / 1000.0
	_check(enemies == 200 and spent_ms < 4.0, "200 enemies: radiation tick + EMP on/off take %.2f ms" % spent_ms)
	await _end_run(run)
