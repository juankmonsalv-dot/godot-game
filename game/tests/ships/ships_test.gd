extends SceneTree
## Playable ships: catalog data, ShipLoadout on a real Player (stats, weapon,
## deck, energy), each ability with its cooldown and sound, and the selection screen.
## Run: godot --headless --path game -s res://tests/ships/ships_test.gd

const CATALOG_PATH: String = "res://data/ships/ship_catalog.tres"
const PLAYER_SCENE: String = "res://entities/player/player.tscn"
const SELECT_SCENE: String = "res://ui/menus/ship_select/ship_select.tscn"
const BANK_PATH: String = "res://data/audio/sound_bank.tres"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var catalog: Variant = load(CATALOG_PATH)
	_check(catalog != null and catalog.ships.size() == 9, "catalog has the 9 ships")
	var bank_ids: Array[StringName] = []
	for sound: Variant in load(BANK_PATH).sounds:
		bank_ids.append(sound.id)
	for ship: Variant in catalog.ships:
		_check(ship.ability != null, "%s has an ability" % ship.id)
		_check(ship.starter_deck != null and ship.starter_deck.cards.size() == 8, "%s has an 8 card deck" % ship.id)
		_check(bank_ids.has(ship.ability.get_sound_id()), "%s ability has a sound" % ship.id)
		await _test_ship(ship)
	await _test_drill_kill()
	await _test_decoy()
	await _test_jump_stays_inside()
	await _test_select_screen()
	if _failures == 0:
		print("ships_test: OK")
	quit(1 if _failures > 0 else 0)


