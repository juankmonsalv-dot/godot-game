class_name CrystalField
extends Node2D
## Crystals that float through the arena during "Recolección". They drift in
## from random points, glow for a while and fade away; the ship takes one by
## flying over it. Special orbs (Kind) are worth more, run away, blow up or take one back;
## what they do beyond the count is up to the event (orb_taken). Like ScrapField, every crystal lives in packed arrays and
## this one node draws them all: spawning never creates nodes.

signal collected(total: int)
## One orb picked up, before `collected`: the event applies what its kind does.
signal orb_taken(kind: Kind, at: Vector2)

enum Kind { CRYSTAL, GOLD, CLUSTER, SWIFT, VOLATILE, CORRUPT }

const IDS: Dictionary = {
	Kind.CRYSTAL: &"crystal", Kind.GOLD: &"gold", Kind.CLUSTER: &"cluster",
	Kind.SWIFT: &"swift", Kind.VOLATILE: &"volatile", Kind.CORRUPT: &"corrupt",
}
## What each orb adds to the total (never below zero).
const VALUES: Dictionary = {
	Kind.CRYSTAL: 1, Kind.GOLD: 1, Kind.CLUSTER: 3, Kind.SWIFT: 2, Kind.VOLATILE: 1, Kind.CORRUPT: -1,
}
## How often each one appears.
const WEIGHTS: Dictionary = {
	Kind.CRYSTAL: 50, Kind.GOLD: 12, Kind.CLUSTER: 8, Kind.SWIFT: 10, Kind.VOLATILE: 10, Kind.CORRUPT: 10,
}
## The swift orb's sprite looks up and to the right.
const SWIFT_ANGLE: float = PI * 0.25

const BLINK_TIME: float = 2.0
const GLOWS: Dictionary = {
	Kind.CRYSTAL: Color(0.55, 0.85, 1.0), Kind.GOLD: Color(1.0, 0.8, 0.3), Kind.CLUSTER: Color(0.4, 0.95, 1.0),
	Kind.SWIFT: Color(0.45, 1.0, 0.6), Kind.VOLATILE: Color(1.0, 0.55, 0.2), Kind.CORRUPT: Color(0.8, 0.2, 0.5),
}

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

@export_group("Special orbs")
@export var gold_lifetime: float = 6.0
## A cluster appears at least this far from the ship.
@export var cluster_min_distance: float = 560.0
## The swift orb runs from a ship this close, at this speed.
@export var swift_sight: float = 340.0
@export var swift_speed: float = 215.0
## Corrupt orbs at once; they do not count towards max_alive.
@export var max_corrupt: int = 2

var total_collected: int = 0
var is_running: bool = false

var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()
var _ages := PackedFloat32Array()
var _kinds := PackedByteArray()
var _spawn_left: float = 0.0
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	_kinds.clear()
	queue_redraw()


func get_count() -> int:
	return _positions.size()


## Global positions of the crystals in play (tests, indicators).
func get_positions() -> PackedVector2Array:
	return _positions


## Adds one crystal at `at` (global). Used by spawning and tests.
func spawn_at(at: Vector2, kind: Kind = Kind.CRYSTAL) -> void:
	_kinds.append(kind)
	_positions.append(at)
	_velocities.append(Vector2.from_angle(_rng.randf() * TAU) * drift_speed * _rng.randf_range(0.5, 1.0))
	_ages.append(0.0)


