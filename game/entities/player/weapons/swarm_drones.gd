class_name SwarmDrones
extends OrbitDrones
## Enjambre: the drones of the ship (ShipData.attachments). They orbit and
## shoot like OrbitDrones, and dive() (DroneDiveAbility) sends them to ram
## whatever the ship aims at. Their fire rate follows the ship's attack speed.

const DRONE_ART: StringName = &"hive_drone"
const GROUP: StringName = &"swarm_drones"
## How fast a drone reaches the point it wants (1/s).
const ORBIT_FOLLOW: float = 9.0
const DIVE_FOLLOW: float = 11.0
## A diving drone picks enemies this close to the aimed point.
const DIVE_SEARCH_RADIUS: float = 170.0
const DIVE_MAX_DISTANCE: float = 560.0
const RAM_RADIUS: float = 30.0
const RAM_INTERVAL: float = 0.25
const RAM_COLOR: Color = Color(0.93, 1.0, 0.78)

var _positions: PackedVector2Array = PackedVector2Array()
var _angles: PackedFloat32Array = PackedFloat32Array()
var _ram_cooldowns: PackedFloat32Array = PackedFloat32Array()
var _dive_left: float = 0.0
var _dive_damage: float = 0.0
var _base_attack_speed: float = 1.0
var _base_fire_rate: float = 1.0
var _texture: Texture2D


func _ready() -> void:
	super()
	if _player == null:
		return
	add_to_group(GROUP)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_texture = ImageTexture.create_from_image(PixelShipArt.load_ship_image(DRONE_ART, PixelArt.PLAYER_EDGE))
	_base_attack_speed = maxf(_player.attack_speed, 0.1)
	_base_fire_rate = fire_rate
	global_position = _player.global_position
	_ram_cooldowns.resize(drone_count)
	_angles.resize(drone_count)
	for i: int in drone_count:
		_positions.append(_orbit_point(i))


func get_drone_position(index: int) -> Vector2:
	return _positions[index] if index < _positions.size() else _orbit_point(index)


func is_diving() -> bool:
	return _dive_left > 0.0


## The drones ram the enemies near the aimed point for `seconds`; each one
## deals `hit_damage` every RAM_INTERVAL while it touches an enemy.
func dive(seconds: float, hit_damage: float) -> void:
	_dive_left = seconds
	_dive_damage = hit_damage


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _dive_left > 0.0:
		_dive_left -= delta
		global_position = _player.global_position
		_dive(delta)
		queue_redraw()
		return
	fire_rate = _base_fire_rate * _player.attack_speed / _base_attack_speed
	for i: int in drone_count:
		_move_drone(i, _orbit_point(i), ORBIT_FOLLOW, delta)
	super(delta)


func _dive(delta: float) -> void:
	var aim: Vector2 = _aim_point()
	for i: int in drone_count:
		var target: Node2D = _find_dive_target(aim, i)
		# Circling the target makes the drone cross it again and again.
		var swing: Vector2 = Vector2.from_angle(_dive_left * 11.0 + TAU * i / drone_count) * RAM_RADIUS * 0.8
		_move_drone(i, (target.global_position if target != null else aim) + swing, DIVE_FOLLOW, delta)
		_ram_cooldowns[i] -= delta
		if target == null or _ram_cooldowns[i] > 0.0:
			continue
		var reach: float = RAM_RADIUS + (target.data.radius if target is Enemy else RAM_RADIUS)
		if _positions[i].distance_to(target.global_position) > reach:
			continue
		_ram_cooldowns[i] = RAM_INTERVAL
		target.call(&"take_damage", _dive_damage)
		Sfx.play_at(&"hit", _positions[i])


func _aim_point() -> Vector2:
	var offset: Vector2 = _player.aim_direction.normalized() * 300.0
	if offset == Vector2.ZERO:
		offset = get_global_mouse_position() - _player.global_position
	return _player.global_position + offset.limit_length(DIVE_MAX_DISTANCE)


## Enemies near `aim`, one per drone while there are enough of them.
func _find_dive_target(aim: Vector2, index: int) -> Node2D:
	var circle: CircleShape2D = _query.shape as CircleShape2D
	circle.radius = DIVE_SEARCH_RADIUS
	_query.transform = Transform2D(0.0, aim)
	var found: Array[Node2D] = []
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(_query, MAX_CANDIDATES):
		var candidate: Node2D = hit["collider"] as Node2D
		if candidate != null and candidate.has_method(&"take_damage") and not candidate.is_in_group(&"neutral"):
			found.append(candidate)
	circle.radius = target_range
	if found.is_empty():
		return null
	found.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return aim.distance_squared_to(a.global_position) < aim.distance_squared_to(b.global_position))
	return found[index % found.size()]


func _orbit_point(index: int) -> Vector2:
	return super.get_drone_position(index)


func _move_drone(index: int, goal: Vector2, follow: float, delta: float) -> void:
	var step: Vector2 = (goal - _positions[index]) * minf(1.0, follow * delta)
	if step.length_squared() > 0.25:
		_angles[index] = lerp_angle(_angles[index], step.angle(), minf(1.0, 12.0 * delta))
	_positions[index] += step


func _draw() -> void:
	if _texture == null:
		return
	var size: Vector2 = _texture.get_size() * PixelArt.TEXEL
	for i: int in _positions.size():
		var local: Vector2 = _positions[i] - global_position
		if _dive_left > 0.0:
			var tail: Vector2 = local - Vector2.from_angle(_angles[i]) * 26.0
			draw_line(tail, local, Color(RAM_COLOR, 0.7), 5.0)
		draw_set_transform(local, _angles[i])
		draw_texture_rect(_texture, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)