func _test_ship(ship: Variant) -> void:
	var world := Node2D.new()
	root.add_child(world)
	var pool := EnemyProjectilePool.new()
	pool.prewarm_count = 4
	world.add_child(pool)
	var player: Variant = (load(PLAYER_SCENE) as PackedScene).instantiate()
	player.projectile_parent = world
	world.add_child(player)
	player.global_position = Vector2(500.0, 500.0)
	var hand := CardHand.new()
	hand.auto_start = false
	world.add_child(hand)
	var inventory := ItemInventory.new()
	inventory.player = player
	inventory.card_hand = hand
	world.add_child(inventory)
	var base_regen: float = hand.seconds_per_energy
	var controller: Variant = ShipLoadout.apply(ship, player, hand, inventory, null)
	var tag: String = String(ship.id)
	_check(player.max_hp == ship.max_hp and player.hp == ship.max_hp, tag + ": full hull of the ship")
	_check(is_equal_approx(player.damage, ship.damage) and is_equal_approx(player.move_speed, ship.move_speed),
			tag + ": damage and speed of the ship")
	_check(hand.collection.size() == ship.starter_deck.cards.size(), tag + ": own starting deck")
	_check(is_equal_approx(hand.seconds_per_energy, base_regen / ship.energy_regen_multiplier), tag + ": energy regen")
	_check(controller != null and controller.is_ready(), tag + ": ability ready at start")
	await physics_frame
	match tag:
		"tank":
			_check(player.get_projectile_stats().barrels == 2, "tank: double barrel")
			pool.fire(Vector2(600.0, 500.0), Vector2.LEFT, 10.0, 1, 5.0, Color.RED)
			pool.fire(Vector2(1400.0, 500.0), Vector2.LEFT, 10.0, 1, 5.0, Color.RED)
			await physics_frame
			_check(controller.try_activate(), "tank: shockwave fires")
			_check(_active_bullets(pool) == 1, "tank: shockwave wipes the near bullet only")
		"laser":
			_check(inventory.has_item(&"beam_emitter") and not player.bullet_weapon_enabled,
					"laser: starts with the beam instead of bullets")
			var before: float = player.damage
			_check(controller.try_activate(), "laser: overcharge fires")
			_check(player.damage > before * 1.9, "laser: overcharge doubles damage")
			hand.get_buffs().clear()
			_check(is_equal_approx(player.damage, before), "laser: damage back after the buff")
		"fighter":
			_check(controller.try_activate(), "fighter: dash fires")
			_check(player.velocity.length() > 900.0 and player.is_intangible(), "fighter: dash is fast and intangible")
		"crystal":
			_check(controller.try_activate(), "crystal: phase fires")
			_check(player.is_intangible(), "crystal: intangible")
		"swarm":
			var drones: Variant = player.get_node_or_null(^"SwarmDrones")
			_check(drones != null and drones.drone_count == 3, "swarm: 3 drones")
			_check(controller.try_activate() and drones.is_diving(), "swarm: drones dive")
		"drill":
			_check(player.get_projectile_stats().count == 5, "drill: 5 pellets")
			_check(controller.try_activate(), "drill: charge fires")
			player.take_damage(3)
			_check(player.hp == player.max_hp, "drill: nothing hurts it while charging")
			_check(player.velocity.length() > 800.0, "drill: the charge is fast")
		"ghost":
			player.aim_direction = Vector2.RIGHT
			_check(controller.try_activate(), "ghost: jump fires")
			_check(is_equal_approx(player.global_position.x, 820.0), "ghost: jumps 320 px (%s)" % player.global_position)
		"reactor":
			var core: Variant = player.get_node_or_null(^"HeatCore")
			_check(core != null and not controller.try_activate(), "reactor: nothing to purge when cold")
			Input.action_press(Player.ACTION_SHOOT)
			for i: int in 60:
				await physics_frame
			_check(core.heat > 0.15 and player.fire_rate_factor > 1.2, "reactor: firing heats it and speeds it up")
			core.heat = 0.99
			for i: int in 6:
				await physics_frame
			_check(core.is_overheated() and player.weapon_locked, "reactor: locks when it overheats")
			_check(controller.try_activate(), "reactor: purge fires")
			_check(not player.weapon_locked and core.heat < 0.05, "reactor: purge cools and unlocks it")
			Input.action_release(Player.ACTION_SHOOT)
		"cultist":
			var rite: Variant = player.get_node_or_null(^"BloodRite")
			var paid: Array[int] = [0]
			player.hull_paid.connect(func(amount: int) -> void: paid[0] += amount)
			var healthy: float = player.get_projectile_stats().damage
			_check(controller.try_activate(), "cultist: pact fires")
			_check(player.hp == player.max_hp - Balance.HULL_UNIT and paid[0] == Balance.HULL_UNIT, "cultist: the pact costs one block of hull")
			_check(is_equal_approx(player.get_projectile_stats().damage, healthy * 2.0 * 1.15), "cultist: double damage, +15 % per missing block")
			for i: int in 8:
				rite._on_enemy_died(null, Vector2.ZERO, true)
			_check(player.hp == player.max_hp, "cultist: 8 kills give the hull back")
			player.hp = Balance.HULL_UNIT
			_check(not player.pay_hull(Balance.HULL_UNIT), "cultist: never pays the last point")
	_check(not controller.try_activate(), tag + ": no second use during the cooldown")
	_check(controller.get_cooldown_ratio() > 0.9, tag + ": cooldown started")
	world.free()


## A world with a spawner, one enemy at `at` and the ship at (500, 500) aiming right.
func _fight_world(ship_id: StringName, at: Vector2) -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	var spawner := WaveSpawner.new()
	world.add_child(spawner)
	var player: Variant = (load(PLAYER_SCENE) as PackedScene).instantiate()
	player.projectile_parent = world
	player.position = Vector2(500.0, 500.0)
	player.aim_direction = Vector2.RIGHT
	world.add_child(player)
	var controller: Variant = ShipLoadout.apply(load(CATALOG_PATH).get_ship(ship_id), player, null, null, spawner)
	await physics_frame
	spawner.hold_clear = true
	spawner.start_wave(WaveData.new(), player)
	spawner.spawn_enemy_at(load("res://data/enemies/turret.tres"), at)
	for i: int in 4:
		await physics_frame
	return {"world": world, "spawner": spawner, "player": player, "controller": controller}


