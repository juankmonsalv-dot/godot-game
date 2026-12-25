extends SceneTree
## The six big bullet synergies: supernova, pulsar, fire tornado, storm, saw
## and planet meteor. Each one needs both items, hurts, stays capped and
## leaves nothing behind. The continuous laser turns them on too.
## Run: godot --headless --path game -s res://tests/items/big_synergies_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const FULL_HEALTH: int = 1000000
## Synergy id -> the two items that turn it on.
const PAIRS: Dictionary = {
	&"supernova": ["snowball", "singularity_core"],
	&"pulsar": ["laser_web", "singularity_core"],
	&"fire_tornado": ["helix_barrel", "fire_trail"],
	&"storm": ["mitosis", "arc_coil"],
	&"saw": ["boomerang", "shrapnel_core"],
	&"planet_meteor": ["snowball", "orbit_ring"],
}

var _failures: int = 0
var _world: Node2D
var _player: Player


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: StringName in PAIRS:
		await _test_pair(id)
	for id: StringName in PAIRS:
		await _test_beam(id)
	await _test_beam_caps()
	await _test_saw()
	await _test_everything_together()
	print("Big synergies: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _setup(ids: Array) -> void:
	if _world != null:
		_world.free()
	_world = Node2D.new()
	root.add_child(_world)
	current_scene = _world
	_player = PLAYER_SCENE.instantiate()
	_player.projectile_parent = _world
	_world.add_child(_player)
	for id: String in ids:
		(load("res://data/items/%s.tres" % id) as ItemData).apply_to(_player)
	await _frames(2)


func _fire(direction: Vector2 = Vector2.RIGHT) -> PlayerProjectile:
	var bullet: PlayerProjectile = PlayerProjectile.create()
	bullet.setup_with_stats(direction * 30.0, direction, _player.get_projectile_stats())
	bullet.shooter = _player
	_world.add_child(bullet)
	return bullet


func _add_enemy(at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	_world.add_child(enemy)
	enemy.activate(CHASER, _player, at)
	enemy.set_speed_factor(0.0)
	enemy.max_health = FULL_HEALTH
	enemy.health = FULL_HEALTH
	return enemy


## Damage one volley does to a group of enemies with these items.
func _measure(ids: Array) -> float:
	await _setup(ids)
	var enemies: Array[Enemy] = []
	for offset: Vector2 in [Vector2(330, 0), Vector2(370, 60), Vector2(370, -60), Vector2(420, 20)]:
		enemies.append(_add_enemy(offset))
	await _frames(2)
	seed(7)
	_fire()
	await _frames(280)
	var total: float = 0.0
	for enemy: Enemy in enemies:
		total += FULL_HEALTH - enemy.health
	return total


func _test_pair(id: StringName) -> void:
	var pair: Array = PAIRS[id]
	var both: float = await _measure(pair)
	_check(_player.get_projectile_stats().synergies.has(id), "%s turns on with %s" % [id, pair])
	var rules: BulletSynergies = BulletSynergies.get_rules()
	rules.disabled_synergies = [id]
	var off: float = await _measure(pair)
	rules.disabled_synergies = []
	_check(both > off * 1.5, "%s: one volley does %.0f damage, %.0f with the synergy off" % [id, both, off])
	await _setup([pair[0]])
	_check(not _player.get_projectile_stats().synergies.has(id), "and stays off with only one of them")


## Damage of 5 s of continuous laser on a group of enemies. The beam alone
## only reaches the enemies in line with the ship.
func _measure_beam(ids: Array) -> float:
	await _setup(["beam_emitter"] + ids)
	var enemies: Array[Enemy] = []
	for offset: Vector2 in [Vector2(250, 0), Vector2(290, 110), Vector2(290, -110), Vector2(340, 20)]:
		enemies.append(_add_enemy(offset))
	await _frames(2)
	seed(7)
	_player.aim_direction = Vector2.RIGHT
	Input.action_press(Player.ACTION_SHOOT)
	await _frames(300)
	Input.action_release(Player.ACTION_SHOOT)
	var total: float = 0.0
	for enemy: Enemy in enemies:
		total += FULL_HEALTH - enemy.health
	return total


func _test_beam(id: StringName) -> void:
	var both: float = await _measure_beam(PAIRS[id])
	var rules: BulletSynergies = BulletSynergies.get_rules()
	rules.disabled_synergies = [id]
	var off: float = await _measure_beam(PAIRS[id])
	rules.disabled_synergies = []
	_check(off > 0.0 and both > off * 1.5, "laser + %s: %.0f damage, %.0f with the synergy off" % [id, both, off])


## The laser with every pair: bounded, silent without a target and clean.
func _test_beam_caps() -> void:
	var all: Array = ["beam_emitter"]
	for pair: Array in PAIRS.values():
		for item: String in pair:
			if not all.has(item):
				all.append(item)
	await _setup(all)
	_player.attack_speed = 30.0
	_player.aim_direction = Vector2.RIGHT
	Input.action_press(Player.ACTION_SHOOT)
	await _frames(60)
	_check(_count_effects() == 0, "the laser starts no synergy while it burns nobody")
	for i: int in 12:
		_add_enemy(Vector2.from_angle(TAU * i / 12.0) * 320.0)
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var bounded: bool = true
	var most: int = 0
	for i: int in 240:
		await _frames(1)
		most = maxi(most, _count_effects())
		bounded = bounded and SynergyArea.get_count(&"supernova") <= rules.well_max \
				and SynergyArea.get_count(&"pulsar") <= rules.pulsar_max \
				and SynergyArea.get_count(&"fire_tornado") <= rules.tornado_max \
				and SynergyArea.get_count(&"storm") <= rules.storm_max \
				and SynergyArea.get_count(&"planet_meteor") <= rules.meteor_max \
				and BoomerangBehavior.get_saw_count() <= rules.saw_max \
				and OrbitBehavior.orbiting_count <= rules.orbit_max_bullets
	Input.action_release(Player.ACTION_SHOOT)
	_check(bounded and most > 0, "a very fast laser with everything on stays under every cap (%d effects at most)" % most)
	await _frames(2)
	_world.free()
	_world = null
	_check(_count_effects() == 0, "and a freed world releases every counter")


func _count_effects() -> int:
	var count: int = BoomerangBehavior.get_saw_count() + BulletWell.get_count() + OrbitBehavior.orbiting_count
	for kind: StringName in [&"supernova", &"pulsar", &"fire_tornado", &"storm", &"planet_meteor"]:
		count += SynergyArea.get_count(kind)
	return count


func _test_saw() -> void:
	await _setup(PAIRS[&"saw"])
	for i: int in 12:
		_fire(Vector2.from_angle(TAU * i / 12.0))
	await _frames(2)
	_check(BoomerangBehavior.get_saw_count() == BulletSynergies.get_rules().saw_max,
			"saws stay capped (%d)" % BoomerangBehavior.get_saw_count())
	await _frames(300)
	_check(BoomerangBehavior.get_saw_count() == 0, "and the ship catches them all")
	(load("res://data/items/snowball.tres") as ItemData).apply_to(_player)
	var saw: PlayerProjectile = _fire()
	await _frames(20)
	_check(is_equal_approx(saw.get_hit_radius(), BulletSynergies.get_rules().saw_radius), "a saw does not grow with Bola de nieve")


## All twelve items at once must stay bounded and leave nothing behind.
func _test_everything_together() -> void:
	var all: Array = ["minelayer", "ricochet"]
	for pair: Array in PAIRS.values():
		for item: String in pair:
			if not all.has(item):
				all.append(item)
	await _setup(all)
	for i: int in 12:
		_add_enemy(Vector2.from_angle(TAU * i / 12.0) * 320.0)
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var caps: Dictionary = {
		&"supernova": rules.well_max, &"pulsar": rules.pulsar_max, &"fire_tornado": rules.tornado_max,
		&"storm": rules.storm_max, &"planet_meteor": rules.meteor_max,
	}
	var bounded: bool = true
	for i: int in 60:
		_fire(Vector2.from_angle(i * 0.7))
		await _frames(4)
		for kind: StringName in caps:
			bounded = bounded and SynergyArea.get_count(kind) <= caps[kind]
	_check(bounded and BoomerangBehavior.get_saw_count() <= rules.saw_max, "with everything on, every effect stays under its cap")
	await _frames(2)
	_world.free()
	_world = null
	var left: int = BoomerangBehavior.get_saw_count() + BulletWell.get_count()
	for kind: StringName in caps:
		left += SynergyArea.get_count(kind)
	_check(left == 0, "a freed world releases every counter (%d left)" % left)
