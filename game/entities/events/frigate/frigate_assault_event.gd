extends FieldEvent
## "Asalto a la fragata": a huge ship of the Order crosses the arena. Fly over
## it (it does not collide) and destroy its four cannons before it leaves.

const HULL: Texture2D = preload("res://assets/textures/events/frigate_hull.png")
const CANNON: Texture2D = preload("res://assets/textures/events/frigate_cannon.png")
const COLOR := Color(1.0, 0.83, 0.4)
const SHOT_COLOR := Color(1.0, 0.45, 0.3)
## Cannon mounts on the hull, in texels from its centre (the hull faces -x).
const MOUNTS: Array[Vector2] = [Vector2(-8.0, -110.0), Vector2(-8.0, 110.0), Vector2(114.0, -133.0), Vector2(114.0, 133.0)]
const HALF_LENGTH: float = 185.0
const FADE_TIME: float = 1.6

@export var speed: float = 75.0
@export var cannon_health: int = 260
@export var health_per_floor: float = 30.0
@export var fire_interval: float = 2.6
@export var shot_speed: float = 210.0
@export var scrap_burst: int = 14

var cannons: Array[EventTarget] = []
var destroyed_count: int = 0
var has_left: bool = false

var _ship: Node2D
var _direction: float = -1.0
var _fade: float = 0.0
var _cooldowns := PackedFloat32Array()


func _on_event_start() -> void:
	hold_floor()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	_ship = Node2D.new()
	_ship.name = &"Frigate"
	add_child(_ship)
	_direction = -1.0 if context.rng.randf() < 0.5 else 1.0
	var hull := Sprite2D.new()
	hull.texture = HULL
	hull.scale = Vector2.ONE * PixelArt.TEXEL
	hull.flip_h = _direction > 0.0
	_ship.add_child(hull)
	for i: int in MOUNTS.size():
		var cannon := EventTarget.new()
		cannon.texture = CANNON
		cannon.radius = 15.0
		cannon.bar_offset = -28.0
		cannon.max_health = cannon_health + roundi(health_per_floor * context.floor_number)
		cannon.position = MOUNTS[i] * PixelArt.TEXEL * Vector2(-_direction, 1.0)
		_ship.add_child(cannon)
		cannon.destroyed.connect(_on_cannon_destroyed)
		cannons.append(cannon)
		_cooldowns.append(1.2 + fire_interval * float(i) / float(MOUNTS.size()))
	var bounds: Rect2 = _bounds()
	var lane: float = clampf(ship_position().y + context.rng.randf_range(-140.0, 140.0), bounds.position.y + 160.0, bounds.end.y - 160.0)
	# It enters a screen away from the player, already inside when the arena is that big.
	var start: float = clampf(ship_position().x - _direction * 720.0, bounds.position.x - HALF_LENGTH, bounds.end.x + HALF_LENGTH)
	_ship.global_position = Vector2(start, lane)
	point_at(_ship, "Fragata", COLOR)
	_update_status()


func _judge() -> bool:
	return destroyed_count == cannons.size()


func _physics_process(delta: float) -> void:
	if not is_running or has_left:
		return
	_ship.position.x += _direction * speed * delta
	if destroyed_count == cannons.size():
		_fade += delta
		_ship.modulate.a = clampf(1.0 - _fade / FADE_TIME, 0.0, 1.0)
		if _fade >= FADE_TIME:
			has_left = true
			_ship.hide()
			release_floor()
		return
	_fire(delta)
	var bounds: Rect2 = _bounds()
	var stern: float = _ship.global_position.x - _direction * HALF_LENGTH
	if (_direction > 0.0 and stern > bounds.end.x) or (_direction < 0.0 and stern < bounds.position.x):
		has_left = true
		_ship.hide()
		for cannon: EventTarget in cannons:
			cannon.collision_layer = 0
		stop_pointing_at(_ship)
		set_status("La fragata escapó · Cañones %d/%d" % [destroyed_count, cannons.size()])
		release_floor()


func _fire(delta: float) -> void:
	var target: Vector2 = ship_position()
	var area: Rect2 = _bounds().grow(-10.0)
	for i: int in cannons.size():
		var cannon: EventTarget = cannons[i]
		if cannon.is_destroyed:
			continue
		cannon.global_rotation = lerp_angle(cannon.global_rotation, cannon.global_position.angle_to_point(target), 1.0 - exp(-5.0 * delta))
		cannon.queue_redraw()
		_cooldowns[i] -= delta
		# Outside the walls it cannot shoot (nor be reached).
		if _cooldowns[i] > 0.0 or not area.has_point(cannon.global_position) or context.spawner == null:
			continue
		_cooldowns[i] = fire_interval
		var aim: Vector2 = Vector2.from_angle(cannon.global_rotation)
		for side: float in [-4.0, 4.0]:
			context.spawner.get_projectile_pool().fire(cannon.global_position + aim * 20.0 + aim.orthogonal() * side,
					aim, shot_speed, Balance.HULL_UNIT, 5.0, SHOT_COLOR, false, HitSource.FRIGATE)
		play_sound(&"enemy_shot_turret", cannon.global_position)


func _on_cannon_destroyed(cannon: EventTarget) -> void:
	destroyed_count += 1
	NeonFx.explosion(cannon.global_position, COLOR, 30.0)
	play_sound(&"enemy_death_big", cannon.global_position)
	if destroyed_count < cannons.size():
		_update_status()
		return
	stop_pointing_at(_ship)
	set_status("¡Fragata destruida!")
	for cannon_done: EventTarget in cannons:
		NeonFx.explosion(cannon_done.global_position, COLOR, 44.0)
	NeonFx.shake(0.7)
	if context.scrap_field != null:
		context.scrap_field.drop(_ship.global_position, scrap_burst)


func _update_status() -> void:
	set_status("Cañones destruidos %d/%d" % [destroyed_count, cannons.size()])


func _bounds() -> Rect2:
	if context.arena_bounds.has_area():
		return context.arena_bounds
	return Rect2(ship_position() - Vector2(1000.0, 600.0), Vector2(2000.0, 1200.0))
