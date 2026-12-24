extends SceneTree
## Enemies of the five factions of issue 242 (Mining Consortium, Carnival, Clockmakers, Eclipse Court and
## The Signal): data, theme, squads, sprite, codex and sounds; and their mechanics in a real WaveSpawner.
## Run: godot --headless --path game -s res://tests/gameplay/faction_enemies_test.gd

const NEW_ENEMIES: Dictionary = {
	&"rock_hauler": &"miners", &"blaster": &"miners", &"quarry_digger": &"miners", &"mine_cart": &"miners",
	&"balloon": &"carnival", &"juggler": &"carnival", &"big_top": &"carnival", &"stunt_cannon": &"carnival",
	&"second_hand": &"clockmakers", &"pendulum": &"clockmakers", &"great_dial": &"clockmakers", &"hourglass": &"clockmakers",
	&"page_disc": &"eclipse", &"herald": &"eclipse", &"umbra": &"eclipse", &"duelist": &"eclipse",
	&"echo": &"signal", &"glitcher": &"signal", &"repeater": &"signal", &"mirror_feed": &"signal",
}
const SKILL_SOUNDS: Array[StringName] = [
	&"rock_hauler", &"blaster", &"balloon", &"stunt_cannon", &"second_hand", &"great_dial", &"hourglass",
	&"herald", &"duelist", &"echo", &"glitcher",
]
const SHIP_SOURCE: String = """extends CharacterBody2D
var damage_taken: int = 0
var slow: float = 1.0
signal shot_fired()
func take_damage(amount: int) -> void:
	damage_taken += amount
func apply_slow(factor: float, _seconds: float) -> void:
	slow = factor
"""
const STEP: float = 1.0 / 60.0

var _failed: bool = false
var _ship: CharacterBody2D
var _spawner: WaveSpawner


