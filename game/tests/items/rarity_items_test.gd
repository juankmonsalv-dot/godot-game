extends SceneTree
## Automatic checks for item rarities (1-4), the tier draw and the filler
## items of docs/design/item_rarity.md, plus decimal damage.
## Run: godot --headless --path game -s res://tests/items/rarity_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const TITAN: EnemyAffix = preload("res://data/enemies/affixes/titan.tres")
const ITEMS_DIR: String = "res://data/items/"
## Items of the rarity batch that are still in the pool (issue #72 removed the
## pure stat ones: they became cards or were dropped).
const NEW_IDS: Array[String] = ["hull_patch",
		"repair_kit", "small_condenser", "starter_spark", "coin_pouch", "ore_sack",
		"coupon", "ore_detector", "small_magnet", "reinforced_hull", "crit_module",
		"kinetic_rounds", "momentum", "hunter_scope", "overclocked_cell", "overcharge_core",
		"volatile_rounds", "duplicator", "lead_storm"]
## Pool sizes per tier (filler, upgrade, key, legendary): the 36/24/14/8 of the
## rarity design, +1 legendary (star map, quests), -21 stat items and +5 wave
## and money items (issue #72), +2 upgrade, +2 key, +2 legendary cursed items (issue #73), +4 filler, +3 upgrade route items and +1 filler, +1 key cursed route items (issue #74).
const POOL_SIZES: Array[int] = [42, 51, 39, 26]
## The 21 pure stat items removed by issue #72. None may come back as an item.
const REMOVED_IDS: Array[String] = ["afterburner", "aux_thruster", "light_alloy", "spare_core",
		"calibrated_sight", "sharp_rounds", "hv_rounds", "coolant", "hair_trigger", "light_mag",
		"trigger_spring", "twitchy_trigger", "fine_powder", "long_barrel", "shock_absorber",
		"maneuver_fins", "tuned_engine", "rail_coil", "thick_slug", "phase_drive", "ballast"]

var _failures: int = 0


