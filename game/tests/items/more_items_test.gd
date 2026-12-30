extends SceneTree
## Automatic checks for the issue #34 items (cards, scrap, bosses, events,
## defense). Items are unique per run.
## Run: godot --headless --path game -s res://tests/items/more_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const FORTRESS: BossData = preload("res://data/bosses/fortress.tres")
const ITEMS_DIR: String = "res://data/items/"
const NEW_IDS: Array[String] = ["quick_cell", "discharge", "hot_start", "blood_pact", "foundry",
		"scrap_plating", "giant_slayer", "trophy", "long_range_radar", "insurance",
		"repulse_wave"]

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
	_test_unique_items()
	_test_card_items()
	_test_blood_pact()
	await _test_scrap_items()
	_test_boss_items()
	await _test_discharge()
	await _test_repulse_wave()
	_test_event_items()
	print("More items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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
	s.hand.collection = [_card(2), _card(2), _card(2), _card(2)]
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


## Starts a wave of `count` turrets and places them `distance` px right of the ship.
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
	var pool: ItemPool = load(ITEMS_DIR + "item_pool.tres") as ItemPool
	var found: int = 0
	var ids: Array[StringName] = []
	for item: ItemData in pool.items:
		if NEW_IDS.has(String(item.id)):
			found += 1
		ids.append(item.id)
	_check(found == NEW_IDS.size(), "the pool offers the 12 new items (%d)" % found)
	_check(pool.items.size() >= 46, "the pool has at least 46 items (%d)" % pool.items.size())
	var unique: bool = true
	for id: StringName in ids:
		unique = unique and ids.count(id) == 1
	_check(unique, "every item id is unique")


func _test_unique_items() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("heavy_caliber"))
	var pool: ItemPool = load(ITEMS_DIR + "item_pool.tres") as ItemPool
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var repeated: bool = false
	for i: int in 200:
		for item: ItemData in pool.pick_random(3, rng, s.inventory.get_owned_ids()):
			repeated = repeated or item.id == &"heavy_caliber"
	_check(not repeated, "an item the ship has is never offered again")
	_teardown(s)


func _test_card_items() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("quick_cell"))
	_check(is_equal_approx(s.hand.seconds_per_energy, 2.4), "Célula rápida: 3 s -> 2,4 s per energy")
	s.inventory.add_item(_item("hot_start"))
	s.hand.start_floor()
	_check(is_equal_approx(s.hand.energy, s.hand.max_energy), "Arranque en caliente: floors start full")
	_teardown(s)


func _test_blood_pact() -> void:
	var s: Setup = _setup()
	var hp: int = s.player.hp
	var max_hp: int = s.player.max_hp
	var damage: float = s.player.damage
	var buff := StatBuffEffect.new()
	buff.stat = &"damage"
	buff.flat = 1.0
	var card: CardData = _card(2)
	card.effects = [buff]
	var repair: CardData = _card(2)
	repair.effects = [HealEffect.new()]
	s.hand.start_floor()
	s.hand.add_energy(-10.0)
	s.hand.set_slot_card(0, card)
	_check(not s.hand.play_slot(0) and s.player.hp == hp, "without the item: no energy, no card")
	s.inventory.add_item(_item("blood_pact"))
	_check(s.player.max_hp == max_hp and s.hand.get_card_cost(card) == 2,
			"Pacto de sangre: max hull and costs do not change")
	s.hand.add_energy(1.0)
	_check(s.hand.get_slot_state(0) == CardHand.SlotState.READY and s.hand.play_slot(0)
			and s.player.hp == hp - Balance.HULL_UNIT and is_equal_approx(s.hand.energy, 1.0),
			"Pacto de sangre: short of energy, the card costs one block of hull and no energy")
	_check(is_equal_approx(s.player.damage, damage + 2.0), "a card paid with hull works twice")
	s.hand.add_energy(1.0)
	s.hand.set_slot_card(0, card)
	_check(s.hand.play_slot(0) and s.player.hp == hp - Balance.HULL_UNIT and is_zero_approx(s.hand.energy)
			and is_equal_approx(s.player.damage, damage + 3.0),
			"with enough energy it pays energy and works once")
	s.hand.set_slot_card(0, repair)
	_check(not s.hand.play_slot(0) and s.player.hp == hp - Balance.HULL_UNIT, "repair cards cannot be paid with hull")
	s.hand.set_slot_card(0, card)
	s.player.hp = Balance.HULL_UNIT
	_check(not s.hand.play_slot(0) and s.player.hp == Balance.HULL_UNIT, "never pays the last block of hull")
	s.player.hp = hp
	s.hand.end_floor()
	_check(not s.hand.play_slot(0) and s.player.hp == hp, "no hull payments between floors")
	_teardown(s)


