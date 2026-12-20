extends SceneTree
## New Máquinas rebeldes enemies (issue 182): data, art and squads in their theme; the dish
## antenna boosts the machines around it, the node station's drones shut down with it, rotor
## drones shoot while circling and the laser spar burns at both ends.
## Run: godot --headless --path game -s res://tests/gameplay/machine_enemies_test.gd

const NEW_ENEMIES: Array[StringName] = [&"arrow_satellite", &"dish_antenna", &"rotor_drone", &"node_station", &"laser_spar"]
const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)
const DUMMY_SCRIPT: GDScript = preload("res://tests/gameplay/damage_dummy.gd")

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_data()
	await _check_antenna_boost()
	await _check_station_drones()
	await _check_drones_shoot()
	_check_spar_both_ends()
	_check_satellite_burst()
	print("machine_enemies_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


func _check_data() -> void:
	for id: StringName in NEW_ENEMIES:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id)
		_check(data != null and data.id == id, "%s: data" % id)
		_check(data.theme == &"machines", "%s: theme" % id)
		_check(ShipDesigns.has_design(id) and ShipDesigns.ENEMY_IDS.has(id), "%s: design / codex" % id)
		_check(EnemySprites.has_sprite(id), "%s: sprite" % id)
		_check(_in_machines(id), "%s: no squad in Máquinas rebeldes" % id)
	var station: EnemyData = load("res://data/enemies/node_station.tres")
	_check(station.spawns_enemies() and station.spawn_enemy.id == &"rotor_drone" and station.spawn_limit == 6
			and station.spawned_die_with_it, "node station drops up to 6 rotor drones that die with it")
	_check((load("res://data/enemies/dish_antenna.tres") as EnemyData).boosts_allies(), "antenna boosts")


func _in_machines(enemy_id: StringName) -> bool:
	var theme: EnemyTheme = ThemeCatalog.get_theme(&"machines")
	for squad: SquadData in theme.squads:
		for member: SquadMember in squad.members:
			if member.enemy != null and member.enemy.id == enemy_id:
				return true
	return false


## Antenna + 2 satellites, plus a chaser (not a machine) next to them.
func _check_antenna_boost() -> void:
	var world := _new_world()
	var target := Node2D.new()
	world.add_child(target)
	target.position = Vector2(0, 600)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave("res://data/squads/dish_antenna_relay.tres"), target)
	await _frames(3)
	var antenna: Enemy = _first(spawner, &"dish_antenna")
	_check(antenna != null, "antenna spawned")
	if antenna == null:
		world.free()
		return
	spawner.spawn_enemy_at(load("res://data/enemies/chaser.tres"), antenna.global_position + Vector2(60, 0))
	target.global_position = antenna.global_position + Vector2(0, 400)
	for enemy: Enemy in _active(spawner):
		if enemy != antenna:
			enemy.global_position = antenna.global_position + Vector2(80, 0)
			enemy.set_speed_factor(0.0)
	antenna._fire_cooldown = 0.05
	await _frames(6)
	var boosted: int = 0
	for enemy: Enemy in _active(spawner):
		if enemy.data.id == &"arrow_satellite" and enemy.is_fire_boosted():
			boosted += 1
		if enemy.data.id == &"chaser":
			_check(not enemy.is_fire_boosted(), "antenna does not boost non-machines")
	_check(boosted == 2, "antenna boosts the 2 satellites (%d)" % boosted)
	_check(not antenna.is_fire_boosted(), "antenna does not boost itself")
	world.free()


func _check_station_drones() -> void:
	var world := _new_world()
	var target := Node2D.new()
	world.add_child(target)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave("res://data/squads/node_station_solo.tres"), target)
	await _frames(3)
	var station: Enemy = _first(spawner, &"node_station")
	_check(station != null, "station spawned")
	if station == null:
		world.free()
		return
	for i: int in 2:
		station._spawn_timer = 0.01
		await _frames(4)
	var drones: int = 0
	for enemy: Enemy in _active(spawner):
		if enemy.data.id == &"rotor_drone" and enemy.spawn_parent == station:
			drones += 1
	_check(drones == 2, "station dropped 2 drones that know it (%d)" % drones)
	station.take_damage(99999.0)
	await _frames(2)
	_check(_active(spawner).is_empty() and spawner.alive_count == 0,
			"drones shut down with the station (alive %d)" % spawner.alive_count)
	world.free()


func _check_drones_shoot() -> void:
	var world := _new_world()
	var target := Node2D.new()
	world.add_child(target)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave("res://data/squads/rotor_drone_trio.tres"), target)
	var shots: int = 0
	for i: int in 240:
		await physics_frame
		shots = maxi(shots, spawner.get_projectile_count())
	_check(shots > 0, "rotor drones shoot while circling (%d bullets)" % shots)
	world.free()


func _check_spar_both_ends() -> void:
	var world := _new_world()
	var dummy: Node2D = DUMMY_SCRIPT.new()
	world.add_child(dummy)
	dummy.global_position = Vector2(-300, 0)  # Behind the spar.
	var spar: Enemy = (load("res://entities/enemies/enemy.tscn") as PackedScene).instantiate()
	world.add_child(spar)
	spar.activate(load("res://data/enemies/laser_spar.tres"), dummy, Vector2.ZERO)
	spar._beam_left = 1.0
	spar._beam_angle = 0.0  # Front points away from the dummy.
	spar._weapons.update_beam(0.01)
	_check(int(dummy.get(&"damage_taken")) > 0, "laser spar burns behind it too")
	world.free()


func _check_satellite_burst() -> void:
	var data: EnemyData = load("res://data/enemies/arrow_satellite.tres")
	_check(data.is_ranged() and data.burst_count == 3 and data.strafe_speed > 100.0, "satellite: bursts of 3 and strafes")


func _wave(squad_path: String) -> WaveData:
	var spawn := WaveSpawn.new()
	spawn.squad = load(squad_path)
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	return wave


func _new_world() -> Node2D:
	var world := Node2D.new()
	root.add_child(world)
	return world


func _new_spawner(world: Node2D) -> WaveSpawner:
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 8
	spawner.spawn_bounds = ARENA_BOUNDS
	world.add_child(spawner)
	return spawner


func _active(spawner: WaveSpawner) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for child: Node in spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active:
			result.append(enemy)
	return result


func _first(spawner: WaveSpawner, id: StringName) -> Enemy:
	for enemy: Enemy in _active(spawner):
		if enemy.data.id == id:
			return enemy
	return null


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: ", message)
