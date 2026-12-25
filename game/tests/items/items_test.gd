extends SceneTree
## Automatic checks for passive items: the bullet modifier pipeline, every
## bullet behavior (split shot, pierce, size, homing, fragments, walls), the
## item catalog, the inventory and the pickup choice in the arena.
## Run: godot --headless --path game -s res://tests/items/items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const ITEM_POOL: ItemPool = preload("res://data/items/item_pool.tres")
const SPLIT_PRISM: ItemData = preload("res://data/items/split_prism.tres")
const LEAD_STORM: ItemData = preload("res://data/items/lead_storm.tres")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_pipeline_order()
	_test_catalog()
	_test_pool_skips_owned()
	_test_inventory()
	await _test_item_during_card_buff()
	await _test_split_shot()
	await _test_pierce()
	await _test_wall_stops_pierce()
	await _test_big_bullets()
	await _test_homing()
	await _test_fragments()
	await _test_pickup_choice()
	print("Items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _new_world() -> Node2D:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	return world


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


## An item taken while a card boosts a stat costs the same as without the card.
func _test_item_during_card_buff() -> void:
	var finals: Array[float] = []
	for boosted: bool in [false, true]:
		var world: Node2D = _new_world()
		var player: Player = PLAYER_SCENE.instantiate()
		world.add_child(player)
		var hand := CardHand.new()
		hand.auto_start = false
		world.add_child(hand)
		var inventory := ItemInventory.new()
		inventory.player = player
		inventory.card_hand = hand
		world.add_child(inventory)
		await _frames(1)
		player.attack_speed = 3.0
		if boosted:
			hand.get_buffs().add_buff(player, &"attack_speed", 0.0, 1.0, 5.0)
		inventory.add_item(SPLIT_PRISM)
		if boosted:
			_check(is_equal_approx(player.attack_speed, finals[0] + 3.0), "the card boost stays while it lasts")
			hand.get_buffs().clear()
		finals.append(player.attack_speed)
		world.free()
	_check(finals[0] < 3.0 and is_equal_approx(finals[0], finals[1]), "split prism costs the same with a card boost (%.2f, %.2f)" % finals)


## A still enemy (no target) at `at`. Returns it with a hit counter in meta.
func _add_enemy(world: Node2D, at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	world.add_child(enemy)
	enemy.activate(CHASER, null, at)
	enemy.set_meta(&"killed", false)
	enemy.died.connect(func(e: Enemy, by_player: bool) -> void: e.set_meta(&"killed", by_player))
	return enemy


func _fire(world: Node2D, from: Vector2, direction: Vector2, stats: ProjectileStats) -> PlayerProjectile:
	var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	bullet.setup_with_stats(from, direction, stats)
	world.add_child(bullet)
	return bullet


func _stats(speed: float = 900.0) -> ProjectileStats:
	var stats := ProjectileStats.new()
	stats.damage = 99
	stats.speed = speed
	stats.lifetime = 2.0
	return stats


func _count_bullets(world: Node) -> int:
	var count: int = 0
	for child: Node in world.get_children():
		if child is PlayerProjectile and not child.is_queued_for_deletion():
			count += 1
	return count


func _test_pipeline_order() -> void:
	var add_one := ProjectileModifier.new()
	add_one.damage_flat = 1
	var double := ProjectileModifier.new()
	double.damage_multiplier = 2.0
	var a: Player = PLAYER_SCENE.instantiate()
	var b: Player = PLAYER_SCENE.instantiate()
	a.damage = 1
	b.damage = 1
	a.add_projectile_modifier(add_one)
	a.add_projectile_modifier(double)
	b.add_projectile_modifier(double)
	b.add_projectile_modifier(add_one)
	var damage_a: float = a.get_projectile_stats().damage
	var damage_b: float = b.get_projectile_stats().damage
	_check(damage_a == 4 and damage_b == 4, "flat first, then multipliers, in any order: (1 + 1) x 2 = %d / %d" % [damage_a, damage_b])
	var bare: Player = PLAYER_SCENE.instantiate()
	var plain: ProjectileStats = bare.get_projectile_stats()
	bare.free()
	_check(plain.count == 1 and plain.pierce == 0 and plain.size == 1.0 and plain.homing_turn_rate == 0.0, "no items = a plain bullet")
	a.free()
	b.free()


func _test_catalog() -> void:
	var ids: Array[StringName] = []
	var valid: bool = true
	for entry: Variant in ITEM_POOL.items:
		# Typed loop over a preloaded resource's array does not parse in -s scripts.
		var item: ItemData = entry
		var has_effect: bool = not item.stat_modifiers.is_empty() or not item.projectile_modifiers.is_empty() \
				or not item.effects.is_empty() or not item.attachments.is_empty() or item.is_cursed()
		if item.id == &"" or ids.has(item.id) or item.display_name.is_empty() or item.description.is_empty() or not has_effect:
			valid = false
			push_error("bad item: %s" % item.id)
		ids.append(item.id)
	_check(valid and ids.size() >= 6, "catalog: %d items, unique ids, names, descriptions and effects" % ids.size())


func _test_pool_skips_owned() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var owned: Array[StringName] = [&"split_prism", &"seeker_chip"]
	var ok: bool = true
	for i: int in 200:
		var picked: Array[ItemData] = ITEM_POOL.pick_random(2, rng, owned)
		ok = ok and picked.size() == 2 and picked[0] != picked[1]
		for item: ItemData in picked:
			ok = ok and not owned.has(item.id)
	_check(ok, "offers are 2 different items the player does not own")
	var everything: Array[StringName] = []
	for entry: Variant in ITEM_POOL.items:
		everything.append((entry as ItemData).id)
	_check(ITEM_POOL.pick_random(2, rng, everything).is_empty(), "nothing is offered once every item is owned")


func _test_inventory() -> void:
	var world: Node2D = _new_world()
	var player: Player = PLAYER_SCENE.instantiate()
	world.add_child(player)
	var inventory := ItemInventory.new()
	inventory.player = player
	world.add_child(inventory)
	var base_speed: float = player.attack_speed
	inventory.add_item(LEAD_STORM)
	_check(is_equal_approx(player.attack_speed, base_speed * 2.0), "Tormenta de plomo: attack speed %.2f -> %.2f" % [base_speed, player.attack_speed])
	inventory.add_item(SPLIT_PRISM)
	var stats: ProjectileStats = player.get_projectile_stats()
	_check(stats.count == 3 and stats.spread_degrees == 12.0, "Prisma divisor: 3 bullets, 12 degrees apart")
	_check(inventory.has_item(&"split_prism") and inventory.get_owned_ids().size() == 2, "inventory remembers what it owns")
	world.free()


func _test_split_shot() -> void:
	var world: Node2D = _new_world()
	var player: Player = PLAYER_SCENE.instantiate()
	player.projectile_parent = world
	world.add_child(player)
	var modifier := ProjectileModifier.new()
	modifier.extra_projectiles = 2
	modifier.spread_degrees = 12.0
	player.add_projectile_modifier(modifier)
	var shots: Array[int] = [0]
	player.shot_fired.connect(func() -> void: shots[0] += 1)
	Input.action_press(&"shoot")
	await _frames(2)
	Input.action_release(&"shoot")
	var angles: Array[float] = []
	for child: Node in world.get_children():
		if child is PlayerProjectile:
			angles.append(rad_to_deg(angle_difference(player.global_rotation, (child as Node2D).rotation)))
	angles.sort()
	_check(shots[0] == 1 and angles.size() == 3, "one shot fires 3 bullets (%d)" % angles.size())
	if angles.size() == 3:
		_check(is_equal_approx(angles[0], -12.0) and is_zero_approx(angles[1]) and is_equal_approx(angles[2], 12.0), "fan: %.0f / %.0f / %.0f degrees" % angles)
	world.free()


func _test_pierce() -> void:
	var world: Node2D = _new_world()
	var enemies: Array[Enemy] = [_add_enemy(world, Vector2(200.0, 0.0)), _add_enemy(world, Vector2(300.0, 0.0)), _add_enemy(world, Vector2(400.0, 0.0))]
	await _frames(2)
	var stats: ProjectileStats = _stats(20000.0)
	stats.pierce = 1
	_fire(world, Vector2.ZERO, Vector2.RIGHT, stats)
	await _frames(10)
	var killed: Array[bool] = []
	for enemy: Enemy in enemies:
		killed.append(enemy.get_meta(&"killed"))
	_check(killed == [true, true, false], "pierce 1 goes through the first enemy and stops in the second, even at 20000 px/s")
	world.free()


func _test_wall_stops_pierce() -> void:
	var world: Node2D = _new_world()
	var arena := Arena.new()
	arena.size = Vector2(400.0, 400.0)
	world.add_child(arena)
	var outside: Enemy = _add_enemy(world, Vector2(300.0, 0.0))  # Enemies fly over walls.
	await _frames(2)
	var stats: ProjectileStats = _stats()
	stats.pierce = 5
	var bullet: PlayerProjectile = _fire(world, Vector2.ZERO, Vector2.RIGHT, stats)
	await _frames(30)
	_check(not is_instance_valid(bullet) and not outside.get_meta(&"killed"), "walls stop piercing bullets")
	world.free()


func _test_big_bullets() -> void:
	# Chaser radius 12: a line 16 px away misses a normal bullet (radius 3)
	# but not a size-2 bullet (radius 6).
	var world: Node2D = _new_world()
	var small_target: Enemy = _add_enemy(world, Vector2(300.0, 16.0))
	await _frames(2)
	_fire(world, Vector2.ZERO, Vector2.RIGHT, _stats())
	await _frames(30)
	_check(not small_target.get_meta(&"killed"), "a normal bullet misses an enemy 16 px off its line")
	world.free()
	world = _new_world()
	var big_target: Enemy = _add_enemy(world, Vector2(300.0, 16.0))
	await _frames(2)
	var stats: ProjectileStats = _stats()
	stats.size = 2.0
	_fire(world, Vector2.ZERO, Vector2.RIGHT, stats)
	await _frames(30)
	_check(big_target.get_meta(&"killed"), "a size-2 bullet hits it")
	world.free()


func _test_homing() -> void:
	var world: Node2D = _new_world()
	var target: Enemy = _add_enemy(world, Vector2(250.0, 150.0))
	var behind: Enemy = _add_enemy(world, Vector2(-120.0, 0.0))
	await _frames(2)
	var straight: PlayerProjectile = _fire(world, Vector2.ZERO, Vector2.RIGHT, _stats())
	await _frames(40)
	straight.queue_free()
	_check(not target.get_meta(&"killed"), "a straight bullet misses an enemy off to the side")
	var stats: ProjectileStats = _stats()
	stats.homing_turn_rate = 240.0
	_fire(world, Vector2.ZERO, Vector2.RIGHT, stats)
	await _frames(60)
	_check(target.get_meta(&"killed"), "a homing bullet turns and hits it")
	_check(not behind.get_meta(&"killed"), "homing ignores enemies behind the bullet")
	world.free()
	# An enemy near and to the side: a fast bullet must not circle it.
	world = _new_world()
	var near: Enemy = _add_enemy(world, Vector2(100.0, 150.0))
	await _frames(2)
	_fire(world, Vector2.ZERO, Vector2.RIGHT, stats)
	await _frames(40)
	_check(near.get_meta(&"killed"), "a homing bullet hits a close enemy instead of circling it")
	world.free()


func _test_fragments() -> void:
	var world: Node2D = _new_world()
	var first: Enemy = _add_enemy(world, Vector2(200.0, 0.0))
	var second: Enemy = _add_enemy(world, Vector2(240.0, 0.0))
	await _frames(2)
	var stats: ProjectileStats = _stats()
	stats.fragments = 3
	_fire(world, Vector2.ZERO, Vector2.RIGHT, stats)
	var most: int = 0
	for i: int in 20:
		await physics_frame
		most = maxi(most, _count_bullets(world))
	_check(first.get_meta(&"killed"), "the bullet hits the first enemy")
	_check(most == 3, "the hit releases 3 fragments (%d seen at once)" % most)
	_check(second.get_meta(&"killed"), "the middle fragment hits the enemy behind")
	await _frames(30)
	_check(_count_bullets(world) == 0, "fragments do not fragment again and expire")
	world.free()


func _test_pickup_choice() -> void:
	var world: Node2D = _new_world()
	var player: Player = PLAYER_SCENE.instantiate()
	world.add_child(player)
	var offer := ItemOffer.new()
	offer.use_cards = false
	world.add_child(offer)
	var chosen: Array[ItemData] = []
	offer.item_chosen.connect(func(item: ItemData) -> void: chosen.append(item))
	var items: Array[ItemData] = [SPLIT_PRISM, LEAD_STORM]
	offer.offer(items, Vector2.ZERO)
	var pickups: Array[ItemPickup] = offer.get_pickups()
	_check(pickups.size() == 2, "two items appear in the arena")
	player.global_position = pickups[1].global_position
	await _frames(5)
	_check(chosen.is_empty(), "a fresh item cannot be grabbed by accident")
	await create_timer(ItemPickup.ARM_DELAY + 0.1).timeout
	await _frames(2)
	_check(chosen.is_empty(), "a ship already on top of an item does not take it by itself")
	player.global_position = pickups[1].global_position + Vector2(0.0, 300.0)
	await _frames(3)
	player.global_position = pickups[1].global_position
	await _frames(3)
	_check(chosen.size() == 1 and chosen[0] == LEAD_STORM, "flying into an item takes it")
	await _frames(1)
	_check(offer.get_pickups().is_empty() and not offer.is_open, "the other item vanishes")
	world.free()
