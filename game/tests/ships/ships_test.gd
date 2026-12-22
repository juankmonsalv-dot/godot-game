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
	_check(catalog != null and catalog.ships.size() == 4, "catalog has the 4 first ships")
	var bank_ids: Array[StringName] = []
	for sound: Variant in load(BANK_PATH).sounds:
		bank_ids.append(sound.id)
	for ship: Variant in catalog.ships:
		_check(ship.ability != null, "%s has an ability" % ship.id)
		_check(ship.starter_deck != null and ship.starter_deck.cards.size() == 8, "%s has an 8 card deck" % ship.id)
		_check(bank_ids.has(ship.ability.get_sound_id()), "%s ability has a sound" % ship.id)
		await _test_ship(ship)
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
	_check(not controller.try_activate(), tag + ": no second use during the cooldown")
	_check(controller.get_cooldown_ratio() > 0.9, tag + ": cooldown started")
	world.free()


func _test_select_screen() -> void:
	var screen: Control = (load(SELECT_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	await process_frame
	var buttons: Array = screen.call(&"get_ship_buttons")
	_check(buttons.size() == 4, "selection screen shows 4 ships")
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
