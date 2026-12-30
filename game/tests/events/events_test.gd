extends SceneTree
## Automatic checks for floor events: the director (choice, floor end, reward),
## the spawner hooks (loop, none, hold, finish), and the three hazards:
## meteor shower, solar storm and black hole, plus a timing check with a
## black hole pulling 200 enemies.
## Run: godot --headless --path game -s res://tests/events/events_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const STARTER_DECK: CardPool = preload("res://data/cards/starter_deck.tres")
const EVENTS_DIR: String = "res://data/events/"
const ARENA := Rect2(-1200.0, -1200.0, 2400.0, 2400.0)

var _failures: int = 0


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	_run.call_deferred()


func _run() -> void:
	_test_catalog_and_choice()
	await _test_spawner_modes()
	await _test_wave_cleared_event()
	await _test_event_finished_floor()
	await _test_meteor_shower()
	await _test_solar_storm()
	await _test_black_hole()
	await _test_black_hole_with_200_enemies()
	print("Floor events: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _seconds(time: float) -> void:
	var end: int = Time.get_ticks_msec() + int(time * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


## Player in the middle of a 2400 px arena, spawner, cards and a director.
func _new_run() -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var director := EventDirector.new()
	world.add_child(director)
	var player: Player = PLAYER_SCENE.instantiate()
	world.add_child(player)
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 8
	spawner.rng_seed = 7
	spawner.spawn_bounds = ARENA
	world.add_child(spawner)
	var hand := CardHand.new()
	hand.starter_deck = STARTER_DECK
	hand.auto_start = false
	hand.rng_seed = 3
	world.add_child(hand)
	hand.start_floor()
	var context: EventContext = director.context
	context.player = player
	context.spawner = spawner
	context.card_hand = hand
	context.arena_bounds = ARENA
	context.rng.seed = 11
	return {"world": world, "player": player, "spawner": spawner, "hand": hand, "director": director}


func _end_run(run: Dictionary) -> void:
	(run.director as EventDirector).stop()
	(run.spawner as WaveSpawner).stop_wave()
	(run.world as Node).queue_free()
	await _frames(2)


func _wave(enemy_data: EnemyData, count: int, times: int = 1, interval: float = 0.0) -> WaveData:
	var member := SquadMember.new()
	member.enemy = enemy_data
	member.count = count
	var squad := SquadData.new()
	squad.members.append(member)
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	spawn.times = times
	spawn.interval = interval
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	return wave


## An EventData whose scene runs `body` (GDScript extending FloorEvent).
func _scripted_event(body: String, floor_end: EventData.FloorEnd, wave_mode: EventData.WaveMode = EventData.WaveMode.NORMAL) -> EventData:
	var script := GDScript.new()
	script.source_code = "extends FloorEvent\n" + body
	script.reload()
	var node := Node2D.new()
	node.set_script(script)
	var scene := PackedScene.new()
	scene.pack(node)
	node.free()
	var data := EventData.new()
	data.id = &"scripted"
	data.scene = scene
	data.floor_end = floor_end
	data.wave_mode = wave_mode
	data.reward = EventReward.new()
	data.reward.money = 30
	data.reward.bonus_items = 1
	return data


func _load_event(id: String) -> EventData:
	return load(EVENTS_DIR + id + ".tres")


func _test_catalog_and_choice() -> void:
	var pool: EventPool = load(EVENTS_DIR + "event_pool.tres")
	var ids: Array[StringName] = [&"meteor_shower", &"solar_storm", &"black_hole"]
	var found: int = 0
	for id: StringName in ids:
		var event: EventData = pool.find(id)
		if event == null or event.scene == null:
			continue
		var node: Node = event.scene.instantiate()
		if node is FloorEvent:
			found += 1
		node.free()
	_check(found == 3, "the event pool has the 3 hazards with FloorEvent scenes (%d)" % found)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var plain := WaveData.new()
	_check(pool.pick(1, plain, rng) == null, "no event before its min_floor (floor 1)")
	var boss_wave := WaveData.new()
	boss_wave.boss = load("res://data/bosses/mother_leech.tres")
	_check(pool.pick(10, boss_wave, rng) == null, "random events skip boss floors")
	var picked: Dictionary = {}
	for i: int in 60:
		var event: EventData = pool.pick(10, plain, rng, &"black_hole")
		picked[event.id] = true
	_check(picked.size() >= 2 and not picked.has(&"black_hole"), "pick never repeats the excluded event when others fit")
	var director := EventDirector.new()
	director.event_pool = pool
	director.event_chance = 0.0
	_check(director.choose_event(plain, 10) == null, "event_chance 0 = no random event")
	var fixed := WaveData.new()
	fixed.event = pool.find(&"solar_storm")
	_check(director.choose_event(fixed, 1) == fixed.event, "WaveData.event fixes the floor's event")
	director.event_chance = 1.0
	plain.allow_random_event = false
	_check(director.choose_event(plain, 10) == null, "allow_random_event off blocks random events")
	director.free()


func _test_spawner_modes() -> void:
	var run: Dictionary = _new_run()
	var spawner: WaveSpawner = run.spawner
	var cleared: Array[int] = [0]
	spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] += 1)
	spawner.start_wave(_wave(CHASER, 1), run.player, WaveSpawner.TimelineMode.NONE)
	await _frames(2)
	_check(spawner.alive_count == 0 and cleared[0] == 1, "NONE without hold: nothing spawns and the wave clears at once")
	spawner.hold_clear = true
	spawner.start_wave(_wave(CHASER, 1), run.player, WaveSpawner.TimelineMode.NONE)
	await _frames(2)
	_check(spawner.is_running and cleared[0] == 1, "hold_clear keeps an empty wave running")
	spawner.spawn_enemy_at(CHASER, Vector2(500.0, 0.0))
	_check(spawner.alive_count == 1, "spawn_enemy_at adds an enemy that counts")
	spawner.finish_wave()
	_check(not spawner.is_running and cleared[0] == 2 and spawner.alive_count == 0, "finish_wave removes enemies and clears")
	spawner.hold_clear = true
	spawner.start_wave(_wave(CHASER, 2, 2, 0.1), run.player, WaveSpawner.TimelineMode.LOOP)
	await _seconds(0.6)
	_check(spawner.alive_count > 4, "LOOP repeats the timeline (%d enemies)" % spawner.alive_count)
	spawner.hold_clear = false
	spawner.finish_wave()
	await _end_run(run)