func _test_scrap_items() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("foundry"))
	s.inventory.add_item(_item("scrap_plating"))
	s.hand.start_floor()
	s.hand.end_floor()  # no regen while counting
	s.hand.add_energy(-10.0)
	s.player.hp = 2
	# The magnet brings scattered pieces in, so the count does not depend on the scatter.
	s.scrap.magnet = true
	s.scrap.drop(s.player.global_position, 5)
	await _frames(30)
	_check(is_equal_approx(s.hand.energy, 1.0), "Fundición: 5 pieces = +1 energy (%.2f)" % s.hand.energy)
	s.scrap.drop(s.player.global_position, 15)
	await _frames(30)
	_check(s.player.hp == 2 + Balance.HULL_UNIT, "Blindaje de chatarra: 20 pieces repair one block (hp %d)" % s.player.hp)
	_teardown(s)


func _test_boss_items() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("giant_slayer"))
	var boss := Boss.new()
	boss.data = FORTRESS
	boss.max_health = 100
	boss.health = 100
	boss.is_fighting = true
	s.spawner.boss_spawned.emit(boss)
	_check(is_equal_approx(boss.damage_taken_multiplier, 1.5), "Matagigantes: bosses take x1.5")
	for i: int in 4:
		boss.apply_damage(1)
	_check(boss.health == 94, "four 1-damage hits deal 6 (health %d)" % boss.health)
	boss.free()
	s.inventory.add_item(_item("trophy"))
	var max_hp: int = s.player.max_hp
	s.player.hp = Balance.HULL_UNIT
	s.spawner.boss_defeated.emit(FORTRESS, Vector2.ZERO)
	_check(s.player.max_hp == max_hp + Balance.HULL_UNIT and s.player.hp == s.player.max_hp,
			"Trofeo: +60 max hull and full repair (%d/%d)" % [s.player.hp, s.player.max_hp])
	_teardown(s)


func _test_discharge() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("discharge"))
	s.player.global_position = Vector2(400.0, 400.0)
	var near: Array[Enemy] = _turrets_near(s, 2, 100.0)
	near[1].global_position = s.player.global_position + Vector2(900.0, 0.0)
	var health_near: int = near[0].health
	var health_far: int = near[1].health
	s.hand.start_floor()
	s.hand.add_energy(10.0)
	s.hand.play_slot(0)
	# A 2-cost card: 1 + 2 = 3 damage.
	_check(near[0].health == health_near - 3 or not near[0].is_active,
			"Descarga: a 2-cost card deals 3 nearby (%d -> %d)" % [health_near, near[0].health])
	_check(near[1].health == health_far, "Descarga: far enemies are safe")
	await _frames(1)
	_teardown(s)


func _test_repulse_wave() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("repulse_wave"))
	s.player.global_position = Vector2(400.0, 400.0)
	var enemies: Array[Enemy] = _turrets_near(s, 1, 120.0)
	var health: int = enemies[0].health
	var pool: EnemyProjectilePool = s.spawner.get_projectile_pool()
	pool.fire(s.player.global_position + Vector2(-150.0, 0.0), Vector2.UP, 10.0, 1, 5.0, Color.WHITE)
	pool.fire(s.player.global_position + Vector2(-900.0, 0.0), Vector2.UP, 10.0, 1, 5.0, Color.WHITE)
	var bullets: int = pool.active_count
	s.player.take_damage(1)
	_check(pool.active_count == bullets - 1, "Onda de rechazo: wipes nearby bullets only (%d -> %d)" % [bullets, pool.active_count])
	_check(enemies[0].health == health - 30, "Onda de rechazo: 30 damage to nearby enemies")
	s.player.heal(1)
	_check(pool.active_count == bullets - 1, "healing does not trigger it")
	await _frames(1)
	_teardown(s)


func _test_event_items() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("long_range_radar"))
	s.inventory.add_item(_item("insurance"))
	_check(is_equal_approx(s.inventory.event_chance_bonus, 0.25)
			and is_equal_approx(s.inventory.event_money_multiplier, 1.5)
			and s.inventory.failed_event_money == 30, "Radar and Seguro set the event bonuses")
	_teardown(s)

