class_name SynergyArea
extends Node2D
## Base of the big effects born from a bullet synergy (supernova, pulsar, fire
## tornado, storm, meteor). It keeps its own copy of the bullet's stats, lives
## for `lifetime` seconds and hurts enemies through ProjectileStats.deal_hit,
## so criticals and item effects work. Each kind has a cap and a pause between
## two of them (BulletSynergies), so a fast ship cannot flood the arena.

## kind -> how many are alive, and kind -> when the last one was born (physics frame).
static var _alive: Dictionary = {}
static var _born: Dictionary = {}

var stats: ProjectileStats
var age: float = 0.0
var lifetime: float = 1.0
var _kind: StringName
## Enemy instance id -> age at which it can be hurt again.
var _hurt_at: Dictionary = {}


## Adds `area` under `parent`, or frees it and returns false when `kind` is
## full or one was just born.
static func launch(area: SynergyArea, kind: StringName, parent: Node, at: Vector2,
		source_stats: ProjectileStats, cap: int, pause: float) -> bool:
	var now: int = Engine.get_physics_frames()
	if parent == null or get_count(kind) >= cap or now - int(_born.get(kind, -100000)) < int(pause * Engine.physics_ticks_per_second):
		area.free()
		return false
	_born[kind] = now
	_alive[kind] = get_count(kind) + 1
	area._kind = kind
	area.stats = source_stats.copy()
	area.position = at
	area.z_index = 4
	# Deferred: bullets hit in the middle of a physics query.
	parent.add_child.call_deferred(area)
	return true


static func get_count(kind: StringName) -> int:
	return _alive.get(kind, 0)


## Nearest enemy to `at` within `reach`, or null.
static func nearest(from: Node2D, at: Vector2, reach: float) -> Node2D:
	var best: Node2D = null
	var best_distance: float = INF
	for target: Node2D in BulletArea.in_circle(from, at, reach):
		var distance: float = at.distance_squared_to(target.global_position)
		if distance < best_distance:
			best_distance = distance
			best = target
	return best


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _kind != &"":
		_alive[_kind] = get_count(_kind) - 1


func _physics_process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		_finish()
		queue_free()
		return
	_step(delta)
	queue_redraw()


## Every frame while it lives.
func _step(_delta: float) -> void:
	pass


## Once, at the end of its life.
func _finish() -> void:
	pass


## 0 when born, 1 at the end.
func get_life() -> float:
	return clampf(age / lifetime, 0.0, 1.0)


## Hurts each target for `ratio` of the bullet's damage, at most once every
## `tick` seconds per enemy.
func _hurt(targets: Array[Node2D], ratio: float, tick: float) -> void:
	for target: Node2D in targets:
		var id: int = target.get_instance_id()
		if float(_hurt_at.get(id, 0.0)) > age:
			continue
		_hurt_at[id] = age + tick
		stats.deal_hit(target, target.global_position, ratio)