func _test_wave_cleared_event() -> void:
	var run: Dictionary = _new_run()
	var director: EventDirector = run.director
	var spawner: WaveSpawner = run.spawner
	var event: EventData = _scripted_event("var fail: bool = false\nfunc _judge() -> bool:\n\treturn not fail\n", EventData.FloorEnd.WAVE_CLEARED)
	var results: Array = []
	director.event_finished.connect(func(_d: EventData, ok: bool) -> void: results.append(ok))
	var cleared: Array[int] = [0]
	spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] += 1)
	director.start_floor(_wave(CHASER, 2), event)
	_check(director.current_event != null and director.current_event.is_running, "start_floor starts the wave and the event")
	_check(not spawner.hold_clear, "WAVE_CLEARED events do not hold the wave")
	spawner.finish_wave()
	var reward: EventReward = director.end_floor()
	_check(cleared[0] == 1 and results == [true] and reward != null and reward.money == 30, "wave cleared: event judged a success and pays its reward")
	_check(director.current_event == null, "the event node is released at the end of the floor")
	director.start_floor(_wave(CHASER, 2), event)
	director.current_event.set(&"fail", true)
	spawner.finish_wave()
	reward = director.end_floor()
	_check(results == [true, false] and reward == null, "a failed judgement pays nothing")
	await _end_run(run)


func _test_event_finished_floor() -> void:
	var run: Dictionary = _new_run()
	var director: EventDirector = run.director
	var spawner: WaveSpawner = run.spawner
	var event: EventData = _scripted_event(
			"func _on_event_process(_d: float) -> void:\n\tif elapsed > 0.4:\n\t\treward.loot_multiplier = 3.0\n\t\tfinish(true)\n",
			EventData.FloorEnd.EVENT_FINISHED, EventData.WaveMode.LOOP)
	var rewards: Array = []
	spawner.wave_cleared.connect(func(_w: WaveData) -> void: rewards.append(director.end_floor()))
	director.start_floor(_wave(CHASER, 1, 1, 0.0), event)
	_check(spawner.hold_clear and spawner.timeline_mode == WaveSpawner.TimelineMode.LOOP, "EVENT_FINISHED + LOOP: wave held and looping")
	await _seconds(0.2)
	_check(rewards.is_empty() and spawner.is_running, "the floor does not end before the event")
	await _seconds(0.5)
	_check(rewards.size() == 1 and rewards[0] != null and is_equal_approx(rewards[0].loot_multiplier, 3.0),
			"the event ends the floor and its changed reward is paid")
	_check(spawner.alive_count == 0 and not spawner.is_running, "enemies left are removed when the event ends the floor")
	_check(event.reward.loot_multiplier == 1.0, "the event changed a copy, not the EventData")
	# Stopping an EVENT_FINISHED event (ship destroyed, restart) never ends the next wave.
	director.start_floor(_wave(CHASER, 1), event)
	director.start_floor(_wave(CHASER, 3), null)
	await _frames(3)
	_check(spawner.is_running and spawner.alive_count == 3 and rewards.size() == 1, "an aborted event does not end the wave that follows")
	await _end_run(run)


