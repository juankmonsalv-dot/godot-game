class_name BossHazards
extends Node2D
## What boss attacks leave on the ground: blasts and beams that go off after a
## warning, and burning pools. Positions are global. The boss owns one, clears it when
## it falls and decides how the target is hurt (Boss.hurt_target).

const POOL_FADE: float = 0.5
const POOL_BLOBS: int = 5
## Seconds a beam stays lit after it fires (it only hurts when it fires).
const BEAM_FLASH: float = 0.28

var _boss: Boss
## {center, radius, left, damage, color, done: Callable}
var _blasts: Array[Dictionary] = []
## {center, radius, left, damage, color, seed}
var _pools: Array[Dictionary] = []
## {from, to, width, left, damage, color, fired}
var _beams: Array[Dictionary] = []


func setup(boss: Boss) -> void:
	_boss = boss


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = -1  # Under the boss, the ships and the bullets.
	set_physics_process(false)


## Shows a ring for `delay` seconds, then hurts whoever is inside and calls
## `done(center)` (extra bullets, a pool...).
func add_blast(center: Vector2, radius: float, delay: float, damage: int, color: Color, done: Callable = Callable()) -> void:
	_blasts.append({center = center, radius = radius, left = delay, damage = damage, color = color, done = done})
	_boss.get_telegraph().warn_circle(center, radius, delay, color)
	set_physics_process(true)


## A pool that burns the ship while it is inside.
func add_pool(center: Vector2, radius: float, seconds: float, damage: int, color: Color) -> void:
	_pools.append({center = center, radius = radius, left = seconds, damage = damage, color = color, seed = randf() * TAU})
	set_physics_process(true)
	queue_redraw()


## Shows a lane for `delay` seconds, then a beam fires along it and hurts whoever
## is inside.
func add_beam(from: Vector2, to: Vector2, width: float, delay: float, damage: int, color: Color) -> void:
	_beams.append({from = from, to = to, width = width, left = delay, damage = damage, color = color, fired = false})
	_boss.get_telegraph().warn_line(from, to, width, delay, color)
	set_physics_process(true)


func get_beam_count() -> int:
	return _beams.size()


func get_pool_count() -> int:
	return _pools.size()


func get_blast_count() -> int:
	return _blasts.size()


func clear() -> void:
	_blasts.clear()
	_pools.clear()
	_beams.clear()
	set_physics_process(false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	for i: int in range(_blasts.size() - 1, -1, -1):
		if i >= _blasts.size():
			break  # That hit ended the fight and cleared everything.
		var blast: Dictionary = _blasts[i]
		blast.left -= delta
		if blast.left > 0.0:
			continue
		_blasts.remove_at(i)
		NeonFx.explosion(blast.center, blast.color, blast.radius * 0.6)
		_boss.hurt_target_near(blast.center, blast.radius, blast.damage)
		var done: Callable = blast.done
		if done.is_valid():
			done.call(blast.center)
	for i: int in range(_pools.size() - 1, -1, -1):
		if i >= _pools.size():
			break  # That hit ended the fight and cleared everything.
		var pool: Dictionary = _pools[i]
		pool.left -= delta
		if pool.left <= 0.0:
			_pools.remove_at(i)
		elif pool.left > POOL_FADE:
			_boss.hurt_target_near(pool.center, pool.radius, pool.damage)
	for i: int in range(_beams.size() - 1, -1, -1):
		if i >= _beams.size():
			break  # That hit ended the fight and cleared everything.
		var beam: Dictionary = _beams[i]
		beam.left -= delta
		if beam.left > 0.0:
			continue
		if not beam.fired:
			beam.fired = true
			beam.left = BEAM_FLASH
			Sfx.play_at(&"enemy_beam", beam.from)
			_hurt_on_beam(beam)
		else:
			_beams.remove_at(i)
	if _blasts.is_empty() and _pools.is_empty() and _beams.is_empty():
		set_physics_process(false)
	queue_redraw()


func _hurt_on_beam(beam: Dictionary) -> void:
	var target: Node2D = _boss.get_target()
	if target == null:
		return
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(target.global_position, beam.from, beam.to)
	_boss.hurt_target_near(closest, beam.width * 0.5, beam.damage)


func _draw() -> void:
	for beam: Dictionary in _beams:
		if beam.fired:
			var fade: float = clampf(beam.left / BEAM_FLASH, 0.0, 1.0)
			var glow: Color = beam.color
			draw_line(beam.from, beam.to, Color(glow, 0.45 * fade), beam.width)
			draw_line(beam.from, beam.to, Color(glow.lerp(Color.WHITE, 0.7), fade), beam.width * 0.45 * fade)
	for pool: Dictionary in _pools:
		var alpha: float = clampf(pool.left / POOL_FADE, 0.0, 1.0)
		var color: Color = pool.color
		var radius: float = pool.radius
		for i: int in POOL_BLOBS:
			var angle: float = pool.seed + TAU * float(i) / float(POOL_BLOBS)
			draw_circle(pool.center + Vector2.from_angle(angle) * radius * 0.45, radius * 0.55, Color(color.darkened(0.45), 0.85 * alpha))
		draw_circle(pool.center, radius * 0.78, Color(color, 0.9 * alpha))
		var boil: float = 0.42 + 0.06 * sin(pool.left * 9.0)
		draw_circle(pool.center, radius * boil, Color(color.lerp(Color(1.0, 0.95, 0.7), 0.75), alpha))
		draw_arc(pool.center, radius, 0.0, TAU, 32, Color(color, 0.6 * alpha), 2.0)
