class_name LaserBeam
extends Node2D
## "Láser continuo": replaces the ship's bullets with beams that burn every
## enemy along them while the shoot button is held. Add it as a child of the
## Player (ItemData.attachments does it).
## One beam per bullet of the volley (Player.get_volley), so split shot,
## double barrel and rear shot add beams. Each beam reaches up to the bullets'
## range (speed * lifetime) or the first wall. Damage ticks attack_speed times
## per second: stats.damage to every enemy on the beam, and an electric arc
## from the closest one if the ship has one.

const ENEMY_MASK: int = 1 << 1
const WORLD_MASK: int = 1 << 4
## Most enemies one beam can burn per tick.
const MAX_TARGETS: int = 32
## Width of the beam (hit and drawing) for bullets of size 1.
const BASE_WIDTH: float = 10.0
const MAX_LENGTH: float = 1400.0
const CORE_COLOR: Color = Color(1.0, 0.95, 0.85)
const GLOW_COLOR: Color = Color(1.0, 0.3, 0.55, 0.45)

## Ticks per second = ship attack speed * this.
@export var tick_rate_multiplier: float = 1.0

var _player: Player
var _tick_left: float = 0.0
## Pairs of points (start, end) of the beams drawn this frame.
var _beams: PackedVector2Array = PackedVector2Array()
var _width: float = BASE_WIDTH
var _ray := PhysicsRayQueryParameters2D.new()
var _area := PhysicsShapeQueryParameters2D.new()
var _rect := RectangleShape2D.new()


func _ready() -> void:
	_player = get_parent() as Player
	if _player == null:
		push_error("LaserBeam: must be a child of the Player")
		return
	_player.bullet_weapon_enabled = false
	# Drawn in world coordinates, not turning with the ship.
	top_level = true
	global_transform = Transform2D.IDENTITY
	_ray.collision_mask = WORLD_MASK
	_area.shape = _rect
	_area.collision_mask = ENEMY_MASK
	_area.collide_with_areas = true
	_area.collide_with_bodies = true


func _exit_tree() -> void:
	if _player != null:
		_player.bullet_weapon_enabled = true


## True while the beam is out.
func is_firing() -> bool:
	return not _beams.is_empty()


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_tick_left -= delta
	if _player.is_dead or not Input.is_action_pressed(Player.ACTION_SHOOT):
		# Ready to burn at once when the button is pressed again.
		_tick_left = maxf(_tick_left, 0.0)
		if not _beams.is_empty():
			_beams.clear()
			queue_redraw()
		return
	var stats: ProjectileStats = _player.get_projectile_stats()
	var interval: float = 1.0 / maxf(_player.attack_speed * tick_rate_multiplier, Player.MIN_ATTACK_SPEED)
	_tick_left = maxf(_tick_left, -interval)
	var ticks: int = 0
	while _tick_left <= 0.0:
		ticks += 1
		_tick_left += interval
	_width = BASE_WIDTH * stats.size
	_rect.size.y = _width
	var length: float = minf(stats.speed * stats.lifetime, MAX_LENGTH)
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	_beams.clear()
	for shot: Transform2D in _player.get_volley(stats):
		var end: Vector2 = _cast_to_wall(space, shot.origin, shot.origin + shot.x * length)
		_beams.append(shot.origin)
		_beams.append(end)
		for i: int in ticks:
			_burn(space, shot.origin, end, stats)
	queue_redraw()


## Where the beam from `from` toward `to` meets the first wall.
func _cast_to_wall(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> Vector2:
	_ray.from = from
	_ray.to = to
	var hit: Dictionary = space.intersect_ray(_ray)
	return to if hit.is_empty() else hit["position"]


## One damage tick to every enemy touching the beam.
func _burn(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2, stats: ProjectileStats) -> void:
	var length: float = from.distance_to(to)
	if length <= 0.0:
		return
	_rect.size.x = length
	_area.transform = Transform2D((to - from).angle(), (from + to) * 0.5)
	var closest: Node2D = null
	var closest_rid: RID
	var closest_distance: float = INF
	for hit: Dictionary in space.intersect_shape(_area, MAX_TARGETS):
		var target: Node2D = hit["collider"] as Node2D
		if target == null or not target.has_method(&"take_damage"):
			continue
		target.call(&"take_damage", stats.damage)
		var distance: float = from.distance_squared_to(target.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest = target
			closest_rid = hit["rid"]
	if closest != null and stats.chain_jumps > 0:
		ChainLightning.strike(get_parent(), closest.global_position, closest_rid, stats)


func _draw() -> void:
	var flicker: float = 1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.04)
	for i: int in range(0, _beams.size(), 2):
		draw_line(_beams[i], _beams[i + 1], GLOW_COLOR, _width * 2.2 * flicker)
		draw_line(_beams[i], _beams[i + 1], CORE_COLOR, _width * 0.45)