class Setup:
	var world: Node2D
	var player: Player
	var hand: CardHand
	var spawner: WaveSpawner
	var scrap: ScrapField
	var inventory: ItemInventory


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	_test_tier_draw()
	_test_boss_and_fallback()
	await _test_decimal_damage()
	await _test_bullet_items()
	_test_instant_and_economy_items()
	_test_card_items()
	await _test_volatile_rounds()
	_test_duplicator()
	print("Rarity items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _item(id: String) -> ItemData:
	return load(ITEMS_DIR + id + ".tres") as ItemData


func _pool() -> ItemPool:
	return load(ITEMS_DIR + "item_pool.tres") as ItemPool


func _card(cost: int) -> CardData:
	var card := CardData.new()
	card.id = &"test_card_%d" % cost
	card.cost = cost
	return card


func _setup() -> Setup:
	var s := Setup.new()
	s.world = Node2D.new()
	root.add_child(s.world)
	current_scene = s.world
	s.player = PLAYER_SCENE.instantiate()
	s.player.invulnerability_time = 0.0
	s.world.add_child(s.player)
	s.spawner = WaveSpawner.new()
	s.spawner.prewarm_count = 8
	s.spawner.rng_seed = 5
	s.world.add_child(s.spawner)
	s.scrap = ScrapField.new()
	s.scrap.target = s.player
	s.world.add_child(s.scrap)
	s.hand = CardHand.new()
	s.hand.auto_start = false
	s.hand.rng_seed = 3
	s.hand.collection = [_card(1), _card(1), _card(1), _card(1)]
	s.world.add_child(s.hand)
	s.inventory = ItemInventory.new()
	s.inventory.player = s.player
	s.inventory.card_hand = s.hand
	s.inventory.spawner = s.spawner
	s.inventory.scrap_field = s.scrap
	s.world.add_child(s.inventory)
	root.get_node(^"GameState").call(&"reset")
	return s


func _teardown(s: Setup) -> void:
	s.spawner.stop_wave()
	s.world.free()


## Starts a wave of `count` turrets placed `distance` px right of the ship.
func _turrets_near(s: Setup, count: int, distance: float) -> Array[Enemy]:
	var member := SquadMember.new()
	member.enemy = TURRET
	member.count = count
	var squad := SquadData.new()
	squad.members.append(member)
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	s.spawner.start_wave(wave, s.player)
	var enemies: Array[Enemy] = s.spawner.get_active_enemies()
	for enemy: Enemy in enemies:
		enemy.global_position = s.player.global_position + Vector2(distance, 0.0)
	return enemies


func _test_catalog() -> void:
	var pool: ItemPool = _pool()
	var ids: Array[StringName] = []
	for item: ItemData in pool.items:
		ids.append(item.id)
	var unique: bool = true
	for id: StringName in ids:
		unique = unique and ids.count(id) == 1
	_check(unique, "every item id is unique")
	var missing: Array[String] = []
	for id: String in NEW_IDS:
		if not ids.has(StringName(id)):
			missing.append(id)
	_check(missing.is_empty(), "the pool keeps the rarity batch items (missing %s)" % [missing])
	var back: Array[String] = []
	for id: String in REMOVED_IDS:
		if ids.has(StringName(id)) or ResourceLoader.exists(ITEMS_DIR + id + ".tres"):
			back.append(id)
	_check(back.is_empty(), "the 21 stat items are gone (still here: %s)" % [back])
	_check(_item("hull_patch").display_name == "Kit de soldadura", "Parche de casco is now Kit de soldadura")
	var sizes: Array[int] = []
	for tier: int in ItemData.Rarity.size():
		sizes.append(pool.get_items_of_rarity(tier).size())
	_check(sizes == POOL_SIZES, "pool sizes per tier are %s (%s)" % [POOL_SIZES, sizes])
	_check(_item("beam_emitter").rarity == ItemData.Rarity.LEGENDARY
			and _item("twin_barrel").rarity == ItemData.Rarity.KEY
			and _item("heavy_caliber").rarity == ItemData.Rarity.UPGRADE
			and _item("coin_pouch").rarity == ItemData.Rarity.FILLER, "old items keep the design's tiers")
	var legendary: ItemData = _item("duplicator")
	_check(legendary.get_rarity_label() == "Legendario (4)"
			and legendary.get_rarity_color() == ItemData.RARITY_COLORS[3], "rarity name, number and color")


func _test_tier_draw() -> void:
	var pool: ItemPool = _pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var draws: int = 4000
	for stage: int in [1, 3]:
		var counts: Array[int] = [0, 0, 0, 0]
		for i: int in draws:
			counts[pool.pick_random(1, rng, [], ItemData.Rarity.FILLER, stage)[0].rarity] += 1
		var weights: PackedFloat32Array = pool.get_weights(stage)
		var close: bool = true
		for tier: int in 4:
			var expected: float = weights[tier] / 100.0
			close = close and absf(float(counts[tier]) / draws - expected) < 0.03
		_check(close, "stage %d draws follow %s (%s of %d)" % [stage, weights, counts, draws])
	var no_doubles: bool = true
	for i: int in 300:
		var legends: int = 0
		for item: ItemData in pool.pick_random(6, rng, [], ItemData.Rarity.FILLER, 3):
			legends += 1 if item.rarity == ItemData.Rarity.LEGENDARY else 0
		no_doubles = no_doubles and legends <= 1
	_check(no_doubles, "never two legendaries in one offer")
	var picks: Array[ItemData] = pool.pick_random(3, rng, [&"coin_pouch"])
	_check(picks.size() == 3 and not picks.has(_item("coin_pouch")), "owned items are skipped")


func _test_boss_and_fallback() -> void:
	var pool: ItemPool = _pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var only_high: bool = true
	for i: int in 200:
		for item: ItemData in pool.pick_boss(2, rng):
			only_high = only_high and item.rarity >= ItemData.Rarity.KEY
	_check(only_high, "boss rewards are key or legendary only")
	# A pool with no fillers: a filler roll falls to... nothing below, so it goes up.
	var small := ItemPool.new()
	small.rarity_weights = PackedFloat32Array([100.0, 0.0, 0.0, 0.0])
	small.items = [_item("heavy_caliber"), _item("twin_barrel")]
	var up: Array[ItemData] = small.pick_random(1, rng)
	_check(up.size() == 1 and up[0].rarity == ItemData.Rarity.UPGRADE, "an empty tier goes up when nothing is below")
	small.rarity_weights = PackedFloat32Array([0.0, 0.0, 100.0, 0.0])
	small.items = [_item("coin_pouch"), _item("heavy_caliber")]
	var down: Array[ItemData] = small.pick_random(1, rng)
	_check(down.size() == 1 and down[0].rarity == ItemData.Rarity.UPGRADE, "an empty tier goes one tier down first")
	_check(small.pick_random(5, rng).size() == 2, "draws stop when the pool runs out")


func _test_decimal_damage() -> void:
	var s: Setup = _setup()
	var enemy: Enemy = _turrets_near(s, 1, 300.0)[0]
	enemy.max_health = 10
	enemy.health = 10
	for i: int in 4:
		enemy.take_damage(1.25)
	_check(enemy.health == 5, "4 hits of 1,25 remove exactly 5 (%d left)" % enemy.health)
	enemy.take_damage(0.5)
	_check(enemy.health == 5, "half a point does not show yet")
	enemy.take_damage(0.5)
	_check(enemy.health == 4, "the next half completes it")
	await _frames(1)
	_teardown(s)


func _test_bullet_items() -> void:
	var s: Setup = _setup()
	var stats: ProjectileStats = s.player.get_projectile_stats()
	var base_damage: float = stats.damage
	s.inventory.add_item(_item("crit_module"))
	s.inventory.add_item(_item("hunter_scope"))
	stats = s.player.get_projectile_stats()
	_check(is_equal_approx(stats.crit_chance, 0.1), "Módulo crítico: 10 % crit chance")
	stats.crit_chance = 1.0
	var titan: Enemy = _turrets_near(s, 1, 300.0)[0]
	titan.affix = TITAN
	_check(is_equal_approx(stats.damage_against(titan), base_damage * 2.0 * 1.25),
			"crit x2 and Mira de cazador x1,25 vs variants (%.2f)" % stats.damage_against(titan))
	stats.crit_chance = 0.0
	titan.affix = null
	_check(is_equal_approx(stats.damage_against(titan), base_damage), "plain enemies take plain damage")
	s.inventory.add_item(_item("kinetic_rounds"))
	var faster := ProjectileModifier.new()
	faster.speed_multiplier = 1.1
	s.player.add_projectile_modifier(faster)
	_check(is_equal_approx(s.player.get_projectile_stats().damage, base_damage * 1.1),
			"Balas cinéticas + 10 %% speed = +10 %% damage (%.3f)" % s.player.get_projectile_stats().damage)
	var attack_speed: float = s.player.attack_speed
	s.inventory.add_item(_item("lead_storm"))
	_check(is_equal_approx(s.player.attack_speed, attack_speed * 2.0)
			and is_equal_approx(s.player.get_projectile_stats().inaccuracy_degrees, 10.0),
			"Tormenta de plomo: x2 attack speed, ±10° spread")
	s.inventory.add_item(_item("momentum"))
	_check(is_equal_approx(s.player.moving_attack_speed_bonus, 0.15), "Inercia: +15 % while moving")
	await _frames(1)
	_teardown(s)


func _test_instant_and_economy_items() -> void:
	var s: Setup = _setup()
	s.player.take_damage(3 * Balance.HULL_UNIT)
	var hurt: int = s.player.hp
	s.inventory.add_item(_item("hull_patch"))
	_check(s.player.hp == hurt + 2 * Balance.HULL_UNIT, "Parche de casco repairs two blocks (%d -> %d)" % [hurt, s.player.hp])
	s.inventory.add_item(_item("repair_kit"))
	_check(s.player.hp == s.player.max_hp, "Kit de reparación repairs everything")
	var max_hp: int = s.player.max_hp
	s.player.take_damage(Balance.HULL_UNIT)
	s.inventory.add_item(_item("reinforced_hull"))
	_check(s.player.max_hp == max_hp + Balance.HULL_UNIT and s.player.hp == max_hp, "Casco reforzado: +60 max hull and repairs 60")
	var state: Node = root.get_node(^"GameState")
	s.inventory.add_item(_item("coin_pouch"))
	s.inventory.add_item(_item("ore_sack"))
	_check(int(state.get(&"money")) == 25 and int(state.get(&"minerals")) == 10, "Monedero +25 money, Saco +10 minerals")
	s.inventory.add_item(_item("coupon"))
	s.inventory.add_item(_item("ore_detector"))
	_check(is_equal_approx(s.inventory.money_multiplier, 1.1) and is_equal_approx(s.inventory.minerals_multiplier, 1.15),
			"Cupón +10 % money, Detector +15 % minerals")
	var radius: float = s.scrap.pickup_radius
	s.inventory.add_item(_item("small_magnet"))
	_check(is_equal_approx(s.scrap.pickup_radius, radius * 1.3), "Imán pequeño: +30 % pickup radius")
	_check(s.inventory.items.size() == 8, "instant items still count as owned")
	_teardown(s)


func _test_card_items() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("starter_spark"))
	s.inventory.add_item(_item("overclocked_cell"))
	s.hand.start_floor()
	var start: float = s.hand.energy
	s.spawner.wave_cleared.emit(WaveData.new())
	s.hand.end_floor()
	s.hand.start_floor()
	_check(is_equal_approx(s.hand.energy, minf(start + 1.0, s.hand.max_energy)),
			"Célula sobrecargada: +1 energy on the next floor (%.1f -> %.1f)" % [start, s.hand.energy])
	s.hand.end_floor()
	s.hand.start_floor()
	_check(is_equal_approx(s.hand.energy, start), "the bonus is used once")
	s.inventory.add_item(_item("overcharge_core"))
	var attack_speed: float = s.player.attack_speed
	s.hand.add_energy(10.0)
	s.hand.play_slot(0)
	s.hand.play_slot(1)
	_check(is_equal_approx(s.player.attack_speed, attack_speed * 1.6),
			"Núcleo sobrecargado: 2 cards = +60 %% attack speed (%.2f -> %.2f)" % [attack_speed, s.player.attack_speed])
	s.hand.end_floor()
	_check(is_equal_approx(s.player.attack_speed, attack_speed), "the buff ends with the floor")
	_teardown(s)


