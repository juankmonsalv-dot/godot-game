class_name ScrapField
extends Node2D
## Scrap (money) that enemies drop when the player kills them. The ship
## collects a piece by flying over it; with a magnet every piece flies to it.
## All pieces live in packed arrays and are drawn by this one node, so a
## burst of drops never creates nodes.

## Money collected, after value_multiplier.
signal collected(amount: int)
## Pieces picked up this frame, before value_multiplier (items count pieces).
signal pieces_collected(count: int)

## Enemies that drop extra pieces (balloons) find the field by this group.
const GROUP: StringName = &"scrap_field"
const COIN_SIZE: float = 5.0
const SCATTER_SPEED: float = 160.0
const FRICTION: float = 6.0
## Pieces start to blink this many seconds before they vanish.
const BLINK_TIME: float = 2.0
const COLOR := Color(1.0, 0.82, 0.25)
## Above 1 so the pieces bloom under NeonGlow.
const GLOW_ENERGY: float = 1.9

## Pixel art sprite shared by every chunk.
var _chunk: PixelShipArt

## Who collects the pieces (the ship).
@export var target: Node2D
## Chance that an enemy killed by the player drops one piece.
@export_range(0.0, 1.0) var drop_chance: float = 0.35
## Seconds a piece stays on the floor before vanishing.
@export var lifetime: float = 9.0
@export var pickup_radius: float = 34.0
## Items: pieces fly to the target from anywhere (Imán de chatarra).
@export var magnet: bool = false
@export var magnet_acceleration: float = 2600.0
@export var magnet_max_speed: float = 900.0
## Items: each piece is worth this much money (Apuesta doubles it).
@export var value_multiplier: float = 1.0

var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()
var _ages := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _carry: float = 0.0
## Every piece flies to the ship until none is left (gather_all).
var _gathering: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_chunk = PixelShipArt.get_custom("scrap_chunk", PixelDesigns.scrap_chunk(COLOR), 12.0, PixelArt.NEUTRAL_EDGE)
	_rng.randomize()
	set_process(false)


## Pieces on the floor right now.
func get_count() -> int:
	return _positions.size()


## Rolls drop_chance and drops one piece at `at` if it hits.
func drop_from_kill(at: Vector2) -> void:
	if _rng.randf() < drop_chance:
		drop(at, 1)


## Drops `count` pieces scattered around `at` (global coordinates).
func drop(at: Vector2, count: int) -> void:
	for i: int in count:
		_positions.append(at)
		var speed: float = SCATTER_SPEED * (0.3 + 0.7 * _rng.randf()) * (1.0 if count == 1 else 1.6)
		_velocities.append(Vector2.from_angle(_rng.randf() * TAU) * speed)
		_ages.append(0.0)
	set_process(true)


## All the pieces on the floor fly to the ship, as with the magnet.
func gather_all() -> void:
	_gathering = not _positions.is_empty()


## The piece closest to `from`, or Vector2.INF when there is none.
func get_nearest_piece(from: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_distance: float = INF
	for at: Vector2 in _positions:
		var distance: float = at.distance_squared_to(from)
		if distance < best_distance:
			best_distance = distance
			best = at
	return best


## Collects for the player the pieces within `radius` of `at` (drones).
## Returns how many.
func collect_near(at: Vector2, radius: float) -> int:
	var picked: int = 0
	for i: int in range(_positions.size() - 1, -1, -1):
		if _positions[i].distance_squared_to(at) <= radius * radius:
			_remove(i)
			picked += 1
	if picked > 0:
		_collect(picked)
		queue_redraw()
	return picked


## Removes every piece without collecting it.
func clear() -> void:
	_positions.clear()
	_velocities.clear()
	_ages.clear()
	_gathering = false
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	var has_target: bool = is_instance_valid(target) and target.is_visible_in_tree()
	var target_position: Vector2 = target.global_position if has_target else Vector2.ZERO
	var radius_squared: float = pickup_radius * pickup_radius
	var pulled: bool = has_target and (magnet or _gathering)
	var picked: int = 0
	var i: int = 0
	while i < _positions.size():
		var position_i: Vector2 = _positions[i]
		var velocity: Vector2 = _velocities[i]
		var age: float = _ages[i] + delta
		if has_target and _gathering:
			# Straight to the ship: pulled pieces can circle around it.
			velocity = position_i.direction_to(target_position) * magnet_max_speed
		elif pulled:
			var pull: Vector2 = position_i.direction_to(target_position) * magnet_acceleration * delta
			velocity = (velocity + pull).limit_length(magnet_max_speed)
		else:
			velocity = velocity.lerp(Vector2.ZERO, minf(1.0, FRICTION * delta))
		position_i += velocity * delta
		if has_target and position_i.distance_squared_to(target_position) <= radius_squared:
			picked += 1
			_remove(i)
			continue
		# The magnet keeps pieces alive until they arrive.
		if age >= lifetime and not pulled:
			_remove(i)
			continue
		_positions[i] = position_i
		_velocities[i] = velocity
		_ages[i] = age
		i += 1
	if picked > 0:
		_collect(picked)
	if _positions.is_empty():
		_gathering = false
		set_process(false)
	queue_redraw()


func _remove(index: int) -> void:
	# Swap with the last one: order does not matter and nothing shifts.
	var last: int = _positions.size() - 1
	_positions[index] = _positions[last]
	_velocities[index] = _velocities[last]
	_ages[index] = _ages[last]
	_positions.resize(last)
	_velocities.resize(last)
	_ages.resize(last)


func _collect(pieces: int) -> void:
	pieces_collected.emit(pieces)
	# Fractions carry over so ×1.5 still pays the right amount over time.
	_carry += float(pieces) * value_multiplier
	var amount: int = int(_carry)
	_carry -= float(amount)
	if amount > 0:
		# Looked up by path: class_name scripts are compiled before autoloads
		# exist in test scripts (-s), so the GameState identifier is not used.
		var game_state: Node = get_node_or_null(^"/root/GameState")
		if game_state != null:
			game_state.call(&"add_loot", amount, 0)
		collected.emit(amount)


func _draw() -> void:
	# Every soft halo first, then every pixel art chunk tinted above 1 (it blooms a little):
	# two draw calls however many pieces there are.
	for i: int in _positions.size():
		NeonFxTextures.draw_disc(self, to_local(_positions[i]), COIN_SIZE * 2.2, Color(COLOR, _get_alpha(i) * 0.18))
	var glow: float = 1.0 + (GLOW_ENERGY - 1.0) * 0.4
	for i: int in _positions.size():
		_chunk.draw_at(self, to_local(_positions[i]), float(i % 4) * PI * 0.5, Color(glow, glow, glow, _get_alpha(i)))


## Pieces about to vanish blink.
func _get_alpha(i: int) -> float:
	var left: float = lifetime - _ages[i]
	return 0.25 if left < BLINK_TIME and not magnet and fmod(left, 0.25) < 0.1 else 1.0
