extends SceneTree
## Automatic checks for the 23 faction items (docs/design/items-factions.md).
## Run: godot --headless --path game -s res://tests/items/faction_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const POOL: ItemPool = preload("res://data/items/item_pool.tres")
const ITEMS_DIR: String = "res://data/items/"
const NEW_IDS: Array[String] = ["hard_hat", "ore_cart", "sticky_charge", "mother_lode", "prize_ticket", "cotton_candy", "rubber_ball", "ringmaster_hat", "spare_mainspring", "pocket_watch", "borrowed_minute", "midnight_bell", "cap_shield", "root_network", "fruiting_body", "lantern", "broken_crown", "own_shadow", "total_eclipse", "white_noise", "homemade_antenna", "backup_copy", "unknown_source"]
## Items without a sound of their own.
const SILENT_IDS: Array[String] = ["hard_hat", "pocket_watch", "lantern", "broken_crown"]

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
	await _test_miners()
	await _test_carnival()
	await _test_clockmakers()
	await _test_mycelium()
	await _test_eclipse()
	await _test_signal()
	print("Faction items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


## A turret that stays where it is, with plenty of health.
func _dummy(s: Setup, distance: float) -> Enemy:
	var enemy: Enemy = _turrets_near(s, 1, distance)[0]
	_freeze(enemy)
	return enemy


func _freeze(enemy: Enemy) -> void:
	enemy.scale_health(100.0)
	enemy.set_physics_process(false)
	enemy.set_deferred(&"monitoring", false)


func _kill_signal(s: Setup, times: int, at: Vector2 = Vector2(900.0, 0.0)) -> void:
	for i: int in times:
		s.spawner.enemy_died.emit(TURRET, at, true)


func _pool_bullet(s: Setup, at: Vector2, way: Vector2) -> void:
	s.spawner.get_projectile_pool().fire(at, way, 100.0, 1, 5.0, Color.RED)


func _test_catalog() -> void:
	var bank: SoundBank = load("res://data/audio/sound_bank.tres")
	var sounds: Array[StringName] = []
	for sound: Variant in bank.sounds:
		sounds.append(sound.id)
	var missing: Array[String] = []
	for id: String in NEW_IDS:
		if not POOL.items.has(_item(id)) or not ItemIconDesigns.has_design(StringName(id)):
			missing.append(id)
		if not SILENT_IDS.has(id) and not sounds.has(StringName("item_" + id)):
			missing.append(id + " (sound)")
	_check(missing.is_empty(), "all 23 are in the pool with icon and sound (missing %s)" % [missing])


func _test_miners() -> void:
	var s: Setup = _setup()
	_give(s, "hard_hat")
	var field := AsteroidField.new()
	s.world.add_child(field)
	field._add_rock(s.player.global_position + Vector2(60.0, 0.0), 50.0, RandomNumberGenerator.new())
	field._add_rock(s.player.global_position + Vector2(400.0, 0.0), 50.0, RandomNumberGenerator.new())
	await _frames(2)
	_check(field.get_count() == 1 and s.scrap.get_count() == 1, "Casco de obra: breaks the rock it touches, for 1 scrap")
	_teardown(s)

	s = _setup()
	_give(s, "ore_cart")
	s.spawner.spawn_bounds = Rect2(-300.0, -300.0, 600.0, 600.0)
	var enemy: Enemy = _dummy(s, 0.0)
	enemy.global_position = Vector2(-270.0, -300.0)
	s.scrap.drop(Vector2(-280.0, -300.0), 1)
	var health: int = enemy.health
	await _frames(12)
	_check(enemy.health == health - 150 and _money() == 1, "Vagoneta: runs over enemies and brings scrap (%d, %d)" % [health - enemy.health, _money()])
	_check(OreCartEffect.point_on_border(Rect2(0.0, 0.0, 100.0, 50.0), 125.0) == Vector2(100.0, 25.0)
			and OreCartEffect.point_on_border(Rect2(0.0, 0.0, 100.0, 50.0), 275.0) == Vector2(0.0, 25.0),
			"Vagoneta: follows the four sides")
	_teardown(s)

	s = _setup()
	_give(s, "sticky_charge")
	enemy = _dummy(s, 300.0)
	health = enemy.health
	for i: int in 7:
		s.player.shot_fired.emit()
	s.player.hit_dealt.emit(enemy, enemy.global_position, 3.0, false)
	var none: bool = _node(s).charges.is_empty()
	s.player.shot_fired.emit()
	s.player.hit_dealt.emit(enemy, enemy.global_position, 3.0, false)
	await _frames(60)
	var waits: bool = enemy.health == health
	await _frames(40)
	_check(none and waits and enemy.health == health - 180, "Carga adhesiva: the 8th shot sticks 180 damage, 1.5 s later")
	_teardown(s)

	s = _setup()
	_give(s, "mother_lode")
	enemy = _dummy(s, 300.0)
	await _frames(2)
	var lode: Variant = _node(s).field
	var rocks: int = lode.get_count()
	var at: Vector2 = lode._centers[0]
	enemy.global_position = at + Vector2(100.0, 0.0)
	health = enemy.health
	lode.take_bullet(at, 200.0)
	var holds: bool = lode.get_count() == rocks
	lode.take_bullet(at, 40.0)
	_check(rocks == 3 and holds and lode.get_count() == 2 and enemy.health == health - 120
			and int(root.get_node(^"GameState").get(&"minerals")) == 5, "Veta madre: 3 rocks, each gives 5 minerals and 120 damage")
	# A real bullet reaches the rock through the wall hook.
	var bullet: PlayerProjectile = PlayerProjectile.create()
	var second: Vector2 = lode._centers[0]
	bullet.setup(second + Vector2(150.0, 0.0), Vector2.LEFT, 900.0, 300.0, 1.0)
	enemy.global_position = second + Vector2(0.0, 5000.0)
	s.world.add_child(bullet)
	await _frames(20)
	_check(lode.get_count() == 1, "Veta madre: the ship's bullets break them")
	_teardown(s)


func _test_carnival() -> void:
	var s: Setup = _setup()
	_give(s, "prize_ticket")
	for i: int in 400:
		s.spawner.wave_cleared.emit(null)
	var wins: int = _money() / 20
	_check(_money() % 20 == 0 and wins > 60 and wins < 140, "Boleto premiado: about 1 floor in 4 pays 20 (%d of 400)" % wins)
	_teardown(s)

	s = _setup()
	_give(s, "cotton_candy")
	var enemy: Enemy = _dummy(s, 300.0)
	_kill_signal(s, 1, enemy.global_position)
	await _frames(10)
	var slow: float = enemy._speed_factor
	await _frames(125)
	_check(is_equal_approx(slow, 0.6) and is_equal_approx(enemy._speed_factor, 1.0), "Algodón de azúcar: -40 %% speed for 2 s (%.2f)" % slow)
	_teardown(s)

	s = _setup()
	_give(s, "rubber_ball")
	enemy = _dummy(s, 150.0)
	enemy.global_position = s.player.global_position + Vector2.from_angle(s.player.global_rotation) * 150.0
	for i: int in 5:
		s.player.shot_fired.emit()
	var balls: int = _count_balls(s)
	s.player.shot_fired.emit()
	balls = _count_balls(s) * 10 + balls
	var health: int = enemy.health
	await _frames(30)
	_check(balls == 10 and enemy.health < health, "Pelota de goma: the 6th shot throws it and it hits (%d)" % (health - enemy.health))
	var ball: Variant = _node(s).throw_ball()
	ball.bounced = 2
	_check(is_equal_approx(ball.get_ratio(), 1.5 * 1.4) and ball.bounces_left == 6, "Pelota de goma: 6 bounces, +20 % each")
	_teardown(s)

	s = _setup()
	_give(s, "ringmaster_hat")
	var speed: float = s.player.move_speed
	var node: Variant = _node(s)
	node.start_act(RingmasterEffect.Act.KNIVES)
	var knives: bool = s.player.get_projectile_stats().pierce == 2
	node.start_act(RingmasterEffect.Act.FIRE)
	var fire: bool = s.player.get_projectile_stats().find_behavior(&"fire_trail") != null and s.player.get_projectile_stats().pierce == 0
	node.start_act(RingmasterEffect.Act.TRAPEZE)
	var trapeze: bool = is_equal_approx(s.player.move_speed, speed * 1.3)
	node.end_act()
	_check(knives and fire and trapeze and is_equal_approx(s.player.move_speed, speed)
			and s.player.projectile_modifiers.is_empty(), "Chistera: three acts, each undone")
	_turrets_near(s, 1, 400.0)
	var first: int = node.act
	s.spawner.stop_wave()
	_turrets_near(s, 1, 400.0)
	_check(first >= 0 and node.act >= 0 and node.act != first, "Chistera: a new act every floor")
	_teardown(s)


func _count_balls(s: Setup) -> int:
	var count: int = 0
	for child: Node in s.world.get_children():
		if child is BouncyBallEffect.Ball:
			count += 1
	return count


func _test_clockmakers() -> void:
	var s: Setup = _setup()
	_give(s, "spare_mainspring")
	_dummy(s, 400.0)
	var rate: float = s.player.attack_speed
	var node: Variant = _node(s)
	node._physics_process(11.9)
	var before: bool = is_equal_approx(s.player.attack_speed, rate)
	node._physics_process(0.2)
	var fast: bool = is_equal_approx(s.player.attack_speed, rate * 1.3)
	node._physics_process(2.0)
	_check(before and fast and is_equal_approx(s.player.attack_speed, rate), "Cuerda extra: +30 % for 2 s every 12 s")
	_teardown(s)

	s = _setup()
	_give(s, "pocket_watch")
	_dummy(s, 5000.0)
	var here: Vector2 = s.player.global_position
	_pool_bullet(s, here + Vector2(0.0, -100.0), Vector2.RIGHT)
	_pool_bullet(s, here + Vector2(0.0, -400.0), Vector2.RIGHT)
	await _frames(30)
	var spots: Array[float] = []
	for child: Node in s.spawner.get_projectile_pool().get_children():
		if child is EnemyProjectile and child.is_active:
			spots.append(child.global_position.x - here.x)
	spots.sort()
	_check(spots.size() == 2 and absf(spots[0] / spots[1] - 0.75) < 0.05, "Reloj de bolsillo: near bullets at 75 %% %s" % [spots])
	_teardown(s)

	s = _setup()
	_give(s, "borrowed_minute")
	_dummy(s, 5000.0)
	node = _node(s)
	var hp: int = s.player.hp
	s.player.take_damage(1)
	var waits: bool = s.player.hp == hp and node.debts.size() == 1
	node._physics_process(5.1)
	_check(waits and s.player.hp == hp - 1, "Minuto prestado: the hit lands 5 s later")
	s.player.take_damage(1)
	_kill_signal(s, 5)
	var owed: int = node.debts.size()
	_kill_signal(s, 1)
	node._physics_process(6.0)
	_check(owed == 1 and s.player.hp == hp - 1, "Minuto prestado: 6 kills cancel it")
	s.player.take_damage(1)
	s.spawner.finish_wave()
	node._physics_process(6.0)
	_check(s.player.hp == hp - 1, "Minuto prestado: clearing the floor cancels it")
	_teardown(s)

	s = _setup()
	_give(s, "midnight_bell")
	_dummy(s, 5000.0)
	s.player._shoot()
	await _frames(40)
	var held: int = MidnightBehavior.held.size()
	var bullet: PlayerProjectile = MidnightBehavior.held[0] if held > 0 else null
	var from: Vector2 = bullet.global_position
	await _frames(10)
	var still: bool = bullet.global_position.is_equal_approx(from)
	var damage: float = bullet.get_stats().damage
	MidnightBehavior.release_all(from + Vector2(0.0, 500.0), 1.6)
	await _frames(10)
	_check(held == 1 and still and MidnightBehavior.held.is_empty() and bullet.global_position.y > from.y + 80.0
			and is_equal_approx(bullet.get_stats().damage, damage * 1.6), "Las doce en punto: bullets wait, then fly to the target at +60 %")
	_give(s, "boomerang")
	s.player._shoot()
	await _frames(3)
	bullet = MidnightBehavior.held[0]
	MidnightBehavior.release_all(from, 1.6)
	_check(bullet._motion is BoomerangBehavior, "Las doce en punto: other motions take over after the bell")
	_teardown(s)


func _test_mycelium() -> void:
	var s: Setup = _setup()
	_give(s, "cap_shield")
	_dummy(s, 5000.0)
	var node: Variant = _node(s)
	for i: int in 3:
		_pool_bullet(s, node.get_cap_position(), Vector2.ZERO)
	await _frames(2)
	var stopped: bool = s.spawner.get_projectile_count() == 0 and node.hits_left == 0
	_pool_bullet(s, node.get_cap_position(), Vector2.ZERO)
	await _frames(2)
	var passes: bool = s.spawner.get_projectile_count() == 1
	node._physics_process(8.1)
	_check(stopped and passes and node.hits_left == 3, "Sombrero escudo: stops 3 bullets, back in 8 s")
	_teardown(s)

	s = _setup()
	_give(s, "root_network")
	var enemies: Array[Enemy] = _turrets_near(s, 5, 300.0)
	for i: int in enemies.size():
		_freeze(enemies[i])
		enemies[i].global_position += Vector2(0.0, 40.0 * i)
	var health: int = enemies[1].health
	s.player.hit_dealt.emit(enemies[0], enemies[0].global_position, 10.0, false)
	s.player.hit_dealt.emit(enemies[0], enemies[0].global_position, 10.0, false)
	_check(enemies[1].health == health - 3 and enemies[3].health == health - 3 and enemies[4].health == health
			and enemies[0].health == health, "Red de raíces: 30 % of a hit reaches the 3 closest")
	_node(s)._physics_process(4.1)
	_check(_node(s).webs.is_empty(), "Red de raíces: gone after 4 s")
	_teardown(s)

	s = _setup()
	_give(s, "fruiting_body")
	var enemy: Enemy = _dummy(s, 300.0)
	var at: Vector2 = enemy.global_position
	health = enemy.health
	_kill_signal(s, 1, at + Vector2(-100.0, 0.0))
	await _frames(30)
	var alone: bool = enemy.health == health
	_kill_signal(s, 1, at + Vector2(100.0, 0.0))
	await _frames(60)
	var lost: int = health - enemy.health
	_check(alone and lost >= 90 and lost <= 120, "Cuerpo fructífero: a thread burns about 90 per second (%d)" % lost)
	for i: int in 12:
		_kill_signal(s, 1, Vector2(2000.0 + i * 100.0, 0.0))
	_check(_node(s).mushrooms.size() == 8, "Cuerpo fructífero: 8 mushrooms at most")
	_teardown(s)


func _test_eclipse() -> void:
	var s: Setup = _setup()
	_give(s, "lantern")
	var enemy: Enemy = _dummy(s, 150.0)
	var health: int = enemy.health
	s.player.hit_dealt.emit(enemy, enemy.global_position, 30.0, false)
	var near: int = health - enemy.health
	enemy.global_position.x += 200.0
	s.player.hit_dealt.emit(enemy, enemy.global_position, 30.0, false)
	_check(near == 3 and enemy.health == health - 3, "Farol: +10 % only within 200 px")
	_teardown(s)

	s = _setup()
	var damage: float = s.player.get_projectile_stats().damage
	_give(s, "broken_crown")
	_dummy(s, 400.0)
	await _frames(2)
	var shade: ColorRect = _node(s).shade
	_check(is_equal_approx(s.player.get_projectile_stats().damage, damage * 1.4) and _item("broken_crown").is_cursed()
			and shade.is_visible_in_tree(), "Corona rota: +40 % damage, dark edges while fighting")
	s.spawner.finish_wave()
	await _frames(2)
	_check(not shade.visible, "Corona rota: light comes back between floors")
	_teardown(s)

	s = _setup()
	_give(s, "own_shadow")
	_dummy(s, 5000.0)
	s.player.set_physics_process(false)
	var from: Vector2 = s.player.global_position
	await _frames(5)
	s.player.global_position = from + Vector2(300.0, 0.0)
	await _frames(30)
	var shadow: Node2D = _node(s).shadow
	var behind: bool = shadow.global_position.is_equal_approx(from)
	await _frames(40)
	var children: int = s.world.get_child_count()
	s.player.shot_fired.emit()
	var bullet: PlayerProjectile = s.world.get_child(s.world.get_child_count() - 1) as PlayerProjectile
	_check(behind and shadow.global_position.is_equal_approx(s.player.global_position), "Sombra propia: one second behind")
	_check(s.world.get_child_count() == children + 1 and bullet != null
			and is_equal_approx(bullet.get_stats().damage, maxf(Balance.MIN_SPLIT_DAMAGE, damage * 0.25)), "Sombra propia: shoots with 25 % of the damage")
	_teardown(s)

	s = _setup()
	_give(s, "total_eclipse")
	_dummy(s, 5000.0)
	var node: Variant = _node(s)
	_pool_bullet(s, Vector2(500.0, 500.0), Vector2.RIGHT)
	node._physics_process(20.1)
	_pool_bullet(s, Vector2(500.0, 500.0), Vector2.RIGHT)
	var quiet: bool = s.spawner.get_projectile_count() == 0
	node._physics_process(3.1)
	_pool_bullet(s, Vector2(500.0, 500.0), Vector2.RIGHT)
	_check(quiet and s.spawner.get_projectile_count() == 1, "Eclipse total: no enemy bullets for 3 s, then they are back")
	node._physics_process(20.1)
	s.spawner.finish_wave()
	_check(s.spawner.get_projectile_pool().fire_locks == 0, "Eclipse total: never leaves enemies locked")
	_teardown(s)


func _test_signal() -> void:
	var s: Setup = _setup()
	_give(s, "white_noise")
	_dummy(s, 5000.0)
	for i: int in 600:
		_pool_bullet(s, Vector2(500.0, 900.0), Vector2.RIGHT)
	await _frames(45)
	var gone: int = 600 - s.spawner.get_projectile_count()
	_check(gone > 30 and gone < 95, "Ruido blanco: about 1 bullet in 10 falls apart (%d of 600)" % gone)
	_teardown(s)

	s = _setup()
	_give(s, "homemade_antenna")
	s.hand.start_floor()
	_dummy(s, 5000.0)
	var node: Variant = _node(s)
	s.hand.set_process(false)
	var energy: float = s.hand.energy
	node.at = s.player.global_position + Vector2(400.0, 0.0)
	node._physics_process(1.5)
	var outside: bool = is_equal_approx(s.hand.energy, energy)
	node.at = s.player.global_position
	node._physics_process(1.5)
	_check(node.is_planted and outside and is_equal_approx(s.hand.energy, energy + 1.5 / s.hand.seconds_per_energy),
			"Antena casera: energy twice as fast inside its circle")
	_teardown(s)

	s = _setup()
	_give(s, "backup_copy")
	var enemy: Enemy = _dummy(s, 300.0)
	var health: int = enemy.health
	_kill_signal(s, 9, enemy.global_position + Vector2(200.0, 0.0))
	var early: int = _node(s).copies.size()
	_kill_signal(s, 1, enemy.global_position + Vector2(200.0, 0.0))
	await _frames(90)
	_check(early == 0 and _node(s).copies.size() == 1 and enemy.health < health, "Copia de seguridad: the 10th kill fights for you")
	_node(s).copies[0].age = 7.99
	await _frames(3)
	_check(not is_instance_valid(_node(s).copies[0]), "Copia de seguridad: lasts 8 s")
	_teardown(s)

	s = _setup()
	_give(s, "unknown_source")
	_give(s, "hull_patch")
	_dummy(s, 5000.0)
	_check(_node(s).borrowed == null, "Fuente desconocida: never repeats one-time items")
	_teardown(s)
	var broken: Array[String] = []
	var tried: int = 0
	for item: Variant in POOL.items:
		if not UnknownSourceEffect.can_borrow(item):
			continue
		tried += 1
		s = _setup()
		_give(s, "unknown_source")
		s.inventory.add_item(item)
		var before: Array = _snapshot(s)
		_dummy(s, 5000.0)
		var borrowed: bool = _node(s).borrowed == item and s.inventory.is_doubled(item.id)
		s.spawner.finish_wave()
		await _frames(1)
		if not borrowed or str(_snapshot(s)) != str(before):
			broken.append("%s %s -> %s" % [item.id, before, _snapshot(s)])
		_teardown(s)
	_check(tried > 25 and broken.is_empty(), "Fuente desconocida: doubles %d items and gives every one back %s" % [tried, broken])


## Everything a borrowed item could leave changed.
func _snapshot(s: Setup) -> Array:
	var state: Array = [s.inventory.get_child_count(), s.inventory.doubled_ids.size(), s.player.projectile_modifiers.size(),
			s.player.damage_filters.size(), s.player.max_hp, s.spawner.enemy_speed_factor, s.spawner.enemy_projectile_speed_factor,
			s.spawner.get_projectile_pool().fizzle_chance, s.spawner.get_projectile_pool().fire_locks]
	for stat: StringName in [&"move_speed", &"damage", &"attack_speed", &"projectile_speed", &"knockback", &"crit_chance",
			&"crit_multiplier", &"max_shield", &"shield_recharge_delay", &"blast_radius_multiplier", &"chain_reaction_chance",
			&"card_duration_multiplier", &"invulnerability_time", &"still_damage_bonus", &"moving_attack_speed_bonus"]:
		state.append(snappedf(float(s.player.get(stat)), 0.001))
	return state