func _initialize() -> void:
	for id: StringName in NEW_ENEMIES:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id)
		_check(data != null and data.id == id, "%s: data" % id)
		if data == null:
			continue
		_check(data.theme == NEW_ENEMIES[id], "%s: theme" % id)
		_check(_theme_has(NEW_ENEMIES[id], id), "%s: no squad in its theme" % id)
		_check(EnemySprites.has_sprite(id), "%s: no sprite" % id)
		_check(ShipDesigns.has_design(id) and ShipDesigns.ENEMY_IDS.has(id), "%s: no codex design" % id)
		_check(ResourceLoader.exists("res://assets/audio/sfx/enemy_death_%s.wav" % id), "%s: no death sound" % id)
	for id: StringName in SKILL_SOUNDS:
		_check(ResourceLoader.exists("res://assets/audio/sfx/enemy_skill_%s.wav" % id), "%s: no skill sound" % id)
	for theme_id: StringName in [&"miners", &"carnival", &"clockmakers", &"eclipse", &"signal"]:
		_check_theme(ThemeCatalog.get_theme(theme_id))
	await process_frame
	var script := GDScript.new()
	script.source_code = SHIP_SOURCE
	script.reload()
	_ship = CharacterBody2D.new()
	_ship.set_script(script)
	_ship.collision_layer = 1
	_ship.collision_mask = 16
	var collision := CollisionShape2D.new()
	collision.shape = CircleShape2D.new()
	(collision.shape as CircleShape2D).radius = 12.0
	_ship.add_child(collision)
	root.add_child(_ship)
	_spawner = WaveSpawner.new()
	_spawner.spawn_bounds = Rect2(-800, -500, 1600, 1000)
	root.add_child(_spawner)
	for test: Callable in [_rocks, _charge, _blast_proof, _guard, _cart, _balloon, _bounces, _cannon, _needles, _pendulum, _dial,
			_rewind, _flash, _veil, _duel, _echo, _echo_ends, _hops, _mirror]:
		_new_wave()
		await test.call()
	_spawner.stop_wave()
	await _frames(2)
	_check(EnemyTricks._clock_users.is_empty() and EnemyTricks._relays.is_empty() and EnemyTricks.fallen.is_empty(),
			"registries keep enemies that left")
	print("faction_enemies_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


func _new_wave() -> void:
	_spawner.start_wave(WaveData.new(), _ship, WaveSpawner.TimelineMode.NONE)
	_spawner.hold_clear = true
	_spawner.set_process(false)
	_spawner.is_running = true
	_ship.global_position = Vector2.ZERO
	_ship.set(&"damage_taken", 0)
	_ship.set(&"slow", 1.0)


func _check_theme(theme: EnemyTheme) -> void:
	_check(theme != null, "theme missing")
	if theme == null:
		return
	var threats: Array[int] = []
	for squad: SquadData in theme.squads:
		threats.append(EnemyTheme.squad_threat(squad))
		for member: SquadMember in squad.members:
			_check(member.enemy.theme == theme.id, "%s: %s is from another theme" % [theme.id, member.enemy.id])
	threats.sort()
	_check(threats[0] <= 6 and threats[threats.size() - 1] >= 9, "%s: no light or heavy squads %s" % [theme.id, threats])
	_check((theme.roll_weight < 0.3) == (theme.id == &"carnival"), "%s: roll weight" % theme.id)


func _rocks() -> void:
	var hauler: Enemy = _spawn(&"rock_hauler", Vector2(500, 0))
	for i: int in 20:
		hauler.trick_requested.emit(hauler, &"rock", {"position": Vector2(-700 + 70 * i, 300), "radius": 26.0})
	await _frames(3)
	_check(_rocks_near() == EnemyRequests.MAX_ROCKS, "rock hauler: %d rocks" % _rocks_near())
	hauler.trick_requested.emit(hauler, &"rock", {"position": Vector2(10, 0), "radius": 26.0})
	await _frames(2)
	_check(AsteroidField.nearest_rock(Vector2.ZERO, 60.0).z == 0.0, "rock hauler: rock on top of the ship")
	_spawner.finish_wave()
	await _frames(2)
	_check(_rocks_near() == 0, "rock hauler: the rocks outlive the wave")


func _charge() -> void:
	var blaster: Enemy = _spawn(&"blaster", Vector2(400, 0))
	blaster.trick_requested.emit(blaster, &"rock", {"position": Vector2(150, 0), "radius": 26.0})
	await _frames(3)
	blaster._tricks._timer = 0.0
	await _frames(2)
	_check(blaster._tricks.charges.size() == 1 and absf(blaster._tricks.charges[0].x - 150.0) < 2.0, "blaster: charge not on the rock")
	var near: Enemy = _spawn(&"chaser", Vector2(150, 60))
	near.set_physics_process(false)
	await _frames(100)
	_check(not near.is_active, "blaster: the blast spares its own side")
	_check(_rocks_near() == 0, "blaster: the rock survives")
	blaster._tricks._timer = 0.0
	await _frames(2)
	blaster.take_damage(9999.0)
	_spawner.get_projectile_pool().clear()
	await _frames(100)
	_check(_spawner.get_projectile_count() == 0, "blaster: the charge outlives it")


func _blast_proof() -> void:
	var blaster: Enemy = _spawn(&"blaster", Vector2(400, 0))
	blaster.set_physics_process(false)
	for is_proof: bool in [false, true]:
		blaster.trick_requested.emit(blaster, &"rock", {"position": Vector2(200, 0), "radius": 26.0})
		await _frames(3)
		if is_proof:
			_ship.set_meta(&"rock_blast_proof", true)
		_spawner.get_projectile_pool().clear()
		blaster._tricks._detonate(Vector2(200, 0))
		_check((_spawner.get_projectile_count() == 0) == is_proof, "blaster: shards with proof %s" % is_proof)
	_ship.remove_meta(&"rock_blast_proof")


func _guard() -> void:
	var digger: Enemy = _spawn(&"quarry_digger", Vector2(300, 0))
	_check(digger.data.guard_degrees > 0.0 and digger.data.rock_guard, "quarry_digger: no rock guard")
	await _frames(5)


func _cart() -> void:
	var cart: Enemy = _spawn(&"mine_cart", Vector2(500, 0))
	cart.trick_requested.emit(cart, &"rock", {"position": Vector2(300, 0), "radius": 26.0})
	await _until(func() -> bool: return cart.global_position.x < 100.0, 240)
	_check(cart.global_position.x < 100.0, "mine cart: never ran")
	_check(_rocks_near() == 0, "mine cart: the rock stops it")


func _balloon() -> void:
	var balloon: Enemy = _spawn(&"balloon", Vector2(60, 0))
	balloon._tricks.is_bomb = false
	balloon.take_damage(9999.0)
	await _frames(3)
	_check(int(_ship.get(&"damage_taken")) == 0, "balloon: the prize explodes")
	balloon = _spawn(&"balloon", Vector2(60, 0))
	balloon._tricks.is_bomb = true
	balloon.take_damage(9999.0)
	await _frames(3)
	_check(int(_ship.get(&"damage_taken")) > 0, "balloon: the bomb does nothing")


func _bounces() -> void:
	var juggler: Enemy = _spawn(&"juggler", Vector2(400, 0))
	for i: int in 3:
		_check(juggler._tricks.balls_left == 3 - i, "juggler: balls %d" % juggler._tricks.balls_left)
		juggler._tricks.on_fired()
	_check(juggler._fire_cooldown >= juggler.data.juggle_reload, "juggler: no pause to reload")
	var wall := StaticBody2D.new()
	wall.collision_layer = 16
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(40, 400)
	wall.add_child(shape)
	root.add_child(wall)
	wall.global_position = Vector2(300, 300)
	await _frames(2)
	var ball: EnemyProjectile = _spawner.get_projectile_pool().fire(Vector2(200, 300), Vector2.RIGHT, 400.0, 1, 5.0, Color.RED)
	ball.bounces_left = 1
	await _frames(40)
	_check(ball.is_active and ball._velocity.x < 0.0 and ball.bounces_left == 0, "juggler: the ball does not bounce")
	wall.free()


func _cannon() -> void:
	var cannon: Enemy = _spawn(&"stunt_cannon", Vector2(400, 0))
	cannon._aim = Vector2.LEFT
	cannon._weapons.fire()
	await _frames(3)
	var flyers: Array[Enemy] = _spawner.get_active_enemies().filter(func(e: Enemy) -> bool: return e.data.id == &"acrobat")
	_check(flyers.size() == 1 and flyers[0]._heading.x < -0.9, "stunt cannon: no acrobat")


func _needles() -> void:
	var hand: Enemy = _spawn(&"second_hand", Vector2(300, 0))
	EnemyTricks.clock = 0.0
	hand._tricks._place_needle()
	var needle: EnemyProjectile = _bullets()[0]
	var place: Vector2 = needle.global_position
	await _frames(120)
	_check(needle.global_position == place and needle.hold_left > 0.0, "second hand: the needle leaves early")
	var count: int = _bullets().size()
	_check(count >= 2, "second hand: %d needles" % count)
	var waits: Array = _bullets().map(func(b: EnemyProjectile) -> float: return b.hold_left)
	_check(waits.max() - waits.min() < 0.05, "second hand: needles leave at different times")
	await _frames(130)
	_check(needle.global_position != place, "second hand: the needle never leaves")
	EnemyTricks.clock = EnemyTricks.CHIME_PERIOD - 0.5
	count = _bullets().size()
	hand._tricks._place_needle()
	_check(_bullets().size() == count, "second hand: a needle without warning")


func _pendulum() -> void:
	var weight: Enemy = _spawn(&"pendulum", Vector2(300, 0))
	var low: float = 0.0
	var high: float = 0.0
	for i: int in 230:
		await physics_frame
		low = minf(low, weight.global_position.y)
		high = maxf(high, weight.global_position.y)
		_check(absf(weight.global_position.distance_to(weight._tricks.pivot) - weight.data.swing_length) < 1.0, "pendulum: rod changes length")
	_check(low < -80.0 and high > 80.0, "pendulum: swings %.0f to %.0f" % [low, high])


func _dial() -> void:
	var dial: Enemy = _spawn(&"great_dial", Vector2(400, 0))
	var turret: Enemy = _spawn(&"turret", Vector2(0, 400))
	turret._fire_cooldown = 90.0
	EnemyTricks.clock = EnemyTricks.CHIME_PERIOD - 0.05
	EnemyTricks.chimes = 0
	dial._tricks._seen_chimes = 0
	await _frames(8)
	_check(_spawner.get_projectile_count() == 0, "great dial: shoots at half turn")
	EnemyTricks.clock = EnemyTricks.CHIME_PERIOD * 2.0 - 0.05
	await _frames(90)
	_check(_spawner.get_projectile_count() > dial.data.burst_count, "great dial: %d bullets" % _spawner.get_projectile_count())


func _rewind() -> void:
	var glass: Enemy = _spawn(&"hourglass", Vector2(500, 0))
	await _frames(60)
	var old: Vector2 = glass._tricks._path[0]
	glass.take_damage(9999.0)
	_check(glass.is_active and glass.health == ceili(glass.max_health * 0.5), "hourglass: does not rewind")
	await _until(func() -> bool: return glass._tricks.rewind_left <= 0.0, 90)
	_check(glass.global_position.distance_to(old) < 12.0, "hourglass: returns somewhere else")
	await _frames(5)
	glass._is_ghost = false
	glass.take_damage(9999.0)
	_check(not glass.is_active, "hourglass: rewinds twice")


func _flash() -> void:
	var herald: Enemy = _spawn(&"herald", Vector2(400, 0))
	herald.set_physics_process(false)
	herald._tricks._timer = 0.0
	herald._tricks._update_flash(STEP)
	await _frames(3)
	_check(herald._tricks.flash_left > 2.9 and _rocks_near() >= 2, "herald: %d pillars" % _rocks_near())
	herald._tricks.flash_left = STEP * 0.5
	var shaded: bool = herald._tricks.is_shaded(Vector2.ZERO)
	herald._tricks._update_flash(STEP)
	_check((int(_ship.get(&"damage_taken")) == 0) == shaded, "herald: the shade does not match the damage")
	var rock: Vector3 = AsteroidField.rocks_near(Vector2.ZERO, 900.0)[0]
	var center := Vector2(rock.x, rock.y)
	_check(herald._tricks.is_shaded(center + herald.global_position.direction_to(center) * 60.0), "herald: no shade behind a rock")
	AsteroidField.active_fields.back().clear()
	_ship.set(&"damage_taken", 0)
	herald._tricks.flash_left = STEP * 0.5
	herald._tricks._update_flash(STEP)
	_check(int(_ship.get(&"damage_taken")) > 0, "herald: the flash does not burn")


func _veil() -> void:
	var umbra: Enemy = _spawn(&"umbra", Vector2(300, 0))
	await _frames(3)
	_check(_veils() == 1, "umbra: no darkness")
	umbra.take_damage(9999.0)
	await create_timer(1.0).timeout
	await _frames(3)
	_check(_veils() == 0, "umbra: the darkness outlives it")


func _duel() -> void:
	var duelist: Enemy = _spawn(&"duelist", Vector2(650, 0))
	await _until(func() -> bool: return duelist.global_position.length() < 300.0, 60)
	_check(duelist.global_position.length() < 300.0, "duelist: does not appear near the ship")
	_check(int(_ship.get(&"damage_taken")) == 0, "duelist: hurts without warning")


func _echo() -> void:
	var relay: Enemy = _spawn(&"repeater", Vector2(500, 0))
	var echo: Enemy = _spawn(&"echo", Vector2(200, 200))
	echo.take_damage(9999.0)
	_check(EnemyTricks.fallen.size() == 1, "repeater: does not hold the fallen ship")
	await _frames(60)
	_check(_spawner.get_active_enemies().size() == 1, "echo: returns too early")
	await _frames(130)
	var back: Array[Enemy] = _spawner.get_active_enemies().filter(func(e: Enemy) -> bool: return e != relay)
	_check(back.size() == 1 and back[0].data.id == &"echo" and back[0]._tricks.is_echo, "echo: does not return")
	if back.is_empty():
		return
	_check(back[0].health < back[0].max_health, "echo: returns with full health")
	var rewards: Array[bool] = []
	back[0].died.connect(func(_e: Enemy, by_player: bool) -> void: rewards.append(by_player), CONNECT_ONE_SHOT)
	back[0].take_damage(9999.0)
	_check(rewards.size() == 1 and not rewards[0], "echo: pays twice")


func _echo_ends() -> void:
	var relay: Enemy = _spawn(&"repeater", Vector2(500, 0))
	_spawn(&"echo", Vector2(200, 200)).take_damage(9999.0)
	relay.take_damage(9999.0)
	_check(EnemyTricks.fallen.is_empty(), "repeater: its death does not free the fallen")
	_spawn(&"echo", Vector2(200, 200)).take_damage(9999.0)
	await _frames(200)
	_check(_spawner.get_active_enemies().is_empty(), "echo: returns without a relay")


func _hops() -> void:
	var glitcher: Enemy = _spawn(&"glitcher", Vector2(400, 0))
	var warned: bool = false
	for i: int in 120:
		var before: Vector2 = glitcher.global_position
		var shown: Vector2 = glitcher._tricks.hop_to if glitcher._tricks.is_hop_marked else Vector2.INF
		await physics_frame
		if glitcher.global_position != before and before.distance_to(glitcher.global_position) > 20.0:
			warned = glitcher.global_position.distance_to(shown) < 1.0
			_check(warned, "glitcher: hops without the outline")
	_check(warned, "glitcher: never hops")


func _mirror() -> void:
	var mirror: Enemy = _spawn(&"mirror_feed", Vector2(300, 0))
	_ship.global_position = Vector2(-400, 150)
	await _frames(120)
	_check(mirror.global_position.distance_to(Vector2(400, -150)) < 15.0, "mirror feed: at %s" % mirror.global_position)
	_check(_spawner.get_projectile_count() == 0, "mirror feed: shoots on its own")
	_ship.emit_signal(&"shot_fired")
	_ship.emit_signal(&"shot_fired")
	_check(_spawner.get_projectile_count() == 1, "mirror feed: %d bullets" % _spawner.get_projectile_count())
	mirror.take_damage(9999.0)
	_check(not _ship.is_connected(&"shot_fired", mirror._tricks._on_target_shot), "mirror feed: still listens after dying")


func _bullets() -> Array[EnemyProjectile]:
	var bullets: Array[EnemyProjectile] = []
	for child: Node in _spawner.get_projectile_pool().get_children():
		if child is EnemyProjectile and (child as EnemyProjectile).is_active:
			bullets.append(child)
	return bullets


func _rocks_near() -> int:
	return AsteroidField.rocks_near(Vector2.ZERO, 3000.0).size()


func _veils() -> int:
	return _spawner.get_children().filter(func(c: Node) -> bool: return c is EnemyVeil).size()


func _spawn(id: StringName, at: Vector2) -> Enemy:
	return _spawner._spawn_enemy(load("res://data/enemies/%s.tres" % id), at)



func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _until(condition: Callable, max_frames: int) -> bool:
	for i: int in max_frames:
		if condition.call():
			return true
		await physics_frame
	return bool(condition.call())


func _theme_has(theme_id: StringName, enemy_id: StringName) -> bool:
	for squad: Resource in ThemeCatalog.get_theme(theme_id).squads:
		for member: SquadMember in (squad as SquadData).members:
			if member.enemy.id == enemy_id:
				return true
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		printerr("FAIL: ", message)
