extends SceneTree
## Automatic checks for the second content batch: 24 items (scrap, cards, ship
## ability, time, economy). One test per item.
## Run: godot --headless --path game -s res://tests/items/batch_2_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const POOL: ItemPool = preload("res://data/items/item_pool.tres")
const ITEMS_DIR: String = "res://data/items/"
const NEW_IDS: Array[String] = ["cargo_net", "flight_recorder", "flight_medal", "launch_catapult", "coolant_tank", "taximeter", "last_bell", "return_coil", "gravity_anchor", "scrap_compactor", "ticket_punch", "plasma_wake", "spiked_bumper", "streak_counter", "decoy_projector", "chrono_brake", "laser_guillotine", "twin_reactor", "salvage_drone", "pocket_hole", "chronos_heart", "golden_hull", "combat_ai", "star_forge"]
## Items without a trigger: nothing to hear.
const SILENT_IDS: Array[String] = ["coolant_tank", "gravity_anchor"]

var _failures: int = 0


class TestAbility:
	extends ShipAbility

	func _init() -> void:
		id = &"dash"
		cooldown = 10.0

	func activate(_controller: ShipAbilityController) -> bool:
		return true


class TestCard:
	extends CardData

	var times_played: int = 0

	func play(_target: Node, _buffs: StatBuffs) -> void:
		times_played += 1


