extends SceneTree
## Automatic checks for the wave and money items of issue #72: Cebo de
## enjambre, Señal pirata, Caja fuerte, Imán de élites and Oleada doble, plus
## the spawner hooks they use (extra variants, repeated timeline).
## Run: godot --headless --path game -s res://tests/items/wave_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const ORBITER: EnemyData = preload("res://data/enemies/orbiter.tres")
const TITAN: EnemyAffix = preload("res://data/enemies/affixes/titan.tres")
const ITEMS_DIR: String = "res://data/items/"
const NEW_IDS: Array[String] = ["swarm_bait", "pirate_signal", "safe_box", "elite_magnet", "double_wave"]

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	await _test_swarm_bait()
	await _test_pirate_signal()
	await _test_safe_box()
	await _test_elite_magnet()
	await _test_double_wave()
	print("Wave items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _game_state() -> Node:
	return root.get_node(^"GameState")


func _item(id: String) -> ItemData:
	return load(ITEMS_DIR + id + ".tres") as ItemData


## A small run: player in the middle, spawner, scrap field (no random drops,
## so every piece counted comes from the item) and inventory.
func _new_run() -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var player: Player = PLAYER_SCENE.instantiate()
	world.add_child(player)
	player.global_position = Vector2(2000.0, 2000.0)
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 8
	spawner.rng_seed = 7
	world.add_child(spawner)
	var scrap := ScrapField.new()
	scrap.target = null
	scrap.drop_chance = 0.0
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


func _node_of(run: Dictionary, type: Variant) -> Node:
	for child: Node in (run.inventory as ItemInventory).get_children():
		if is_instance_of(child, type):
			return child
	return null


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


func _kill_all(spawner: WaveSpawner) -> void:
	for enemy: Enemy in spawner.get_active_enemies():
		enemy.take_damage(9999.0)


func _test_catalog() -> void:
	var pool: ItemPool = load(ITEMS_DIR + "item_pool.tres") as ItemPool
	var ids: Array[StringName] = []
	for item: ItemData in pool.items:
		ids.append(item.id)
	var missing: Array[String] = []
	for id: String in NEW_IDS:
		if not ids.has(StringName(id)):
			missing.append(id)
	_check(missing.is_empty(), "the pool offers the 5 new items (missing %s)" % [missing])
	_check(_item("swarm_bait").rarity == ItemData.Rarity.FILLER
			and _item("pirate_signal").rarity == ItemData.Rarity.FILLER
			and _item("safe_box").rarity == ItemData.Rarity.FILLER
			and _item("elite_magnet").rarity == ItemData.Rarity.UPGRADE
			and _item("double_wave").rarity == ItemData.Rarity.KEY, "tiers: 3 filler, 1 upgrade, 1 key")
	var designed: bool = true
	for id: String in NEW_IDS:
		designed = designed and ItemIconDesigns.has_design(StringName(id))
	_check(designed, "each new item has its own neon icon")


func _test_swarm_bait() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var scrap: ScrapField = run.scrap
	(run.inventory as ItemInventory).add_item(_item("swarm_bait"))
	var node: SwarmBaitNode = _node_of(run, SwarmBaitNode) as SwarmBaitNode
	spawner.start_wave(_wave(ORBITER, 2), run.player)
	await _frames(1)
	_check(spawner.alive_count == 2, "the squad does not come at once")
	node._process(4.1)
	var swarm: int = spawner.alive_count - 2
	_check(swarm == 5, "Cebo de enjambre: +1 squad of 5 weak enemies after 4 s (%d)" % swarm)
	_kill_all(spawner)
	await _frames(1)
	_check(scrap.get_count() == 5, "each one drops scrap for sure, the regular ones do not (%d)" % scrap.get_count())
	# Next floor: the old swarm is forgotten, a new one comes.
	scrap.clear()
	spawner.start_wave(_wave(ORBITER, 1), run.player)
	node.spawn_now()
	_check(spawner.alive_count == 6, "it comes again every floor")
	spawner.stop_wave()
	spawner.start_wave(_wave(ORBITER, 1), run.player, WaveSpawner.TimelineMode.NONE)
	node.spawn_now()
	_check(spawner.alive_count == 0, "no swarm on floors whose event spawns its own enemies")
	await _end_run(run)


func _test_pirate_signal() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var scrap: ScrapField = run.scrap
	var state: Node = _game_state()
	(run.inventory as ItemInventory).add_item(_item("pirate_signal"))
	var node: PirateSignalNode = _node_of(run, PirateSignalNode) as PirateSignalNode
	var data: PirateSignalEffect = node.effect as PirateSignalEffect
	_check(is_equal_approx(data.chance, 0.2), "Señal pirata: 20 % of floors")
	# Chance per floor, measured (fixed seed: the same count every run).
	node._rng.seed = 5
	var hits: int = 0
	for i: int in 1000:
		node._on_wave_started(null)
		hits += 1 if node._arrive_in >= 0.0 else 0
	_check(absf(float(hits) / 1000.0 - 0.2) < 0.04, "about 1 floor in 5 gets a pirate (%d of 1000)" % hits)
	# Killed in time: scrap, no money lost.
	state.call(&"add_loot", 100, 0)
	spawner.start_wave(_wave(ORBITER, 1), run.player)
	# The floor's own roll may have scheduled a pirate: cancel it, so the long
	# _process() calls below never bring a second one in.
	node._arrive_in = -1.0
	node.spawn_now()
	var pirate: Enemy = node.pirate
	_check(pirate != null and pirate.data == data.enemy and spawner.alive_count == 2, "the pirate joins the floor")
	pirate.take_damage(9999.0)
	await _frames(1)
	_check(scrap.get_count() == data.scrap_pieces and int(state.get(&"money")) == 100,
			"shot down: %d scrap, money safe" % scrap.get_count())
	# Escapes: steals 15 % and leaves the floor.
	node.spawn_now()
	var alive: int = spawner.alive_count
	node._process(data.escape_time + 0.1)
	_check(int(state.get(&"money")) == 85, "it escapes after 15 s and steals 15 %% (%d left)" % int(state.get(&"money")))
	_check(spawner.alive_count == alive - 1 and node.pirate == null, "it leaves the field")
	_check(scrap.get_count() == data.scrap_pieces, "an escape drops no scrap")
	# Poor ship: never below 0, at least steal_min when there is money.
	state.call(&"add_loot", -int(state.get(&"money")) + 3, 0)
	node.spawn_now()
	node._process(data.escape_time + 0.1)
	_check(int(state.get(&"money")) == 0, "it takes what there is, never below 0")
	await _end_run(run)


func _test_safe_box() -> void:
	var run: Dictionary = _new_run()
	var state: Node = _game_state()
	(run.inventory as ItemInventory).add_item(_item("safe_box"))
	state.call(&"add_loot", 57, 0)
	(run.spawner as WaveSpawner).start_wave(_wave(ORBITER, 1), run.player)
	await _frames(1)
	_check(int(state.get(&"money")) == 62, "Caja fuerte: 57 -> 62 (1 per 10) when the floor starts (%d)" % int(state.get(&"money")))
	await _end_run(run)


func _test_elite_magnet() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var scrap: ScrapField = run.scrap
	# Plain floor without variants of its own: count variants over many enemies.
	var plain: WaveData = _wave(ORBITER, 20, 10)
	spawner.start_wave(plain, run.player)
	var before: int = _count_affixed(spawner)
	spawner.stop_wave()
	(run.inventory as ItemInventory).add_item(_item("elite_magnet"))
	_check(is_equal_approx(spawner.extra_affix_chance, 0.15) and spawner.extra_affixes.size() == 3,
			"Imán de élites: +15 % variant chance, with the 3 variants as fallback")
	spawner.start_wave(plain, run.player)
	var after: int = _count_affixed(spawner)
	_check(before == 0 and absf(float(after) / 200.0 - 0.15) < 0.06,
			"a floor with no variants now gets ~15 %% (%d of 200, before %d)" % [after, before])
	spawner.stop_wave()
	# A floor with its own variants keeps them and gets more.
	var mixed: WaveData = _wave(ORBITER, 20, 10)
	mixed.affix_chance = 0.1
	mixed.affixes = [TITAN]
	spawner.start_wave(mixed, run.player)
	var titans: int = 0
	for enemy: Enemy in spawner.get_active_enemies():
		titans += 1 if enemy.affix == TITAN else 0
	_check(titans == _count_affixed(spawner) and absf(float(titans) / 200.0 - 0.235) < 0.07,
			"floors with variants use their own list: 10 %% + 15 %% (%d of 200)" % titans)
	spawner.stop_wave()
	# Scrap: 3 per variant killed, nothing for plain ones.
	scrap.clear()
	spawner.start_wave(_wave(ORBITER, 4), run.player)
	var enemies: Array[Enemy] = spawner.get_active_enemies()
	var variants: int = _count_affixed(spawner)
	_kill_all(spawner)
	await _frames(1)
	_check(scrap.get_count() == variants * 3, "each variant killed drops 3 scrap (%d variants, %d pieces)" % [variants, scrap.get_count()])
	# A variant the player did not kill pays nothing.
	scrap.clear()
	spawner.start_wave(_wave(ORBITER, 1), run.player)
	var lone: Enemy = spawner.get_active_enemies()[0]
	lone.affix = TITAN
	(_node_of(run, EliteMagnetNode) as EliteMagnetNode).track(lone, 3)
	lone.destroy()
	await _frames(1)
	_check(scrap.get_count() == 0 and enemies.size() == 4, "a variant destroyed by the environment pays nothing")
	await _end_run(run)


func _count_affixed(spawner: WaveSpawner) -> int:
	var count: int = 0
	for enemy: Enemy in spawner.get_active_enemies():
		count += 1 if enemy.affix != null else 0
	return count


func _test_double_wave() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var inventory: ItemInventory = run.inventory
	inventory.add_item(_item("double_wave"))
	_check(spawner.extra_timeline_runs == 1, "Oleada doble: the timeline plays once more")
	var cleared: Array[int] = [0]
	var repeats: Array[int] = []
	spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] += 1)
	spawner.wave_repeated.connect(func(_w: WaveData, n: int) -> void: repeats.append(n))
	spawner.start_wave(_wave(ORBITER, 3), run.player)
	await _frames(1)
	_check(is_equal_approx(inventory.money_multiplier, 1.0), "a normal reward until the second wave comes")
	_kill_all(spawner)
	await _frames(2)
	_check(cleared[0] == 0 and repeats == [2] and spawner.is_running, "clearing the first wave brings the second")
	_check(spawner.alive_count == 3, "the second wave is the same squad again (%d)" % spawner.alive_count)
	_check(is_equal_approx(inventory.money_multiplier, 1.8) and is_equal_approx(inventory.minerals_multiplier, 1.8),
			"that floor pays x1,8")
	_kill_all(spawner)
	await _frames(2)
	_check(cleared[0] == 1 and repeats.size() == 1, "clearing the second wave ends the floor")
	spawner.start_wave(_wave(ORBITER, 1), run.player)
	_check(is_equal_approx(inventory.money_multiplier, 1.0), "the next floor starts back at x1")
	spawner.stop_wave()
	# Boss floors, events and skipped floors are never doubled.
	var boss_wave: WaveData = _wave(ORBITER, 1)
	boss_wave.boss = load("res://data/bosses/mother_leech.tres") as BossData
	spawner.start_wave(boss_wave, run.player)
	_check(spawner._runs_left == 0, "boss floors are not doubled")
	spawner.stop_wave()
	spawner.start_wave(_wave(ORBITER, 1), run.player, WaveSpawner.TimelineMode.LOOP)
	_check(spawner._runs_left == 0, "survive floors are not doubled")
	spawner.stop_wave()
	cleared[0] = 0
	spawner.start_wave(_wave(ORBITER, 2), run.player)
	spawner.finish_wave()
	_check(cleared[0] == 1 and repeats.size() == 1, "finish_wave (events, F3) ends the floor at once")
	await _end_run(run)
