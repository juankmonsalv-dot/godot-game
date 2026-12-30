extends FieldEvent
## "Robo del núcleo": the wave fights the ship as always, but small raids of
## marked thieves hook the core and drag it to the nearest wall. Destroy them
## and it stays where they left it. If it leaves the arena the event fails (no
## bonus) and the floor goes on. Clearing the wave with the core inside wins.

## Angle between two thieves around the core, so they never overlap.
const SPREAD: float = 0.7

## Seconds before the first raid.
@export var first_raid: float = 6.0
## Seconds of calm after the last thief of a raid falls.
@export var raid_pause: float = 12.0
@export var thieves_per_raid: int = 2
## One more thief every this many floors.
@export var floors_per_extra_thief: int = 10
@export var max_thieves: int = 3
@export var base_health: int = 100
@export var health_per_floor: float = 20.0
## Pull speed with one thief, and what each other one adds.
@export var drag_speed: float = 45.0
@export var drag_speed_per_extra: float = 25.0
## Thieves come in from the wall, at least this far from the core.
@export var min_entry_distance: float = 700.0

var core: DefenseCore
var thieves: Array[CoreThief] = []
var raid_left: float = 0.0
var raids: int = 0


func _on_event_start() -> void:
	core = DefenseCore.new()
	core.name = &"Core"
	add_child(core)
	core.global_position = context.arena_bounds.get_center() if context.arena_bounds.has_area() else Vector2.ZERO
	point_at(core, "Núcleo", DefenseCore.COLOR)
	raid_left = first_raid
	_update_status()


func _judge() -> bool:
	return is_instance_valid(core)


func _on_event_process(delta: float) -> void:
	if thieves.is_empty():
		raid_left -= delta
		if raid_left <= 0.0:
			start_raid()
	else:
		_drag(delta)
	if is_running:
		_update_status()


func start_raid() -> void:
	raids += 1
	@warning_ignore("integer_division")
	var count: int = mini(max_thieves, thieves_per_raid + context.floor_number / floors_per_extra_thief)
	var entry: Vector2 = _pick_entry()
	var from_core: float = core.global_position.angle_to_point(entry)
	var side: Vector2 = Vector2.from_angle(from_core).orthogonal()
	for i: int in count:
		var thief := CoreThief.new()
		thief.core = core
		thief.max_health = base_health + roundi(health_per_floor * context.floor_number)
		var lane: float = float(i) - float(count - 1) * 0.5
		thief.tow_angle = from_core + lane * SPREAD
		thief.position = to_local(entry + side * lane * 80.0)
		add_child(thief)
		thief.destroyed.connect(_on_thief_destroyed)
		thief.hooked.connect(_on_thief_hooked)
		thieves.append(thief)
		point_at(thief, "Ladrón", CoreThief.COLOR)
	play_sound(&"event_alarm", entry)


## Thieves pulling right now.
func get_pullers() -> Array[CoreThief]:
	var pullers: Array[CoreThief] = []
	for thief: CoreThief in thieves:
		if thief.state == CoreThief.State.PULLING:
			pullers.append(thief)
	return pullers


func get_drag_speed(pullers: int) -> float:
	return 0.0 if pullers <= 0 else drag_speed + drag_speed_per_extra * float(pullers - 1)


func _drag(delta: float) -> void:
	var pullers: Array[CoreThief] = get_pullers()
	if pullers.is_empty():
		return
	core.global_position = core.global_position.move_toward(core.exit_point, get_drag_speed(pullers.size()) * delta)
	if core.global_position.is_equal_approx(core.exit_point):
		_lose_core()


func _on_thief_hooked(thief: CoreThief) -> void:
	if not core.is_dragged:
		core.exit_point = _nearest_exit(core.global_position)
		core.is_dragged = true
	_fan_out()
	play_sound(&"event_alarm", thief.global_position)


## The pullers spread out on the side of the exit.
func _fan_out() -> void:
	var pullers: Array[CoreThief] = get_pullers()
	var heading: float = core.global_position.angle_to_point(core.exit_point)
	for i: int in pullers.size():
		pullers[i].tow_angle = heading + (float(i) - float(pullers.size() - 1) * 0.5) * SPREAD


func _on_thief_destroyed(thief: EventTarget) -> void:
	thieves.erase(thief)
	stop_pointing_at(thief)
	NeonFx.explosion(thief.global_position, CoreThief.COLOR, 24.0)
	play_sound(&"enemy_death", thief.global_position)
	thief.queue_free()
	if get_pullers().is_empty():
		core.is_dragged = false
	else:
		_fan_out()
	if thieves.is_empty():
		raid_left = raid_pause


func _lose_core() -> void:
	NeonFx.ring(core.global_position, DefenseCore.DANGER_COLOR, 120.0)
	core.queue_free()
	core = null
	set_status("Se llevaron el núcleo")
	finish(false)


func _on_event_stop() -> void:
	super()
	for thief: CoreThief in thieves:
		# Deferred: this may run inside a physics callback.
		thief.queue_free()
	thieves.clear()
	if is_instance_valid(core):
		core.is_dragged = false


## Closest point of the arena walls to `from`.
func _nearest_exit(from: Vector2) -> Vector2:
	var area: Rect2 = _get_area()
	var exits: Array[Vector2] = [Vector2(area.position.x, from.y), Vector2(area.end.x, from.y),
			Vector2(from.x, area.position.y), Vector2(from.x, area.end.y)]
	var best: Vector2 = exits[0]
	for point: Vector2 in exits:
		if from.distance_squared_to(point) < from.distance_squared_to(best):
			best = point
	return best


## Random point of the walls, far enough from the core to see the raid coming.
func _pick_entry() -> Vector2:
	var area: Rect2 = _get_area().grow(-40.0)
	var best: Vector2 = area.position
	for attempt: int in 12:
		var along := Vector2(context.rng.randf_range(area.position.x, area.end.x),
				context.rng.randf_range(area.position.y, area.end.y))
		var point: Vector2 = [Vector2(area.position.x, along.y), Vector2(area.end.x, along.y),
				Vector2(along.x, area.position.y), Vector2(along.x, area.end.y)][context.rng.randi_range(0, 3)]
		if point.distance_to(core.global_position) > best.distance_to(core.global_position) or attempt == 0:
			best = point
		if best.distance_to(core.global_position) >= min_entry_distance:
			break
	return best


func _get_area() -> Rect2:
	return context.arena_bounds if context.arena_bounds.has_area() else Rect2(-1200.0, -1200.0, 2400.0, 2400.0)


func _update_status() -> void:
	var text: String = "Núcleo a salvo"
	if core.is_dragged:
		var speed: float = get_drag_speed(get_pullers().size())
		text = "¡Se llevan el núcleo! Sale en %d s" % ceili(core.global_position.distance_to(core.exit_point) / maxf(1.0, speed))
	elif not thieves.is_empty():
		text = "¡Ladrones! Quedan %d" % thieves.size()
	if text != status_text:
		set_status(text)