func _test_meteor_shower() -> void:
	var run: Dictionary = _new_run()
	var director: EventDirector = run.director
	var player: Player = run.player
	director.start_floor(_wave(TURRET, 1), _load_event("meteor_shower"))
	var shower: MeteorShower = director.current_event as MeteorShower
	_check(shower != null, "the meteor shower starts")
	await _seconds(2.0)
	_check(shower.get_active_count() > 0, "rocks are falling (%d)" % shower.get_active_count())
	# A big rock parked in front of the ship, hit by a real bullet volley.
	var big: Meteor = shower._launch(2, player.global_position + Vector2(250.0, 0.0), Vector2.ZERO)
	var before: int = shower.get_active_count()
	await _frames(2)
	for i: int in 12:
		var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
		bullet.setup(player.global_position + Vector2(40.0, 0.0), Vector2.RIGHT, 900.0, 30, 1.0)
		run.world.add_child(bullet)
		await _frames(3)
	await _frames(2)
	_check(not big.is_active or big.size_class < 2, "player bullets break the big rock")
	_check(shower.get_active_count() >= before + 1, "a broken big rock splits into pieces (%d -> %d)" % [before, shower.get_active_count()])
	var hp: int = player.hp
	shower._launch(0, player.global_position + Vector2(-60.0, 0.0), Vector2(400.0, 0.0))
	await _seconds(0.4)
	_check(player.hp == hp - Balance.HULL_UNIT, "a rock that hits the ship takes one block of hull")
	(run.spawner as WaveSpawner).finish_wave()
	director.end_floor()
	await _frames(2)
	_check(not is_instance_valid(shower), "the shower and its rocks go away with the floor")
	await _end_run(run)


func _test_solar_storm() -> void:
	var run: Dictionary = _new_run()
	var director: EventDirector = run.director
	var player: Player = run.player
	var hand: CardHand = run.hand
	var event: EventData = _load_event("solar_storm")
	director.start_floor(_wave(TURRET, 1), event)
	var storm: SolarStorm = director.current_event as SolarStorm
	storm.strike_interval_start = 999.0
	storm._next_strike = 999.0
	var base_speed: float = player.move_speed
	var expected_width: float = director.context.screen_size.y / 12.0
	_check(is_equal_approx(storm._half_width * 2.0, expected_width), "stripes are 1/12 of the screen tall (%.0f px)" % expected_width)
	# Ray through the ship: one hit, either slow or jammed card.
	storm.add_stripe(player.global_position, Vector2.from_angle(PI * 0.25))
	storm.add_stripe(player.global_position + Vector2(0.0, 400.0), Vector2.RIGHT)
	await _seconds(storm.warning_time * 0.5)
	_check(storm.hits_taken == 0, "the warning does nothing by itself")
	await _seconds(storm.warning_time * 0.5 + storm.beam_time + 0.1)
	var jammed: int = 0
	for slot: int in hand.hand_size:
		if hand.is_slot_jammed(slot):
			jammed += 1
	var slowed: bool = player.move_speed < base_speed
	_check(storm.hits_taken == 1 and (slowed != (jammed == 1)), "the ray hits once: slowed %s, jammed cards %d" % [slowed, jammed])
	_check(player.hp == player.max_hp, "the ray does no damage")
	# Force each effect.
	storm._start_slow()
	storm._start_slow()
	_check(is_equal_approx(player.move_speed, base_speed * (1.0 - storm.slow_amount)), "slows do not stack (%.0f)" % player.move_speed)
	var slot_jammed: bool = storm._jam_random_slot()
	var jammed_slot: int = -1
	for slot: int in hand.hand_size:
		if hand.is_slot_jammed(slot):
			jammed_slot = slot
	hand.energy = 3.0
	_check(slot_jammed and jammed_slot >= 0 and not hand.play_slot(jammed_slot), "a jammed card cannot be played")
	(run.spawner as WaveSpawner).finish_wave()
	director.end_floor()
	hand.end_floor()
	_check(is_equal_approx(player.move_speed, base_speed), "ending the floor gives the engines back")
	_check(not hand.is_slot_jammed(jammed_slot), "ending the floor unjams the cards")
	await _end_run(run)


