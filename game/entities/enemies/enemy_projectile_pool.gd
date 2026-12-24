class_name EnemyProjectilePool
extends Node2D
## Creates enemy bullets once and reuses them, so shooting never allocates
## nodes during play. The WaveSpawner owns one and hands it to every enemy.

## Every pool joins this group, so cards can reach enemy bullets without a spawner reference.
const GROUP: StringName = &"enemy_projectile_pools"
const PROJECTILE_SCENE: PackedScene = preload("res://entities/enemies/enemy_projectile.tscn")

## Bullets created up front so the first volley does not stutter.
@export var prewarm_count: int = 48

var active_count: int = 0
## Every bullet flies this much faster (items can slow them, e.g. 0.8).
var speed_factor: float = 1.0
## Above 0 nobody can fire (Eclipse total). Whoever raises it lowers it later.
var fire_locks: int = 0
## Chance (0-1) that a bullet falls apart halfway (Ruido blanco).
var fizzle_chance: float = 0.0
## When true, fire() remembers where the last RECENT_SHOT_SLOTS shots came
## from (the ion storm lights up enemies as they shoot). Off by default.
var track_recent_shots: bool = false:
	set(value):
		track_recent_shots = value
		recent_shots.resize(RECENT_SHOT_SLOTS)
		recent_shots.fill(Vector3(0.0, 0.0, -1000.0))
## Recent shot origins: x, y and the time it was fired (seconds, see
## Time.get_ticks_msec). Only filled while track_recent_shots is on.
var recent_shots: PackedVector3Array = PackedVector3Array()

const RECENT_SHOT_SLOTS: int = 16
## Seconds a bullet that falls apart flies before that.
const FIZZLE_MIN: float = 0.25
const FIZZLE_MAX: float = 0.6

var _recent_index: int = 0

var _free: Array[EnemyProjectile] = []


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in prewarm_count:
		_free.append(_create())


## Makes sure at least `count` bullets exist, so a dense pattern (a boss)
## never creates nodes mid-fight.
func reserve(count: int) -> void:
	while _free.size() + active_count < count:
		_free.append(_create())


## `pierces_rocks`: flies through rocks and walls, only the ship stops it (lancers).
## `source`: id of who fires it (HitSource), for the end-of-run report.
## Returns the bullet, to give it an EnemyShotBehavior; null if nothing was fired.
func fire(start_position: Vector2, direction: Vector2, speed: float, damage: int, lifetime: float, color: Color,
		pierces_rocks: bool = false, source: StringName = &"") -> EnemyProjectile:
	if fire_locks > 0:
		return null
	var projectile: EnemyProjectile = _free.pop_back() if not _free.is_empty() else _create()
	active_count += 1
	if track_recent_shots:
		recent_shots[_recent_index] = Vector3(start_position.x, start_position.y, Time.get_ticks_msec() * 0.001)
		_recent_index = (_recent_index + 1) % RECENT_SHOT_SLOTS
	projectile.launch(start_position, direction, speed * speed_factor, damage, lifetime, color, pierces_rocks, source)
	if fizzle_chance > 0.0 and randf() < fizzle_chance:
		projectile.fizzle_after(minf(lifetime * 0.5, randf_range(FIZZLE_MIN, FIZZLE_MAX)))
	return projectile


## Removes every bullet in flight (end of a wave, game over).
func clear() -> void:
	for child: Node in get_children():
		var projectile: EnemyProjectile = child as EnemyProjectile
		if projectile != null:
			projectile.expire()


## Removes the bullets in flight within `radius` of `center` (global).
## Returns how many were removed. Items use it (Onda de rechazo).
func clear_in_radius(center: Vector2, radius: float) -> int:
	var radius_squared: float = radius * radius
	var removed: int = 0
	for child: Node in get_children():
		var projectile: EnemyProjectile = child as EnemyProjectile
		if projectile != null and projectile.is_active \
				and projectile.global_position.distance_squared_to(center) <= radius_squared:
			projectile.expire()
			removed += 1
	return removed


## Bullets in flight within `radius` of `center` (global).
func count_in_radius(center: Vector2, radius: float) -> int:
	var count: int = 0
	for child: Node in get_children():
		var projectile: EnemyProjectile = child as EnemyProjectile
		if projectile != null and projectile.is_active \
				and projectile.global_position.distance_squared_to(center) <= radius * radius:
			count += 1
	return count


## Pushes the bullets in flight within `radius` of `center` (global) straight
## away from it, at their speed times `speed_scale`. With `push` false they
## keep their direction and are only slowed. Returns how many changed.
func repel_in_radius(center: Vector2, radius: float, speed_scale: float, push: bool = true) -> int:
	var radius_squared: float = radius * radius
	var moved: int = 0
	for child: Node in get_children():
		var projectile: EnemyProjectile = child as EnemyProjectile
		if projectile != null and projectile.is_active \
				and projectile.global_position.distance_squared_to(center) <= radius_squared:
			if push:
				projectile.repel(center, speed_scale)
			else:
				projectile.slow(speed_scale)
			moved += 1
	return moved


## The bullets within `radius` of `center` fly at `factor` of their speed this
## physics frame; call it every frame. They speed up again when they leave.
func drag_in_radius(center: Vector2, radius: float, factor: float) -> void:
	var radius_squared: float = radius * radius
	for child: Node in get_children():
		var projectile: EnemyProjectile = child as EnemyProjectile
		if projectile != null and projectile.is_active \
				and projectile.global_position.distance_squared_to(center) <= radius_squared:
			projectile.drag = minf(projectile.drag, factor)


func _create() -> EnemyProjectile:
	var projectile: EnemyProjectile = PROJECTILE_SCENE.instantiate() as EnemyProjectile
	add_child(projectile)
	projectile.expired.connect(_on_expired)
	return projectile


func _on_expired(projectile: EnemyProjectile) -> void:
	active_count -= 1
	_free.append(projectile)
