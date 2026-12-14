class_name CrystalField
extends Node2D
## Crystals that float through the arena during "Recolección". They drift in
## from random points, glow for a while and fade away; the ship takes one by
## flying over it. Like ScrapField, every crystal lives in packed arrays and
## this one node draws them all: spawning never creates nodes.

signal collected(total: int)

const SIZE: float = 11.0
const BLINK_TIME: float = 2.0
const COLOR := Color(0.55, 0.85, 1.0)

## Who collects the crystals (the ship).
@export var target: Node2D
## Crystals appear inside this rect (global coordinates).
@export var bounds: Rect2 = Rect2(-1000.0, -1000.0, 2000.0, 2000.0)
## Seconds between new crystals while running.
@export var spawn_interval: float = 1.6
@export var max_alive: int = 6
@export var lifetime: float = 9.0
@export var drift_speed: float = 70.0
@export var pickup_radius: float = 40.0
## New crystals appear between these distances from the target, so they are
## close enough to chase but never on top of the ship.
@export var min_spawn_distance: float = 260.0
@export var max_spawn_distance: float = 750.0

var total_collected: int = 0
var is_running: bool = false

var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()
var _ages := PackedFloat32Array()
var _spawn_left: float = 0.0
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	set_process(false)


func start() -> void:
	clear()
	total_collected = 0
	is_running = true
	_spawn_left = 0.0
	set_process(true)


## Stops spawning and removes every crystal.
func stop() -> void:
	is_running = false
	clear()
	set_process(false)


func clear() -> void:
	_positions.clear()
	_velocities.clear()
	_ages.clear()
	queue_redraw()


func get_count() -> int:
	return _positions.size()


## Global positions of the crystals in play (tests, indicators).
func get_positions() -> PackedVector2Array:
	return _positions


## Adds one crystal at `at` (global). Used by spawning and tests.
func spawn_at(at: Vector2) -> void:
	_positions.append(at)
	_velocities.append(Vector2.from_angle(_rng.randf() * TAU) * drift_speed * _rng.randf_range(0.5, 1.0))
	_ages.append(0.0)


func _process(delta: float) -> void:
	_time += delta
	_spawn_left -= delta
	if _spawn_left <= 0.0 and _positions.size() < max_alive:
		_spawn_left = spawn_interval
		spawn_at(_pick_spawn_point())
	var has_target: bool = is_instance_valid(target) and target.is_visible_in_tree()
	var target_position: Vector2 = target.global_position if has_target else Vector2.ZERO
	var radius_squared: float = pickup_radius * pickup_radius
	var picked: int = 0
	var i: int = 0
	while i < _positions.size():
		var age: float = _ages[i] + delta
		var position_i: Vector2 = _positions[i] + _velocities[i] * delta
		if bounds.has_area() and not bounds.has_point(position_i):
			# Bounce off the arena edge so crystals stay reachable.
			var velocity: Vector2 = _velocities[i]
			if position_i.x < bounds.position.x or position_i.x > bounds.end.x:
				velocity.x = -velocity.x
			if position_i.y < bounds.position.y or position_i.y > bounds.end.y:
				velocity.y = -velocity.y
			_velocities[i] = velocity
			position_i = position_i.clamp(bounds.position, bounds.end)
		if has_target and position_i.distance_squared_to(target_position) <= radius_squared:
			picked += 1
			_remove(i)
			continue
		if age >= lifetime:
			_remove(i)
			continue
		_positions[i] = position_i
		_ages[i] = age
		i += 1
	if picked > 0:
		total_collected += picked
		collected.emit(total_collected)
	queue_redraw()


func _pick_spawn_point() -> Vector2:
	var area: Rect2 = bounds if bounds.has_area() else Rect2(-800.0, -800.0, 1600.0, 1600.0)
	var center: Vector2 = target.global_position if is_instance_valid(target) else area.get_center()
	var point: Vector2 = area.get_center()
	for attempt: int in 8:
		var offset: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(min_spawn_distance, max_spawn_distance)
		point = (center + offset).clamp(area.position, area.end)
		if point.distance_to(center) >= min_spawn_distance:
			break
	return point


func _remove(index: int) -> void:
	var last: int = _positions.size() - 1
	_positions[index] = _positions[last]
	_velocities[index] = _velocities[last]
	_ages[index] = _ages[last]
	_positions.resize(last)
	_velocities.resize(last)
	_ages.resize(last)


func _draw() -> void:
	for i: int in _positions.size():
		var color: Color = COLOR
		var left: float = lifetime - _ages[i]
		if left < BLINK_TIME and fmod(left, 0.3) < 0.12:
			color.a = 0.3
		var p: Vector2 = to_local(_positions[i])
		var s: float = SIZE * (1.0 + 0.12 * sin(_time * 5.0 + float(i)))
		var glow: Color = color
		glow.a *= 0.2
		draw_circle(p, s * 2.2, glow)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 1.5), p + Vector2(s, 0), p + Vector2(0, s * 1.5), p + Vector2(-s, 0)]), color)
