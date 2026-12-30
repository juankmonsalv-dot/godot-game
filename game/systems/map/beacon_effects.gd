class_name BeaconEffects
extends RefCounted
## What the special beacons do besides revealing their portal. RouteDirector calls prepare() when
## a beacon appears, on_progress() while the ship decodes it and on_captured() at the end.
## `spawner`, `player` and `scrap` may be null (test scenes): that part is skipped.

const AMBUSH_SQUAD: SquadData = preload("res://data/squads/scrapper_gang.tres")
const GUARDIANS: int = 2
const GUARDIAN_DISTANCE: float = 150.0
const GUARDED_SCRAP: int = 8
const CORSAIR_SCRAP: int = 18
const CORSAIR_AMBUSH_AT: float = 0.5
const PULSE_RADIUS: float = 420.0
const PULSE_PUSH: float = 850.0
const AID_TIME_FACTOR: float = 2.0
## Hull repaired, as a fraction of max hull (rounded up).
const AID_REPAIR: float = 0.1


static func prepare(beacon: RouteBeacon, spawner: WaveSpawner, rng: RandomNumberGenerator) -> void:
	match beacon.kind:
		BeaconKind.Type.AID:
			beacon.capture_time *= AID_TIME_FACTOR
		BeaconKind.Type.GUARDED:
			_spawn_guardians(beacon, spawner, rng)


static func on_progress(beacon: RouteBeacon, spawner: WaveSpawner) -> void:
	if beacon.kind != BeaconKind.Type.CORSAIR or beacon.ambush_done or beacon.progress < CORSAIR_AMBUSH_AT:
		return
	beacon.ambush_done = true
	Sfx.play(&"beacon_corsair")
	if spawner != null:
		spawner.spawn_squad(AMBUSH_SQUAD)


static func on_captured(beacon: RouteBeacon, spawner: WaveSpawner, player: Player, scrap: ScrapField) -> void:
	match beacon.kind:
		BeaconKind.Type.DRIFTER:
			Sfx.play(&"beacon_drifter")
		BeaconKind.Type.GUARDED:
			Sfx.play(&"item_pickup")
			_drop(scrap, beacon.global_position, GUARDED_SCRAP)
		BeaconKind.Type.PULSE:
			Sfx.play(&"beacon_pulse")
			_pulse(beacon, spawner)
		BeaconKind.Type.AID:
			Sfx.play(&"beacon_aid")
			if player != null:
				player.heal(maxi(Balance.HULL_UNIT, Balance.ceil_hull(float(player.max_hp) * AID_REPAIR)))
		BeaconKind.Type.CORSAIR:
			Sfx.play(&"item_pickup")
			_drop(scrap, beacon.global_position, CORSAIR_SCRAP)


static func _drop(scrap: ScrapField, at: Vector2, pieces: int) -> void:
	if scrap != null:
		scrap.drop(at, pieces)


## Two enemies of the floor around the beacon; it stays closed until both fall.
static func _spawn_guardians(beacon: RouteBeacon, spawner: WaveSpawner, rng: RandomNumberGenerator) -> void:
	var data: EnemyData = _pick_guardian(spawner)
	if data == null:
		return
	var remember: Callable = func(enemy: Enemy) -> void: beacon.add_guardian(enemy)
	spawner.enemy_spawned.connect(remember)
	var angle: float = rng.randf() * TAU
	for i: int in GUARDIANS:
		var offset: Vector2 = Vector2.from_angle(angle + TAU * i / GUARDIANS) * GUARDIAN_DISTANCE
		spawner.spawn_enemy_at(data, beacon.global_position + offset)
	spawner.enemy_spawned.disconnect(remember)


## The floor's enemy of middling health, of the floor's theme when it has one.
static func _pick_guardian(spawner: WaveSpawner) -> EnemyData:
	if spawner == null or not spawner.is_running or spawner.current_wave == null:
		return null
	var any: Array[EnemyData] = []
	var themed: Array[EnemyData] = []
	for spawn: WaveSpawn in spawner.current_wave.spawns:
		for squad: SquadData in spawn.get_choices():
			for member: SquadMember in squad.members:
				if member.enemy == null or member.enemy in any:
					continue
				any.append(member.enemy)
				if spawner.current_theme != null and member.enemy.theme == spawner.current_theme.id:
					themed.append(member.enemy)
	if themed.is_empty() and spawner.current_theme != null:
		# The floor's lines have none of its faction: take them from the theme, as tough as the lines.
		var top: int = 1
		for enemy: EnemyData in any:
			top = maxi(top, enemy.threat)
		for squad: SquadData in spawner.current_theme.squads:
			for member: SquadMember in squad.members:
				if member.enemy.theme == spawner.current_theme.id and member.enemy.threat <= top \
						and not member.enemy in themed:
					themed.append(member.enemy)
	var choices: Array[EnemyData] = themed if not themed.is_empty() else any
	if choices.is_empty():
		return null
	choices.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.max_health < b.max_health)
	return choices[(choices.size() - 1) / 2]


## Wipes enemy bullets and shoves enemies away. No damage.
static func _pulse(beacon: RouteBeacon, spawner: WaveSpawner) -> void:
	var center: Vector2 = beacon.global_position
	Shockwave.blast(spawner, beacon.get_parent(), center, PULSE_RADIUS, 0, true, beacon.get_color(), false)
	if spawner == null:
		return
	for enemy: Enemy in spawner.get_active_enemies():
		if enemy.global_position.distance_to(center) <= PULSE_RADIUS:
			enemy.push(center.direction_to(enemy.global_position) * PULSE_PUSH)