func _process(delta: float) -> void:
	_time += delta
	_spawn_left -= delta
	var corrupt: int = _kinds.count(Kind.CORRUPT)
	if _spawn_left <= 0.0 and _positions.size() - corrupt < max_alive:
		_spawn_left = spawn_interval
		var kind: Kind = _roll_kind(corrupt < max_corrupt)
		spawn_at(_pick_spawn_point(cluster_min_distance if kind == Kind.CLUSTER else min_spawn_distance), kind)
	var has_target: bool = is_instance_valid(target) and target.is_visible_in_tree()
	var target_position: Vector2 = target.global_position if has_target else Vector2.ZERO
	var radius_squared: float = pickup_radius * pickup_radius
	var taken_kinds := PackedByteArray()
	var taken_at := PackedVector2Array()
	var i: int = 0
	while i < _positions.size():
		var age: float = _ages[i] + delta
		var kind: Kind = _kinds[i] as Kind
		if kind == Kind.SWIFT:
			_velocities[i] = _flee(_positions[i], _velocities[i], target_position, has_target, delta)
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
			taken_kinds.append(kind)
			taken_at.append(position_i)
			_remove(i)
			continue
		if age >= _get_lifetime(kind):
			_remove(i)
			continue
		_positions[i] = position_i
		_ages[i] = age
		i += 1
	for n: int in taken_kinds.size():
		var taken: Kind = taken_kinds[n] as Kind
		total_collected = maxi(0, total_collected + int(VALUES[taken]))
		orb_taken.emit(taken, taken_at[n])
	if not taken_kinds.is_empty():
		collected.emit(total_collected)
	queue_redraw()


func _get_lifetime(kind: Kind) -> float:
	return gold_lifetime if kind == Kind.GOLD else lifetime


func _roll_kind(allow_corrupt: bool) -> Kind:
	var total: int = 0
	for kind: Kind in WEIGHTS:
		if allow_corrupt or kind != Kind.CORRUPT:
			total += int(WEIGHTS[kind])
	var roll: int = _rng.randi_range(1, total)
	for kind: Kind in WEIGHTS:
		if allow_corrupt or kind != Kind.CORRUPT:
			roll -= int(WEIGHTS[kind])
			if roll <= 0:
				return kind
	return Kind.CRYSTAL


## The swift orb turns away from a ship in sight; otherwise it calms down.
func _flee(at: Vector2, velocity: Vector2, from: Vector2, has_target: bool, delta: float) -> Vector2:
	var wanted: Vector2 = velocity.limit_length(drift_speed)
	if has_target and at.distance_to(from) < swift_sight:
		wanted = from.direction_to(at) * swift_speed
	return velocity.lerp(wanted, minf(1.0, delta * 4.0))


func _pick_spawn_point(nearest: float) -> Vector2:
	var area: Rect2 = bounds if bounds.has_area() else Rect2(-800.0, -800.0, 1600.0, 1600.0)
	var center: Vector2 = target.global_position if is_instance_valid(target) else area.get_center()
	var point: Vector2 = area.get_center()
	for attempt: int in 8:
		var offset: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(nearest, max_spawn_distance)
		point = (center + offset).clamp(area.position, area.end)
		if point.distance_to(center) >= nearest:
			break
	return point


func _remove(index: int) -> void:
	var last: int = _positions.size() - 1
	_positions[index] = _positions[last]
	_velocities[index] = _velocities[last]
	_ages[index] = _ages[last]
	_kinds[index] = _kinds[last]
	_positions.resize(last)
	_velocities.resize(last)
	_ages.resize(last)
	_kinds.resize(last)


func _draw() -> void:
	for i: int in _positions.size():
		var kind: Kind = _kinds[i] as Kind
		var alpha: float = 1.0
		var left: float = _get_lifetime(kind) - _ages[i]
		if left < BLINK_TIME and fmod(left, 0.3) < 0.12:
			alpha = 0.3
		var p: Vector2 = to_local(_positions[i])
		var beat: float = 1.0 + 0.08 * sin(_time * 5.0 + float(i))
		var angle: float = 0.0
		if kind == Kind.SWIFT:
			angle = _velocities[i].angle() + SWIFT_ANGLE
		draw_circle(p, 24.0 * beat, Color(GLOWS[kind], 0.06 * alpha))
		draw_circle(p, 17.0 * beat, Color(GLOWS[kind], 0.12 * alpha))
		PropSprites.get_art("orbs", IDS[kind]).draw_at(self, p, angle, Color(1.0, 1.0, 1.0, alpha), Vector2.ONE * beat)