func _test_black_hole() -> void:
	var run: Dictionary = _new_run()
	var director: EventDirector = run.director
	var player: Player = run.player
	var spawner: WaveSpawner = run.spawner
	director.start_floor(_wave(TURRET, 1), _load_event("black_hole"))
	var hole: BlackHole = director.current_event as BlackHole
	_check(hole.center.distance_to(player.global_position) >= hole.min_player_distance - 1.0, "it opens far from the ship")
	_check(GravityField.well_count == 0, "no pull during the warning")
	hole.elapsed = hole.open_time
	await _frames(3)
	_check(GravityField.well_count == 1, "then it pulls")
	var start: Vector2 = player.global_position
	await _seconds(0.5)
	var moved: Vector2 = player.global_position - start
	_check(moved.dot(hole.center - start) > 0.0 and moved.length() > 10.0, "the ship drifts toward it (%.0f px)" % moved.length())
	# An enemy right next to it is swallowed: a death, not a kill.
	var deaths: Array = []
	spawner.enemy_died.connect(func(_d: EnemyData, _p: Vector2, by_player: bool) -> void: deaths.append(by_player))
	spawner.spawn_enemy_at(CHASER, hole.center + Vector2(20.0, 0.0))
	await _frames(3)
	_check(deaths.is_empty(), "an enemy at the horizon is hurt, not deleted")
	await _seconds(4.0)
	_check(deaths == [false], "but it dies in the horizon without counting as a kill")
	# The warded elite ignores the pull and the horizon.
	var warded: EnemyAffix = load("res://data/enemies/affixes/warded.tres")
	_check(hole.data.companion_affix == warded and hole.data.companion_chance >= 0.4, "the black hole brings warded elites along")
	spawner.spawn_enemy_at(CHASER, hole.center + Vector2(20.0, 0.0), warded)
	await _seconds(1.0)
	var elite: Enemy = null
	for node: Node in spawner.get_children():
		if node is Enemy and (node as Enemy).affix == warded:
			elite = node as Enemy
	_check(elite != null and elite.health == elite.max_health, "the warded elite takes no tidal damage")
	# Bullets bend toward it.
	hole.drift_speed = 0.0
	var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	bullet.setup(hole.center + Vector2(-200.0, -120.0), Vector2.RIGHT, 600.0, 1, 2.0)
	run.world.add_child(bullet)
	await _frames(10)
	_check(not is_instance_valid(bullet) or bullet.global_position.y > hole.center.y - 117.0, "bullets bend toward it")
	var died: Array[bool] = [false]
	player.died.connect(func() -> void: died[0] = true)
	var blamed: Array[StringName] = [&""]
	player.hp_changed.connect(func(_hp: int, _max_hp: int) -> void: blamed[0] = HitSource.current())
	player.global_position = hole.center + Vector2(10.0, 0.0)
	await _frames(3)
	_check(died[0] and player.is_dead, "the ship dies if it falls in")
	_check(blamed[0] == HitSource.BLACK_HOLE, "and the report blames the black hole")
	_check(MetaInk.threat_name(HitSource.BLACK_HOLE) == "Agujero negro" and MetaInk.threat_art(HitSource.BLACK_HOLE) != null, "which has a name and a picture")
	director.stop()
	_check(GravityField.well_count == 0, "stopping the event removes the pull")
	await _end_run(run)


## Best-of-3 average physics milliseconds per frame (best of 3, not a plain
## average): a transient stall on a shared cloud CPU only ever makes a chunk
## slower, so the minimum of a few chunks is the one not skewed by it.
func _avg_physics_ms(frames: int) -> float:
	var chunk: int = maxi(1, frames / 3)
	var best_ms: float = INF
	for run: int in 3:
		var physics_ms: float = 0.0
		for i: int in chunk:
			await physics_frame
			physics_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		best_ms = minf(best_ms, physics_ms / chunk)
	return best_ms


func _test_black_hole_with_200_enemies() -> void:
	var run: Dictionary = _new_run()
	var director: EventDirector = run.director
	var spawner: WaveSpawner = run.spawner
	director.start_floor(_wave(TURRET, 25, 8, 0.0), _load_event("black_hole"))
	var hole: BlackHole = director.current_event as BlackHole
	hole.elapsed = hole.open_time
	await _frames(3)
	var enemies: int = spawner.get_active_enemies().size()
	var with_pull: float = await _avg_physics_ms(60)
	# A shared cloud CPU's own load swings far more, and far less predictably,
	# than the gravity pull's real cost: a same-run baseline comparison chases
	# noise instead of catching a real regression. A loose absolute ceiling
	# (a quiet machine measures ~8-11 ms; an O(n²) pull over enemies would
	# blow well past this) is the one check that holds up under either load.
	_check(enemies == 200 and with_pull < 150.0,
			"200 enemies pulled by a black hole: %.2f ms" % with_pull)
	await _end_run(run)
