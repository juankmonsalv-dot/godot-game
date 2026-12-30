extends FieldEvent
## "Tren de carga": an armored engine pulls three wagons across the arena,
## `passes` times. Each wagon pays when it breaks: the container money, the
## tank minerals (and it blows up), the armored one a card. All three = the
## event's reward. The train hurts whatever it runs over, enemies included.

const LOCOMOTIVE: Texture2D = preload("res://assets/textures/events/locomotive.png")
const WAGONS: Array = [
	["container", preload("res://assets/textures/events/wagon_container.png"), 240],
	["tank", preload("res://assets/textures/events/wagon_tank.png"), 240],
	["armored", preload("res://assets/textures/events/wagon_armored.png"), 420],
]
const COLOR := Color(1.0, 0.7, 0.32)
const COUPLING: float = 4.0

@export var passes: int = 3
@export var speed: float = 300.0
## Seconds the track shows before the train enters.
@export var warning_time: float = 1.6
@export var health_per_floor: float = 20.0
@export var container_money: int = 12
@export var tank_minerals: int = 3
@export var tank_blast_radius: float = 130.0
@export var tank_blast_damage: int = 450
## Damage to an enemy run over, at most once per second each.
@export var ram_damage: int = 400

var locomotive: EventTarget
var wagons: Array[EventTarget] = []
var pass_index: int = 0
var broken: int = 0
var on_track: bool = false

var _train: Node2D
var _length: float = 0.0
var _direction: float = 1.0
var _warning_left: float = 0.0
var _ram_cooldowns: Dictionary = {}


func _on_event_start() -> void:
	hold_floor()
	z_index = -1
	_train = Node2D.new()
	_train.name = &"Train"
	add_child(_train)
	locomotive = _add_piece(LOCOMOTIVE, 0)
	locomotive.armored = true
	locomotive.add_to_group(&"neutral")
	for entry: Array in WAGONS:
		var wagon: EventTarget = _add_piece(entry[1], int(entry[2]) + roundi(health_per_floor * context.floor_number))
		wagon.name = String(entry[0]).to_pascal_case()
		wagon.destroyed.connect(_on_wagon_destroyed.bind(entry[0]))
		wagons.append(wagon)
	point_at(locomotive, "Tren", COLOR)
	_prepare_pass()


func _judge() -> bool:
	return broken == wagons.size()


func _on_event_process(delta: float) -> void:
	if _warning_left > 0.0:
		_warning_left -= delta
		if _warning_left <= 0.0:
			on_track = true
			_train.show()
			_set_solid(true)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_running or not on_track:
		return
	_train.position.x += _direction * speed * delta
	_ram(delta)
	var bounds: Rect2 = _bounds()
	var tail: float = _train.position.x - _direction * _length
	if (_direction > 0.0 and tail > bounds.end.x + 60.0) or (_direction < 0.0 and tail < bounds.position.x - 60.0):
		on_track = false
		_set_solid(false)
		_train.hide()
		pass_index += 1
		if pass_index >= passes:
			stop_pointing_at(locomotive)
			set_status("El tren se fue · Vagones %d/%d" % [broken, wagons.size()])
			release_floor()
		else:
			_prepare_pass()


## Next lane: near the ship, from the other side each time.
func _prepare_pass() -> void:
	var bounds: Rect2 = _bounds()
	_direction = (1.0 if context.rng.randf() < 0.5 else -1.0) if pass_index == 0 else -_direction
	var offset: float = context.rng.randf_range(90.0, 170.0) * (1.0 if context.rng.randf() < 0.5 else -1.0)
	var lane: float = clampf(ship_position().y + offset, bounds.position.y + 90.0, bounds.end.y - 90.0)
	_train.position = Vector2(bounds.position.x - 20.0 if _direction > 0.0 else bounds.end.x + 20.0, lane)
	_train.scale.x = _direction
	_warning_left = warning_time
	_train.hide()
	_set_solid(false)
	_ram_cooldowns.clear()
	_update_status()


