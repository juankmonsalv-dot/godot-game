class_name MeteorShower
extends FloorEvent
## Hazard: rocks cross the arena from one side to the other during the whole
## floor. They come from one direction (shown on the HUD) with some spread,
## aimed around the ship. Big rocks split into medium ones when shot, medium
## into small; broken rocks drop a little scrap. Rocks only hurt the ship.
## Pooled: every rock node is created once and reused.

## Seconds between rocks at the start and at the end of the ramp.
@export var spawn_interval_start: float = 1.1
@export var spawn_interval_end: float = 0.55
## Seconds to go from the start interval to the end one.
@export var ramp_time: float = 45.0
@export var speed_min: float = 170.0
@export var speed_max: float = 300.0
## Chance of a big rock (else medium 40 %, small the rest).
@export_range(0.0, 1.0) var big_chance: float = 0.3
@export_range(0.0, 1.0) var medium_chance: float = 0.4
## Degrees each rock may deviate from the shower direction.
@export var spread_degrees: float = 14.0
## Pieces a rock splits into.
@export var split_count: int = 2
@export var max_rocks: int = 48
## Scrap dropped by a broken medium / big rock.
@export var scrap_per_break: int = 1

## Where the rocks travel to (unit vector).
var direction: Vector2 = Vector2.RIGHT

var _pool: Array[Meteor] = []
var _active: int = 0
var _spawn_left: float = 0.0
var _bounds: Rect2 = Rect2()


func _on_event_start() -> void:
	_bounds = context.arena_bounds
	var sector: int = context.rng.randi() % 8
	direction = Vector2.from_angle(float(sector) * TAU / 8.0)
	# The rocks come FROM the opposite side.
	var from_sector: int = (sector + 4) % 8
	set_status("Meteoros desde %s" % _compass_name(from_sector))
	for i: int in max_rocks:
		_pool.append(_create_meteor())
	_spawn_left = 0.5


func get_active_count() -> int:
	return _active


func _on_event_process(delta: float) -> void:
	_spawn_left -= delta
	if _spawn_left > 0.0:
		return
	var ramp: float = clampf(elapsed / maxf(ramp_time, 0.01), 0.0, 1.0)
	_spawn_left = lerpf(spawn_interval_start, spawn_interval_end, ramp)
	var roll: float = context.rng.randf()
	var size: int = 2 if roll < big_chance else (1 if roll < big_chance + medium_chance else 0)
	spawn_rock(size)


## A rock entering from the upwind edge of the arena, aimed near the ship.
func spawn_rock(size: int) -> Meteor:
	var focus: Vector2 = _bounds.get_center()
	if context.player != null and is_instance_valid(context.player):
		focus = context.player.global_position
	var side: Vector2 = direction.orthogonal()
	var lateral: float = context.rng.randf_range(-0.6, 0.6) * context.screen_size.x
	var travel: Vector2 = direction.rotated(deg_to_rad(context.rng.randf_range(-spread_degrees, spread_degrees)))
	# Walk back from the focus point until outside the arena.
	var through: Vector2 = (focus + side * lateral).clamp(_bounds.position, _bounds.end)
	var back: float = _distance_to_exit(through, -travel) + Meteor.SIZE_RADIUS[2] + 8.0
	return _launch(size, through - travel * back, travel * context.rng.randf_range(speed_min, speed_max))


func _launch(size: int, start: Vector2, velocity: Vector2) -> Meteor:
	if _pool.is_empty():
		return null
	var rock: Meteor = _pool.pop_back()
	rock.bounds = _bounds
	rock.activate(size, start, velocity, context.rng)
	_active += 1
	return rock


func _on_rock_shattered(rock: Meteor) -> void:
	_active -= 1
	_pool.append(rock)
	if rock.size_class > 0:
		if context.scrap_field != null and scrap_per_break > 0:
			context.scrap_field.drop(rock.global_position, scrap_per_break)
		# Deferred: bullets break rocks during physics queries.
		_split.call_deferred(rock.size_class - 1, rock.global_position, rock.velocity)


func _split(size: int, center: Vector2, velocity: Vector2) -> void:
	if not is_running:
		return
	var speed: float = velocity.length() * 1.15
	for i: int in split_count:
		var t: float = (float(i) - float(split_count - 1) * 0.5)
		var heading: Vector2 = velocity.normalized().rotated(t * 0.7 + context.rng.randf_range(-0.15, 0.15))
		_launch(size, center + heading * Meteor.SIZE_RADIUS[size], heading * speed)


func _on_rock_left(rock: Meteor) -> void:
	_active -= 1
	_pool.append(rock)


func _create_meteor() -> Meteor:
	var rock := Meteor.new()
	rock.shattered.connect(_on_rock_shattered)
	rock.left_play.connect(_on_rock_left)
	add_child(rock)
	return rock


## Distance from `point` along `heading` to the edge of the arena.
func _distance_to_exit(point: Vector2, heading: Vector2) -> float:
	var best: float = INF
	if heading.x > 0.001:
		best = minf(best, (_bounds.end.x - point.x) / heading.x)
	elif heading.x < -0.001:
		best = minf(best, (_bounds.position.x - point.x) / heading.x)
	if heading.y > 0.001:
		best = minf(best, (_bounds.end.y - point.y) / heading.y)
	elif heading.y < -0.001:
		best = minf(best, (_bounds.position.y - point.y) / heading.y)
	return maxf(0.0, best) if best != INF else 0.0


static func _compass_name(sector: int) -> String:
	# Sector 0 = +x (east) in Godot; 2 = +y (south on screen).
	match sector:
		0: return "el este"
		1: return "el sureste"
		2: return "el sur"
		3: return "el suroeste"
		4: return "el oeste"
		5: return "el noroeste"
		6: return "el norte"
		_: return "el noreste"
