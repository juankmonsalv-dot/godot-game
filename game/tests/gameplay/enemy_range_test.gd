extends SceneTree
## Attack range rules: only snipers reach beyond the edge of the screen; everyone else has to
## come close, and stands close enough to be able to shoot.
## Run: godot --headless --path game -s res://tests/gameplay/enemy_range_test.gd

const FOLDER: String = "res://data/enemies/"
const SNIPERS: Array[StringName] = [&"sniper", &"javelin"]
## Half the width of what the camera shows (960 px): beyond it an enemy shoots from off screen.
const MAX_RANGE: float = 480.0
## How far past its attack range a bullet may still fly (jugglers' balls bounce, so not them).
const MAX_BULLET_REACH: float = 1.35
const APPROACH_SECONDS: float = 7.0

var _failed: bool = false


func _initialize() -> void:
	var walkers: Array[EnemyData] = []
	for file: String in DirAccess.get_files_at(FOLDER):
		if not file.trim_suffix(".remap").ends_with(".tres"):
			continue
		var data: EnemyData = load(FOLDER + file.trim_suffix(".remap"))
		if SNIPERS.has(data.id):
			_check(data.fire_range >= 800.0 and data.aim_line, "%s: a sniper needs a long, marked shot" % data.id)
			continue
		_check_data(data)
		if data.is_ranged() and data.fire_range > 0.0 and data.speed > 0.0:
			walkers.append(data)
	await _check_approach(walkers)
	print("enemy_range_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


func _check_data(data: EnemyData) -> void:
	var fires: bool = data.fire_range > 0.0 and (data.is_ranged() or data.orbit_fires or data.blink_fires
			or data.behavior == EnemyData.Behavior.BROADSIDE)
	if fires:
		_check(data.fire_range <= MAX_RANGE, "%s: shoots from %d px" % [data.id, int(data.fire_range)])
		var bullets: bool = not data.has_beam() and data.rune_radius <= 0.0 and not data.boosts_allies() and data.launch_enemy == null
		if bullets and data.projectile_bounces == 0 and data.id != &"dead_turret":
			var reach: float = data.projectile_speed * data.projectile_lifetime
			_check(reach <= data.fire_range * MAX_BULLET_REACH, "%s: bullets fly %d px" % [data.id, int(reach)])
	if fires and data.is_ranged() and data.speed > 0.0:
		_check(data.preferred_distance + data.distance_tolerance < data.fire_range, "%s: stops out of its own range" % data.id)
	if data.behavior == EnemyData.Behavior.DASH:
		_check(data.dash_range <= MAX_RANGE, "%s: charges from %d px" % [data.id, int(data.dash_range)])
	if data.zone_interval > 0.0:
		_check(data.zone_range <= MAX_RANGE and data.preferred_distance + data.distance_tolerance < data.zone_range,
				"%s: zone range" % data.id)
	if data.jams_cards():
		_check(data.jam_range <= MAX_RANGE and data.preferred_distance + data.distance_tolerance < data.jam_range,
				"%s: jam range" % data.id)


## Each one starts out of range, walks in and gets to charge a shot, never from further than its range.
func _check_approach(walkers: Array[EnemyData]) -> void:
	await process_frame
	var ship := CharacterBody2D.new()
	root.add_child(ship)
	var spawner := WaveSpawner.new()
	spawner.spawn_bounds = Rect2(-1200, -1200, 2400, 2400)
	root.add_child(spawner)
	spawner.start_wave(WaveData.new(), ship, WaveSpawner.TimelineMode.NONE)
	spawner.hold_clear = true
	spawner.set_process(false)
	spawner.is_running = true
	var waiting: Array[Enemy] = []
	for i: int in walkers.size():
		var start: Vector2 = Vector2.from_angle(TAU * float(i) / float(walkers.size())) * (walkers[i].fire_range + 80.0)
		var enemy: Enemy = spawner._spawn_enemy(walkers[i], start)
		_check(enemy != null, "%s: does not spawn" % walkers[i].id)
		if enemy != null:
			waiting.append(enemy)
	for frame: int in int(APPROACH_SECONDS * 60.0):
		await physics_frame
		for i: int in range(waiting.size() - 1, -1, -1):
			var enemy: Enemy = waiting[i]
			var distance: float = enemy.global_position.distance_to(ship.global_position)
			# No visible windup (big tops) or charges on rocks (blasters): being in range is enough.
			var no_windup: bool = enemy.data.fire_windup <= 0.0 or enemy.data.charge_interval > 0.0
			if enemy._is_charging or (no_windup and distance <= enemy.data.fire_range):
				_check(distance <= enemy.data.fire_range + 10.0, "%s: charges from %d px" % [enemy.data.id, int(distance)])
				waiting.remove_at(i)
		if waiting.is_empty():
			break
	for enemy: Enemy in waiting:
		_check(false, "%s: never gets to shoot" % enemy.data.id)
	spawner.stop_wave()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		print("FAIL: ", message)