func _add_piece(texture: Texture2D, health: int) -> EventTarget:
	var piece := EventTarget.new()
	var size: Vector2 = texture.get_size() * PixelArt.TEXEL
	piece.texture = texture
	piece.box_size = size - Vector2(6.0, 6.0)
	piece.max_health = maxi(1, health)
	piece.bar_offset = -size.y * 0.5 - 8.0
	_train.add_child(piece)
	# The front of the train is the node's origin; every piece hangs behind it.
	piece.position = Vector2(-_length - size.x * 0.5, 0.0)
	_length += size.x - COUPLING
	return piece


func _set_solid(value: bool) -> void:
	for piece: EventTarget in [locomotive] + wagons:
		piece.set_deferred(&"collision_layer", EventTarget.ENEMY_LAYER if value and not piece.is_destroyed else 0)


func _ram(delta: float) -> void:
	for enemy: Variant in _ram_cooldowns.keys():
		_ram_cooldowns[enemy] -= delta
		if _ram_cooldowns[enemy] <= 0.0:
			_ram_cooldowns.erase(enemy)
	if context.player != null and _touches(context.player.global_position, 10.0):
		hurt_ship(HitSource.CARGO_TRAIN)
	if context.spawner == null:
		return
	for enemy: Enemy in context.spawner.get_active_enemies():
		if enemy.is_active and not _ram_cooldowns.has(enemy) and _touches(enemy.global_position, enemy.data.radius * 0.6):
			_ram_cooldowns[enemy] = 1.0
			enemy.take_damage(ram_damage)


func _touches(point: Vector2, margin: float) -> bool:
	var local: Vector2 = _train.to_local(point)
	if local.x > margin or local.x < -_length - margin:
		return false
	for piece: EventTarget in [locomotive] + wagons:
		if not piece.is_destroyed and Rect2(piece.position - piece.box_size * 0.5, piece.box_size).grow(margin).has_point(local):
			return true
	return false


func _on_wagon_destroyed(wagon: EventTarget, kind: String) -> void:
	broken += 1
	var at: Vector2 = wagon.global_position
	NeonFx.explosion(at, COLOR, 34.0)
	play_sound(&"enemy_death_big", at)
	match kind:
		"container":
			pay(container_money, 0)
		"tank":
			pay(0, tank_minerals)
			NeonFx.ring(at, COLOR, tank_blast_radius)
			NeonFx.shake(0.3)
			# Deferred: the wagon breaks inside a bullet's physics step.
			damage_enemies.call_deferred(at, tank_blast_radius, tank_blast_damage)
			if context.player != null and context.player.global_position.distance_to(at) < tank_blast_radius * 0.6:
				hurt_ship(HitSource.CARGO_TRAIN)
		"armored":
			give_card()
	if broken == wagons.size():
		stop_pointing_at(locomotive)
		set_status("¡Tren saqueado!")
		release_floor()
	else:
		_update_status()


func _update_status() -> void:
	set_status("Vagones %d/%d · Pasada %d de %d" % [broken, wagons.size(), mini(pass_index + 1, passes), passes])


func _bounds() -> Rect2:
	if context.arena_bounds.has_area():
		return context.arena_bounds
	return Rect2(ship_position() - Vector2(900.0, 500.0), Vector2(1800.0, 1000.0))


## Rails: they blink before each pass and stay while the train is on them.
func _draw() -> void:
	if not on_track and _warning_left <= 0.0:
		return
	var bounds: Rect2 = _bounds()
	var alpha: float = 0.3 if on_track else 0.35 + 0.35 * sin(elapsed * 14.0)
	var y: float = to_local(_train.global_position).y
	for side: float in [-20.0, 20.0]:
		draw_line(Vector2(bounds.position.x, y + side), Vector2(bounds.end.x, y + side), Color(COLOR, alpha), 1.5)
	var x: float = bounds.position.x
	while x < bounds.end.x:
		draw_line(Vector2(x, y - 24.0), Vector2(x, y + 24.0), Color(COLOR, alpha * 0.45), 2.0)
		x += 32.0
