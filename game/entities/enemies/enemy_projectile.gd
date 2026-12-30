class_name EnemyProjectile
extends Node2D
## Pooled enemy bullet. Like the player's, it is not a physics body: every
## physics frame it ray-casts the segment it is about to travel and hits the
## player (layer 1) or a wall (layer 5). Owned by an EnemyProjectilePool.

## Emitted when the bullet leaves play (hit, wall or end of life).
signal expired(projectile: EnemyProjectile)

const HIT_MASK: int = (1 << 0) | (1 << 4)
const PLAYER_MASK: int = 1 << 0
const RADIUS: float = 5.0
## How strongly gravity wells bend the bullet (drift added per second).
## Length of the line that shows where a waiting needle will go.
const HOLD_LINE: float = 150.0
const GRAVITY_BEND: float = 2.0

var is_active: bool = false
## Special flight (the Echo's bullets). Null = straight line; cleared on every launch.
var behavior: EnemyShotBehavior
## Pixels per second; turning it turns the bullet.
var velocity: Vector2:
	get:
		return _velocity
	set(value):
		_velocity = value
		rotation = value.angle()
## Bounces off walls and rocks it still has (jugglers).
var bounces_left: int = 0
## Seconds it still waits in the air, harmless, pointing where it will go (needles).
var hold_left: float = 0.0
## Share of its speed it flies at this frame (EnemyProjectilePool.drag_in_radius).
var drag: float = 1.0

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = Balance.HULL_UNIT
## Who fired it (HitSource id).
var _source: StringName = &""
var _lifetime: float = 0.0
## Falls apart in static when its life ends.
var _fizzles: bool = false
var _color: Color = Color.WHITE
var _query := PhysicsRayQueryParameters2D.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_query.collision_mask = HIT_MASK
	_query.collide_with_areas = false
	_query.collide_with_bodies = true
	_query.hit_from_inside = true
	if not is_active:
		_set_active(false)


func launch(start_position: Vector2, direction: Vector2, speed: float, damage: int, lifetime: float, color: Color,
		pierces_rocks: bool = false, source: StringName = &"") -> void:
	_source = source
	behavior = null
	bounces_left = 0
	if hold_left > 0.0:
		hold_left = 0.0
		queue_redraw()
	_query.collision_mask = PLAYER_MASK if pierces_rocks else HIT_MASK
	global_position = start_position
	rotation = direction.angle()
	_velocity = direction.normalized() * speed
	_damage = damage
	_lifetime = lifetime
	_fizzles = false
	drag = 1.0
	color = warm(color)
	if _color != color:
		_color = color
		queue_redraw()
	_set_active(true)


## Stays where it is for `seconds`, harmless, and then flies as launched.
func hold(seconds: float) -> void:
	hold_left = seconds
	queue_redraw()


## Sends the bullet straight away from `center`, at its speed times
## `speed_scale` (EMP cards push bullets out instead of deleting them).
func repel(center: Vector2, speed_scale: float) -> void:
	var away: Vector2 = global_position - center
	if away.is_zero_approx():
		away = _velocity if not _velocity.is_zero_approx() else Vector2.RIGHT
	_velocity = away.normalized() * _velocity.length() * maxf(0.0, speed_scale)
	rotation = away.angle()


## Multiplies the bullet's speed by `speed_scale`, keeping its direction.
func slow(speed_scale: float) -> void:
	_velocity *= maxf(0.0, speed_scale)


## Falls apart in `seconds` if it hits nothing before.
func fizzle_after(seconds: float) -> void:
	_lifetime = seconds
	_fizzles = true


## Removes the bullet without hitting anything.
func expire() -> void:
	if not is_active:
		return
	_set_active(false)
	behavior = null
	expired.emit(self)


func _physics_process(delta: float) -> void:
	if hold_left > 0.0:
		hold_left -= delta
		if hold_left <= 0.0:
			hold_left = 0.0
			queue_redraw()
		return
	if GravityField.well_count > 0:
		_velocity += GravityField.pull_at(global_position) * (GRAVITY_BEND * delta)
		if GravityField.is_swallowed(global_position):
			expire()
			return
	if behavior != null:
		behavior.on_frame(self, delta)
		if not is_active:
			return
	var from: Vector2 = global_position
	var to: Vector2 = from + _velocity * (delta * drag)
	drag = 1.0
	if not EnemyTactics.blockers.is_empty() and EnemyTactics.blocks(from, to):
		NeonFx.hit(from, _color, _velocity)
		expire()
		return
	_query.from = from
	_query.to = to
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(_query)
	if not hit.is_empty():
		var target: Object = hit["collider"]
		if target != null and target.has_method(&"take_damage"):
			HitSource.mark(_source)
			target.call(&"take_damage", _damage)
		elif bounces_left > 0 and hit["normal"] != Vector2.ZERO:
			bounces_left -= 1
			_velocity = _velocity.bounce(hit["normal"])
			rotation = _velocity.angle()
			global_position = hit["position"] + hit["normal"] * 2.0
			return
		expire()
		return
	global_position = to
	_lifetime -= delta
	if _lifetime <= 0.0:
		if behavior != null:
			behavior.on_end(self)
		if _fizzles:
			NeonFx.hit(global_position, Color(1.0, 0.17, 0.94))
			Sfx.play_at(&"item_white_noise", global_position)
		expire()


## Enemy bullets never look like the player's cyan-blue shots (issue #121): those colours from
## the data turn red-orange. Theme colours stay (lime Machines, violet Cult, white Order).
static func warm(color: Color) -> Color:
	if color.s > 0.25 and color.h > 0.42 and color.h < 0.72:
		return Color.from_hsv(0.02, maxf(color.s, 0.7), maxf(color.v, 0.95), color.a)
	return color


func _draw() -> void:
	if hold_left > 0.0:
		# A needle in the air: its dashed line is the way it will go.
		draw_dashed_line(Vector2(14.0, 0.0), Vector2(HOLD_LINE, 0.0), Color(_color, 0.45), 2.0, 9.0)
		draw_line(Vector2(-13.0, 0.0), Vector2(13.0, 0.0), Color(0.16, 0.1, 0.04), 7.0)
		draw_line(Vector2(-11.0, 0.0), Vector2(12.0, 0.0), _color, 3.5)
		draw_circle(Vector2(-12.0, 0.0), 4.5, Color(0.73, 0.52, 0.16))
		return
	# Soft warm halo, then a pixel art orb (dark outline + bright ring) tinted above 1 so it blooms.
	draw_circle(Vector2.ZERO, RADIUS * 2.4, Color(_color, 0.22))
	var orb: Dictionary = PixelDesigns.enemy_orb(_color)
	PixelShipArt.get_custom("enemy_orb|" + _color.to_html(), orb, RADIUS * float(orb.span), _color.lightened(0.35)) \
			.draw_at(self, Vector2.ZERO, 0.0, Color(1.5, 1.5, 1.5))


func _set_active(value: bool) -> void:
	is_active = value
	visible = value
	set_physics_process(value)
