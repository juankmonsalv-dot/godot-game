extends SceneTree
## Critical hits and the regenerating shield (issue #196), and the items built
## on them.
## Run: godot --headless --path game -s res://tests/items/crit_shield_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const FIGHTER: ShipData = preload("res://data/ships/fighter.tres")

var _failures: int = 0
var _world: Node2D
var _player: Player
var _hand: CardHand
var _inventory: ItemInventory


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_crit_base()
	await _test_crit_items()
	await _test_shield()
	await _test_shield_items()
	print("Crit and shield: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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
	return load("res://data/items/%s.tres" % id) as ItemData


func _setup(ids: Array[String]) -> void:
	if _world != null:
		_world.free()
	_world = Node2D.new()
	root.add_child(_world)
	current_scene = _world
	_player = PLAYER_SCENE.instantiate()
	_player.invulnerability_time = 0.0
	_player.projectile_parent = _world
	_world.add_child(_player)
	_hand = CardHand.new()
	_hand.auto_start = false
	_world.add_child(_hand)
	_inventory = ItemInventory.new()
	_inventory.player = _player
	_inventory.card_hand = _hand
	_world.add_child(_inventory)
	for id: String in ids:
		_inventory.add_item(_item(id))
	await _frames(2)


func _add_enemy(at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	_world.add_child(enemy)
	enemy.activate(CHASER, null, at)
	enemy.max_health = 100000
	enemy.health = 100000
	return enemy


func _bullets() -> int:
	var count: int = 0
	for child: Node in _world.get_children():
		if child is PlayerProjectile and not child.is_queued_for_deletion():
			count += 1
	return count


func _test_crit_base() -> void:
	await _setup([])
	ShipLoadout.apply(FIGHTER, _player)
	_check(is_equal_approx(_player.get_projectile_stats().crit_chance, 0.05), "ships start with 5 % critical chance")
	var enemy: Enemy = _add_enemy(Vector2(300.0, 0.0))
	var hits: Array[bool] = []
	_player.hit_dealt.connect(func(_t: Node2D, _at: Vector2, _a: float, critical: bool) -> void: hits.append(critical))
	_player.crit_chance = 1.0
	_player.damage = 3.0
	_player.get_projectile_stats().deal_hit(enemy, enemy.global_position)
	_check(enemy.health == 100000 - 6, "a critical hit doubles the damage (%d)" % (100000 - enemy.health))
	_player.crit_chance = 0.0
	_player.get_projectile_stats().deal_hit(enemy, enemy.global_position)
	_check(enemy.health == 100000 - 9 and hits == [true, false], "hit_dealt tells criticals apart %s" % [hits])
	_check(not NeonFx.critical_hit, "the golden number flag is off after the hit")


func _test_crit_items() -> void:
	await _setup(["precision_sight", "heavy_striker"])
	var stats: ProjectileStats = _player.get_projectile_stats()
	_check(is_equal_approx(stats.crit_chance, 0.1) and is_equal_approx(stats.crit_multiplier, 2.75),
			"Retícula and Percutor add up")
	_check(SubstatSheet.describe_item(_item("heavy_striker")) == "+5\u00a0% crítico\n+75\u00a0% daño crítico",
			"substat lines read '%s'" % SubstatSheet.describe_item(_item("heavy_striker")))

	await _setup(["cold_streak"])
	var enemy: Enemy = _add_enemy(Vector2(300.0, 0.0))
	seed(7)
	for i: int in 3:
		_player.hit_dealt.emit(enemy, Vector2.ZERO, 3.0, false)
	_check(is_equal_approx(_player.get_projectile_stats().crit_chance, 0.12), "Racha fría grows 4 % per plain hit")
	_player.hit_dealt.emit(enemy, Vector2.ZERO, 6.0, true)
	_check(is_zero_approx(_player.get_projectile_stats().crit_chance), "and a critical resets it")

	await _setup(["crit_siphon"])
	_hand.add_energy(-10.0)
	_hand.set_physics_process(false)
	_hand.set_process(false)
	var before: float = _hand.energy
	_player.hit_dealt.emit(null, Vector2.ZERO, 6.0, true)
	_player.hit_dealt.emit(null, Vector2.ZERO, 6.0, true)
	_check(is_equal_approx(_hand.energy, before + 0.2), "Sifón gives 0.2 energy once per cooldown (%.2f)" % (_hand.energy - before))

	await _setup(["crit_detonator"])
	_player.hit_dealt.emit(null, Vector2(50.0, 0.0), 10.0, true)
	await process_frame
	var waves: int = 0
	for child: Node in _world.get_children():
		if child is Shockwave:
			waves += 1
	_check(waves == 1, "Detonador blows up on a critical")


func _test_shield() -> void:
	await _setup([])
	_check(_player.get_shield() == null, "no shield without items")
	_inventory.add_item(_item("shield_cell"))
	var shield: PlayerShield = _player.get_shield()
	_check(shield != null and shield.points == Balance.HULL_UNIT, "Celda de escudo gives one charged point")
	var broken: Array[int] = []
	_player.shield_broken.connect(func() -> void: broken.append(1))
	var hp: int = _player.hp
	_player.take_damage(Balance.HULL_UNIT)
	_check(_player.hp == hp and shield.points == 0 and broken.size() == 1, "the shield takes the hit and breaks")
	_player.take_damage(Balance.HULL_UNIT)
	_check(_player.hp == hp - Balance.HULL_UNIT, "then the hull does")
	_player.shield_recharge_delay = 0.2
	_player.take_damage(Balance.HULL_UNIT)
	await _frames(int((0.2 + PlayerShield.POINT_TIME) * 60.0) + 10)
	_check(shield.points == Balance.HULL_UNIT, "it comes back after the wait")
	hp = _player.hp
	_player.take_damage(3 * Balance.HULL_UNIT)
	_check(_player.hp == hp - 2 * Balance.HULL_UNIT, "a big hit spends the shield and the rest goes through")

	await _setup(["energy_shield", "shield_cell"])
	hp = _player.hp
	_player.take_damage(Balance.HULL_UNIT)
	_player.take_damage(Balance.HULL_UNIT)
	_check(_player.hp == hp, "the shield goes first and Escudo de energía stays for the next hit")


func _test_shield_items() -> void:
	await _setup(["shield_condenser"])
	_check(is_equal_approx(_player.shield_recharge_delay, 3.5) and _player.max_shield == Balance.HULL_UNIT, "Condensador: 3.5 s wait")

	await _setup(["mirror_shield"])
	_player.take_damage(Balance.HULL_UNIT)
	await process_frame
	_check(_bullets() == 8, "Escudo espejo answers with 8 bullets (%d)" % _bullets())

	await _setup(["reactive_shield"])
	_player.take_damage(Balance.HULL_UNIT)
	await process_frame
	var wave: Shockwave = null
	for child: Node in _world.get_children():
		if child is Shockwave:
			wave = child
	_check(wave != null and is_equal_approx(wave.radius, 190.0), "Escudo reactivo bursts when it breaks")

	await _setup([])
	var plain: float = _player.get_projectile_stats().damage
	_inventory.add_item(_item("bastion"))
	_check(_player.max_shield == 2 * Balance.HULL_UNIT and is_equal_approx(_player.get_projectile_stats().damage, plain * 1.3),
			"Bastión: +30 % damage with a full shield")
	_player.take_damage(Balance.HULL_UNIT)
	_check(is_equal_approx(_player.get_projectile_stats().damage, plain), "and nothing extra once it is hit")
	_world.free()
	_world = null