class Setup:
	var world: Node2D
	var player: Player
	var hand: CardHand
	var spawner: WaveSpawner
	var scrap: ScrapField
	var inventory: ItemInventory
	var ability: ShipAbilityController


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	await _test_scrap_items()
	_test_money_items()
	_test_card_items()
	_test_ability_items()
	await _test_plasma_wake()
	_test_decoy()
	await _test_stats_and_streak()
	_test_bumper()
	await _test_time_items()
	await _test_guillotine()
	await _test_pocket_hole()
	_test_combat_ai()
	_test_star_forge()
	print("Batch 2 items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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
	var card := TestCard.new()
	card.id = &"test_card_%d" % cost
	card.cost = cost
	return card


func _money() -> int:
	return int(root.get_node(^"GameState").get(&"money"))


## The runtime node of the only item with effects in the inventory.
func _node(s: Setup) -> Variant:
	return s.inventory.get_child(0)


func _give(s: Setup, id: String) -> void:
	s.inventory.add_item(_item(id))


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
	s.ability = ShipAbilityController.new()
	s.ability.ability = TestAbility.new()
	s.ability.player = s.player
	s.player.add_child(s.ability)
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
	var bank: SoundBank = load("res://data/audio/sound_bank.tres")
	var sounds: Array[StringName] = []
	for sound: SoundData in bank.sounds:
		sounds.append(sound.id)
	var missing: Array[String] = []
	for id: String in NEW_IDS:
		if not POOL.items.has(_item(id)) or not ItemIconDesigns.has_design(StringName(id)):
			missing.append(id)
		if not SILENT_IDS.has(id) and not sounds.has(StringName("item_" + id)):
			missing.append(id + " (sound)")
	_check(missing.is_empty(), "all 24 are in the pool with icon and sound (missing %s)" % [missing])


func _test_scrap_items() -> void:
	var s: Setup = _setup()
	var life: float = s.scrap.lifetime
	_give(s, "cargo_net")
	_check(is_equal_approx(s.scrap.lifetime, life * 2.0), "Red de carga: scrap lasts twice as long")
	_turrets_near(s, 1, 400.0)
	s.scrap.drop(Vector2(300.0, 0.0), 4)
	s.spawner.get_active_enemies()[0].take_damage(9999)
	await _frames(120)
	_check(s.scrap.get_count() == 0 and _money() >= 4, "Red de carga: what is left flies in when the floor ends (%d left, money %d)" % [s.scrap.get_count(), _money()])
	_teardown(s)

	s = _setup()
	_give(s, "last_bell")
	var enemies: Array[Enemy] = _turrets_near(s, 2, 400.0)
	enemies[0].take_damage(9999)
	var early: int = s.scrap.get_count()
	enemies[1].take_damage(9999)
	_check(early == 0 and s.scrap.get_count() == 5, "Campana final: only the last enemy drops 5 pieces")
	_teardown(s)

	s = _setup()
	_give(s, "scrap_compactor")
	var enemy: Enemy = _turrets_near(s, 1, 100.0)[0]
	enemy.scale_health(20.0)
	var health: int = enemy.health
	s.scrap.pieces_collected.emit(11)
	var before: int = enemy.health
	s.scrap.pieces_collected.emit(1)
	_check(before == health and enemy.health == health - 90, "Compactadora: 12 pieces = a wave of 90 damage")
	_teardown(s)

	s = _setup()
	s.player.hp = 3 * Balance.HULL_UNIT
	_give(s, "salvage_drone")
	await _frames(2)
	s.scrap.drop(Vector2(350.0, 0.0), 25)
	await _frames(150)
	_check(s.scrap.get_count() == 0 and s.player.hp == 4 * Balance.HULL_UNIT, "Dron chatarrero: brings the scrap, 25 pieces repair one block")
	_teardown(s)


func _test_money_items() -> void:
	var s: Setup = _setup()
	_give(s, "flight_medal")
	_turrets_near(s, 1, 400.0)[0].take_damage(9999)
	var clean: int = _money()
	var enemy: Enemy = _turrets_near(s, 1, 400.0)[0]
	s.player.take_damage(1)
	enemy.take_damage(9999)
	_check(clean == 15 and _money() == 15, "Medalla de vuelo: 15 for a clean floor, nothing after a hit")
	_teardown(s)

	s = _setup()
	_give(s, "golden_hull")
	root.get_node(^"GameState").call(&"add_loot", 30, 0)
	var hp: int = s.player.hp
	s.player.take_damage(1)
	var paid: bool = s.player.hp == hp and _money() == 5
	s.player.take_damage(1)
	_check(paid and s.player.hp == hp - 1 and _money() == 5, "Casco de oro: 25 of money per hit, then hull again")
	_teardown(s)


func _test_card_items() -> void:
	var s: Setup = _setup()
	s.hand.start_floor()
	_give(s, "taximeter")
	s.hand.add_energy(3.0)
	s.hand.play_slot(0)
	_check(_money() == 1, "Taxímetro: a card pays 1")
	_teardown(s)

	s = _setup()
	s.hand.start_floor()
	_give(s, "flight_recorder")
	var energy: float = s.hand.energy
	s.player.take_damage(1)
	_check(is_equal_approx(s.hand.energy, energy + 1.0), "Caja negra: a hit gives 1 energy")
	_teardown(s)

	s = _setup()
	_give(s, "ticket_punch")
	_turrets_near(s, 1, 400.0)
	s.hand.start_floor()
	s.hand.add_energy(-9.0)
	var free: bool = s.hand.get_card_cost(_card(2)) == 0 and s.hand.play_slot(0)
	_check(free and s.hand.get_card_cost(_card(2)) == 2 and not s.hand.play_slot(1),
			"Perforadora: the first card is free, the second is not")
	s.spawner.stop_wave()
	_turrets_near(s, 1, 400.0)[0].take_damage(9999)
	_check(s.hand.free_plays == 0, "Perforadora: an unused free card does not pile up")
	_teardown(s)


func _test_ability_items() -> void:
	var s: Setup = _setup()
	s.hand.start_floor()
	_give(s, "coolant_tank")
	_give(s, "return_coil")
	var energy: float = s.hand.energy
	s.ability.try_activate()
	_check(is_equal_approx(s.ability.get_cooldown_left(), 8.5), "Refrigerante: 10 s of cooldown become 8.5")
	_check(is_equal_approx(s.hand.energy, energy + 1.0), "Bobina de retorno: the ability gives 1 energy")
	_check(not s.ability.try_activate(), "one use only without Reactor gemelo")
	_teardown(s)

	s = _setup()
	_give(s, "twin_reactor")
	var twice: bool = s.ability.try_activate() and s.ability.try_activate()
	_check(twice and not s.ability.try_activate(), "Reactor gemelo: two uses in a row, not three")
	s.ability._process(10.0)
	var one: int = s.ability.get_charges()
	s.ability._process(10.0)
	_check(one == 1 and s.ability.get_charges() == 2 and s.ability.get_cooldown_left() == 0.0,
			"Reactor gemelo: uses come back one at a time")
	_teardown(s)


func _test_plasma_wake() -> void:
	var s: Setup = _setup()
	_give(s, "plasma_wake")
	var enemy: Enemy = _turrets_near(s, 1, 0.0)[0]
	enemy.scale_health(50.0)
	enemy.set_physics_process(false)
	enemy.monitoring = false
	var health: int = enemy.health
	await _frames(5)
	var idle: bool = enemy.health == health
	s.ability.try_activate()
	await _frames(63)
	var lost: int = health - enemy.health
	_check(idle and lost >= 60 and lost <= 90, "Estela de plasma: about 60 damage per second, only after the ability (%d)" % lost)
	_teardown(s)


func _test_decoy() -> void:
	var s: Setup = _setup()
	_give(s, "decoy_projector")
	var enemy: Enemy = _turrets_near(s, 1, 400.0)[0]
	s.ability.try_activate()
	var fooled: bool = s.spawner.get_target() != s.player and enemy._target == s.spawner.get_target()
	_node(s)._process(3.1)
	_check(fooled and enemy._target == s.player, "Señuelo: enemies go for the hologram for 3 s, then for the ship")
	var core := Node2D.new()
	s.world.add_child(core)
	s.spawner.set_target(core)
	_node(s).deploy()
	_check(s.spawner.get_target() == core, "Señuelo: does not pull enemies away from an event's core")
	_teardown(s)


func _test_stats_and_streak() -> void:
	var s: Setup = _setup()
	var damage: float = s.player.get_projectile_stats().damage
	_give(s, "gravity_anchor")
	s.player.velocity = Vector2.ZERO
	var still: float = s.player.get_projectile_stats().damage
	s.player.velocity = Vector2(200.0, 0.0)
	_check(is_equal_approx(still, damage * 1.3) and is_equal_approx(s.player.get_projectile_stats().damage, damage),
			"Ancla gravitatoria: +30 % damage only while still")
	_teardown(s)

	s = _setup()
	_give(s, "launch_catapult")
	var speed: float = s.player.move_speed
	var rate: float = s.player.attack_speed
	_turrets_near(s, 1, 400.0)
	var fast: bool = is_equal_approx(s.player.move_speed, speed * 1.3) and is_equal_approx(s.player.attack_speed, rate * 1.2)
	s.hand.get_buffs()._process(6.1)
	_check(fast and is_equal_approx(s.player.move_speed, speed) and is_equal_approx(s.player.attack_speed, rate),
			"Catapulta de salida: +30 % / +20 % for 6 s")
	_teardown(s)

	s = _setup()
	_give(s, "streak_counter")
	rate = s.player.attack_speed
	for i: int in 70:
		s.spawner.enemy_died.emit(TURRET, Vector2(900.0, 0.0), true)
	var top: float = s.player.attack_speed
	s.player.take_damage(1)
	_check(is_equal_approx(top, rate * 1.25) and is_equal_approx(s.player.attack_speed, rate),
			"Contador de racha: up to +25 %, a hit resets it")
	_teardown(s)
	await _frames(1)


func _test_bumper() -> void:
	var s: Setup = _setup()
	_give(s, "spiked_bumper")
	var enemies: Array[Enemy] = _turrets_near(s, 2, 80.0)
	enemies[1].scale_health(20.0)
	var health: int = enemies[1].health
	enemies[0].global_position = s.player.global_position + Vector2(20.0, 0.0)
	enemies[0]._on_contact(s.player)
	_check(enemies[1].health == health - 150 and s.scrap.get_count() == 1,
			"Parachoques de púas: a crash hurts the others and drops scrap")
	_teardown(s)


func _test_time_items() -> void:
	var s: Setup = _setup()
	_give(s, "chrono_brake")
	_turrets_near(s, 1, 400.0)
	s.player.take_damage(1)
	var slow: bool = is_equal_approx(s.spawner.enemy_speed_factor, 0.5) \
			and is_equal_approx(s.spawner.enemy_projectile_speed_factor, 0.5)
	_node(s)._process(3.1)
	_check(slow and is_equal_approx(s.spawner.enemy_speed_factor, 1.0)
			and is_equal_approx(s.spawner.enemy_projectile_speed_factor, 1.0), "Freno temporal: half speed for 3 s")
	_teardown(s)

	s = _setup()
	_give(s, "chronos_heart")
	_turrets_near(s, 1, 400.0)
	await _frames(15)
	var crawling: bool = is_equal_approx(s.spawner.enemy_speed_factor, 0.45)
	s.player.set_physics_process(false)
	s.player.velocity = Vector2(200.0, 0.0)
	await _frames(3)
	_check(crawling and is_equal_approx(s.spawner.enemy_speed_factor, 1.0)
			and is_equal_approx(s.spawner.enemy_projectile_speed_factor, 1.0), "Corazón de Cronos: slow only while still")
	_teardown(s)


func _test_guillotine() -> void:
	var s: Setup = _setup()
	_give(s, "laser_guillotine")
	var enemy: Enemy = _turrets_near(s, 1, 400.0)[0]
	enemy.max_health = 100
	enemy.health = 100
	var kills: Array[bool] = []
	s.spawner.enemy_died.connect(func(_d: EnemyData, _p: Vector2, mine: bool) -> void: kills.append(mine))
	enemy.take_damage(80)
	await _frames(2)
	var alive: bool = enemy.is_active
	enemy.take_damage(10)
	await _frames(2)
	_check(alive and not enemy.is_active and kills == [true], "Guillotina láser: 20 % lives, 10 % dies as your kill")
	_teardown(s)


func _test_pocket_hole() -> void:
	var s: Setup = _setup()
	_give(s, "pocket_hole")
	var enemies: Array[Enemy] = _turrets_near(s, 3, 500.0)
	enemies[0].global_position += Vector2(0.0, 150.0)
	enemies[1].global_position -= Vector2(0.0, 150.0)
	var width: float = enemies[0].global_position.distance_to(enemies[1].global_position)
	_node(s)._wait = 0.0
	await _frames(80)
	var after: float = enemies[0].global_position.distance_to(enemies[1].global_position)
	_check(after < width * 0.5, "Agujero de bolsillo: drags enemies together (%d -> %d px)" % [width, after])
	await _frames(20)
	_check(not is_instance_valid(_node(s).hole), "Agujero de bolsillo: closes by itself")
	_teardown(s)


func _test_combat_ai() -> void:
	var s: Setup = _setup()
	s.hand.start_floor()
	_give(s, "combat_ai")
	_turrets_near(s, 1, 400.0)
	var energy: float = s.hand.energy
	var cards: Array[CardData] = s.hand.hand.duplicate()
	var played: Array[CardData] = []
	s.hand.card_played.connect(func(card: CardData, _slot: int) -> void: played.append(card))
	_node(s)._process(12.1)
	_check(played.size() == 1 and played[0].times_played == 1 and s.hand.hand == cards
			and is_equal_approx(s.hand.energy, energy), "IA de combate: plays a card and spends nothing")
	_teardown(s)


func _test_star_forge() -> void:
	var s: Setup = _setup()
	_give(s, "star_forge")
	for i: int in 60:
		s.spawner.enemy_died.emit(TURRET, Vector2(900.0, 0.0), true)
	_check(s.inventory.forged_items == 1, "Forja estelar: 60 kills forge 1 item")
	var run: GDScript = load("res://levels/run/run_floor_end.gd")
	var rng := RandomNumberGenerator.new()
	var low: bool = true
	for item: ItemData in POOL.pick_weighted(40, rng, run.forge_weights, [], 0, 0):
		low = low and item.rarity <= ItemData.Rarity.UPGRADE
	_check(low, "Forja estelar: only filler and upgrade items")
	_teardown(s)
