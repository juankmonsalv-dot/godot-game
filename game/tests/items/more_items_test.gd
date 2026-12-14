extends SceneTree
## Automatic checks for the issue #34 items (cards, scrap, bosses, events,
## defense), stackable items and the pre-boss hangar.
## Run: godot --headless --path game -s res://tests/items/more_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const HANGAR_SCENE: PackedScene = preload("res://ui/menus/hangar/hangar_screen.tscn")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const FORTRESS: BossData = preload("res://data/bosses/fortress.tres")
const ITEMS_DIR: String = "res://data/items/"
const NEW_IDS: Array[String] = ["quick_cell", "discharge", "hot_start", "blood_pact", "foundry",
		"scrap_plating", "giant_slayer", "trophy", "long_range_radar", "insurance",
		"repulse_wave", "afterburner"]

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
	_test_stacking()
	_test_card_items()
	await _test_scrap_items()
	_test_boss_items()
	await _test_discharge()
	await _test_repulse_wave()
	_test_event_items()
	await _test_hangar()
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
	_check(pool.items.size() == 46, "the pool has 46 items (%d)" % pool.items.size())
	var unique: bool = true
	for id: StringName in ids:
		unique = unique and ids.count(id) == 1
	_check(unique, "every item id is unique")


func _test_stacking() -> void:
	var s: Setup = _setup()
	var hair: ItemData = _item("hair_trigger")
	var speed: float = s.player.attack_speed
	s.inventory.add_item(hair)
	s.inventory.add_item(hair)
	_check(s.inventory.count_item(&"hair_trigger") == 2, "items stack: two copies held")
	_check(is_equal_approx(s.player.attack_speed, speed * 1.25 * 1.25), "each copy applies again")
	_check(s.inventory.get_owned_ids() == [&"hair_trigger"], "owned ids list each item once")
	_check(s.inventory.get_maxed_ids().is_empty(), "an item without max_stacks is never maxed")
	s.inventory.add_item(_item("glass_cannon"))
	_check(s.inventory.get_maxed_ids() == [&"glass_cannon"], "max_stacks 1: maxed after one copy")
	var pool: ItemPool = load(ITEMS_DIR + "item_pool.tres") as ItemPool
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var offered_maxed: bool = false
	var offered_stack: bool = false
	for i: int in 200:
		for item: ItemData in pool.pick_random(3, rng, s.inventory.get_maxed_ids()):
			offered_maxed = offered_maxed or item.id == &"glass_cannon"
			offered_stack = offered_stack or item.id == &"hair_trigger"
	_check(not offered_maxed and offered_stack, "offers skip maxed items but repeat stackable ones")
	_teardown(s)


func _test_card_items() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(_item("quick_cell"))
	_check(is_equal_approx(s.hand.seconds_per_energy, 2.4), "Célula rápida: 3 s -> 2,4 s per energy")
	s.inventory.add_item(_item("hot_start"))
	s.hand.start_floor()
	_check(is_equal_approx(s.hand.energy, s.hand.max_energy), "Arranque en caliente: floors start full")
	var hp: int = s.player.max_hp
	s.inventory.add_item(_item("blood_pact"))
	_check(s.player.max_hp == hp - 1, "Pacto de sangre: -1 max hull")
	_check(s.hand.get_card_cost(_card(2)) == 1 and s.hand.get_card_cost(_card(0)) == 0,
			"Pacto de sangre: cards cost 1 less, never below 0")
	s.hand.add_energy(-10.0)
	s.hand.add_energy(1.0)
	_check(s.hand.play_slot(0) and is_zero_approx(s.hand.energy), "a 2-cost card plays with 1 energy")
	s.inventory.add_item(_item("afterburner"))
	_check(is_equal_approx(s.player.move_speed, 320.0 * 1.2), "Postquemador: +20 % speed")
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
	_check(s.player.hp == 3, "Blindaje de chatarra: 20 pieces repair 1 (hp %d)" % s.player.hp)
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
	s.player.hp = 1
	s.spawner.boss_defeated.emit(FORTRESS, Vector2.ZERO)
	_check(s.player.max_hp == max_hp + 1 and s.player.hp == s.player.max_hp,
			"Trofeo: +1 max hull and full repair (%d/%d)" % [s.player.hp, s.player.max_hp])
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
	_check(enemies[0].health == health - 1, "Onda de rechazo: 1 damage to nearby enemies")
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


func _test_hangar() -> void:
	var hangar: HangarScreen = HANGAR_SCENE.instantiate()
	root.add_child(hangar)
	var cards: CardPool = load("res://data/cards/reward_pool.tres") as CardPool
	var items: ItemPool = load(ITEMS_DIR + "item_pool.tres") as ItemPool
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var chosen: Array = []
	hangar.choices_made.connect(func(card: CardData, item: ItemData) -> void: chosen.append_array([card, item]))
	hangar.open("Fortaleza", cards, items, [], rng)
	await process_frame
	var card_views: Array[Node] = hangar.get_node(^"%Cards").get_children()
	var item_views: Array[Node] = hangar.get_node(^"%Items").get_children()
	_check(hangar.visible and card_views.size() == 3 and item_views.size() == 3, "hangar shows 3 cards and 3 items")
	var rare_enough: bool = true
	for view: Node in item_views:
		rare_enough = rare_enough and (view as ItemView).item.rarity >= ItemData.Rarity.UNCOMMON
	_check(rare_enough, "hangar items are uncommon or better")
	_check(not hangar.can_confirm(), "cannot leave without picking")
	hangar.select(1, -1)
	_check(not hangar.can_confirm(), "a card alone is not enough")
	hangar.select(-1, 2)
	hangar.confirm()
	_check(not hangar.visible and chosen.size() == 2 and chosen[0] == (card_views[1] as CardView).card
			and chosen[1] == (item_views[2] as ItemView).item, "confirm sends the picked card and item")
	# Only commons left (everything else maxed): it still fills the row.
	var commons_only: Array[StringName] = []
	for item: ItemData in items.items:
		if item.rarity != ItemData.Rarity.COMMON:
			commons_only.append(item.id)
	var picked: Array[ItemData] = hangar.pick_items(items, commons_only, rng)
	_check(picked.size() == 3, "falls back to commons when no better item is left")
	hangar.free()