func _test_volatile_rounds() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("volatile_rounds"))
	s.player.global_position = Vector2(400.0, 400.0)
	var enemies: Array[Enemy] = _turrets_near(s, 3, 400.0)
	enemies[1].global_position = enemies[0].global_position + Vector2(40.0, 0.0)
	enemies[2].global_position = enemies[0].global_position + Vector2(0.0, 600.0)
	var near_health: int = enemies[1].health
	var far_health: int = enemies[2].health
	enemies[0].take_damage(9999.0)
	await _frames(2)
	_check(enemies[1].health == near_health - 30 or not enemies[1].is_active,
			"Balas volátiles: a kill hurts the enemy next to it (%d -> %d)" % [near_health, enemies[1].health])
	_check(enemies[2].health == far_health, "far enemies are safe")
	_teardown(s)


func _test_duplicator() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("crit_module"))
	s.inventory.add_item(_item("beam_emitter"))
	var offered: Array[ItemData] = []
	s.inventory.duplicate_requested.connect(func(choices: Array[ItemData]) -> void: offered.append_array(choices))
	s.inventory.add_item(_item("duplicator"))
	_check(offered.size() == 2 and offered[0].id == &"beam_emitter",
			"Duplicador offers your items, best rarity first (%d)" % offered.size())
	var crit: float = s.player.get_projectile_stats().crit_chance
	s.inventory.duplicate_item(_item("crit_module"))
	_check(is_equal_approx(s.player.get_projectile_stats().crit_chance, crit + 0.1)
			and s.inventory.is_doubled(&"crit_module"), "the chosen item counts twice")
	s.inventory.duplicate_item(_item("crit_module"))
	_check(is_equal_approx(s.player.get_projectile_stats().crit_chance, crit + 0.1), "an item is doubled only once")
	_check(s.inventory.items.size() == 3, "it stays one item in the list")
	_teardown(s)