func _test_drill_kill() -> void:
	var fight: Dictionary = await _fight_world(&"drill", Vector2(640.0, 500.0))
	var enemy: Variant = fight.spawner.get_active_enemies()[0]
	enemy.health = 5
	_check(fight.controller.try_activate(), "drill: charge in a fight")
	for i: int in 40:
		await physics_frame
	_check(not enemy.is_active, "drill: the charge kills what it crosses")
	_check(fight.controller.get_cooldown_left() < 4.6, "drill: the kill shortens the cooldown (%.2f)" % fight.controller.get_cooldown_left())
	_check(fight.player.damage_filters.is_empty(), "drill: hits land again after the charge")
	fight.world.free()


func _test_decoy() -> void:
	var fight: Dictionary = await _fight_world(&"ghost", Vector2(560.0, 560.0))
	var enemy: Variant = fight.spawner.get_active_enemies()[0]
	enemy.health = 100
	_check(enemy.get_target() == fight.player, "ghost: the enemy is after the ship")
	_check(fight.controller.try_activate(), "ghost: jump in a fight")
	_check(enemy.get_target() is ShipDecoy, "ghost: the enemy goes for the decoy")
	for i: int in 130:
		enemy.global_position = Vector2(560.0, 560.0)
		await physics_frame
	_check(enemy.get_target() == fight.player, "ghost: and back to the ship")
	_check(enemy.health < 100, "ghost: the decoy blast hurts")
	fight.world.free()


## In the hyperspace tunnel (310 px across) and against any wall the jump lands inside.
func _test_jump_stays_inside() -> void:
	var fight: Dictionary = await _fight_world(&"ghost", Vector2(560.0, 560.0))
	var walls := Rect2(110.0, 345.0, 780.0, 310.0)
	fight.spawner.spawn_bounds = walls.grow(-48.0)
	for from: Vector2 in [Vector2(500.0, 500.0), Vector2(500.0, 359.0), Vector2(876.0, 641.0)]:
		for i: int in 8:
			fight.player.global_position = from
			fight.player.aim_direction = Vector2.from_angle(TAU * i / 8.0)
			var landing: Vector2 = fight.controller.ability.find_landing(fight.player, fight.spawner)
			if not walls.has_point(landing):
				_check(false, "ghost: jump from %s leaves the arena (%s)" % [from, landing])
	fight.player.global_position = Vector2(500.0, 359.0)
	fight.player.aim_direction = Vector2.UP
	_check(not fight.controller.try_activate(), "ghost: no jump into the wall it touches")
	fight.player.aim_direction = Vector2.DOWN
	_check(fight.controller.try_activate(), "ghost: jump away from the wall")
	fight.world.queue_free()
	await process_frame


func _test_select_screen() -> void:
	var screen: Control = (load(SELECT_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	await process_frame
	var buttons: Array = screen.call(&"get_ship_buttons")
	_check(buttons.size() == 9, "selection screen shows 9 ships")
	var first: Variant = screen.call(&"get_projected_ship")
	_check(first != null, "selection screen projects a ship at once")
	var before: Variant = root.get_node(^"Game").get(&"selected_ship")
	(buttons[3] as Button).pressed.emit()
	_check(screen.call(&"get_projected_ship").id == &"crystal", "picking a ship projects it")
	_check(root.get_node(^"Game").get(&"selected_ship") == before, "the first press does not start the run")
	screen.free()


func _active_bullets(pool: EnemyProjectilePool) -> int:
	var count: int = 0
	for child: Node in pool.get_children():
		var p: EnemyProjectile = child as EnemyProjectile
		if p != null and p.is_active:
			count += 1
	return count


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)
