class_name EchoShot
extends EnemyShotBehavior
## One Echo bullet: the build's bullet items, in a version a ship can dodge.
## Allowed: homing (short and slow), bounces, helix, boomerang, orbit, mitosis,
## snowball, fragments, mines, singularity and fire trail (these three end in a
## marked blast or a pool). Left out on purpose: chain lightning, laser web,
## wall portals and lead shield, which nobody could read coming from an enemy.

const HOMING_DEGREES: float = 45.0
const HOMING_TIME: float = 1.1
const HELIX_WIDTH: float = 26.0
const HELIX_TURNS: float = 1.1
const BOOMERANG_TURN_AT: float = 1.1
const BOOMERANG_TURN_DEGREES: float = 220.0
const ORBIT_RADIUS: float = 130.0
const ORBIT_SECONDS: float = 1.6
const ORBIT_DEGREES: float = 150.0
const MITOSIS_AT: float = 0.8
const MITOSIS_DEGREES: float = 16.0
const SNOWBALL_SPEEDUP: float = 1.7
const MAX_BOUNCES: int = 2
const FRAGMENTS: int = 4

var boss: EchoBoss
var build: EchoBuild
## Weaves to this side (helix), turns this way (orbit).
var side: float = 1.0
var _age: float = 0.0
var _speed: float = -1.0
var _bounces_left: int = 0
var _is_split: bool = false
var _orbit_angle: float = INF
var _is_free: bool = false


func _init(owner: EchoBoss, from: EchoBuild, weave_side: float = 1.0) -> void:
	boss = owner
	build = from
	side = weave_side
	_bounces_left = mini(MAX_BOUNCES, build.bounces)


func on_frame(bullet: EnemyProjectile, delta: float) -> void:
	if not is_instance_valid(boss) or boss.is_defeated:
		return
	if _speed < 0.0:
		_speed = bullet.velocity.length()
	_age += delta
	if _bounces_left > 0:
		_bounce(bullet, delta)
	match build.motion:
		&"helix":
			_weave(bullet, delta)
		&"boomerang":
			_return(bullet, delta)
		&"orbit":
			_circle(bullet, delta)
		_:
			_home(bullet, delta)
	if build.has_behavior(&"snowball") and _age < 2.0 and build.motion == &"":
		bullet.velocity *= 1.0 + (SNOWBALL_SPEEDUP - 1.0) * 0.5 * delta
	if not _is_split and _age >= MITOSIS_AT and build.has_behavior(&"mitosis"):
		_split(bullet)


func on_end(bullet: EnemyProjectile) -> void:
	if not is_instance_valid(boss) or not boss.is_fighting:
		return
	if build.has_behavior(&"mine") or build.has_behavior(&"singularity"):
		boss.leave_mine(bullet.global_position, build.has_behavior(&"singularity"))
	elif build.has_behavior(&"fire_trail"):
		boss.leave_fire(bullet.global_position)
	elif build.fragments > 0:
		for i: int in FRAGMENTS:
			boss.fire_plain(bullet.global_position, bullet.velocity.rotated(TAU * (float(i) + 0.5) / float(FRAGMENTS)), 0.6, 0.7)


func _bounce(bullet: EnemyProjectile, delta: float) -> void:
	# Just inside the arena walls, which would stop it.
	var bounds: Rect2 = boss.move_bounds.grow(24.0)
	if not boss.move_bounds.has_area():
		return
	var next: Vector2 = bullet.global_position + bullet.velocity * delta
	var turned: Vector2 = bullet.velocity
	if (next.x < bounds.position.x and turned.x < 0.0) or (next.x > bounds.end.x and turned.x > 0.0):
		turned.x = -turned.x
	if (next.y < bounds.position.y and turned.y < 0.0) or (next.y > bounds.end.y and turned.y > 0.0):
		turned.y = -turned.y
	if turned != bullet.velocity:
		bullet.velocity = turned
		_bounces_left -= 1


func _home(bullet: EnemyProjectile, delta: float) -> void:
	var target: Node2D = boss.get_target()
	if build.homing <= 0.0 or _age > HOMING_TIME or target == null:
		return
	_turn_to(bullet, target.global_position, minf(build.homing, HOMING_DEGREES), delta)


func _weave(bullet: EnemyProjectile, delta: float) -> void:
	var turn: float = TAU * HELIX_TURNS
	# Turning by the change of a cosine draws a sine around the straight path.
	var swing: float = atan(HELIX_WIDTH * turn / maxf(1.0, _speed))
	bullet.velocity = bullet.velocity.rotated(side * swing * (cos(turn * _age) - (cos(turn * (_age - delta)) if _age > delta else 0.0)))


func _return(bullet: EnemyProjectile, delta: float) -> void:
	if _age < BOOMERANG_TURN_AT:
		bullet.velocity = bullet.velocity.normalized() * _speed * lerpf(1.2, 0.35, _age / BOOMERANG_TURN_AT)
		return
	bullet.velocity = bullet.velocity.normalized() * _speed
	_turn_to(bullet, boss.global_position, BOOMERANG_TURN_DEGREES, delta)
	if bullet.global_position.distance_to(boss.global_position) < 40.0:
		bullet.expire()


func _circle(bullet: EnemyProjectile, delta: float) -> void:
	if _is_free:
		return
	var offset: Vector2 = bullet.global_position - boss.global_position
	if _orbit_angle == INF:
		if offset.length() < ORBIT_RADIUS:
			return
		_orbit_angle = offset.angle()
		_age = 0.0
	if _age >= ORBIT_SECONDS:
		_is_free = true
		# Lets go toward the ship, not all around: the ring opens where it aims.
		var target: Node2D = boss.get_target()
		var aim: Vector2 = target.global_position - bullet.global_position if target != null else offset
		bullet.velocity = aim.normalized() * _speed
		return
	_orbit_angle += side * deg_to_rad(ORBIT_DEGREES) * delta
	var goal: Vector2 = boss.global_position + Vector2.from_angle(_orbit_angle) * ORBIT_RADIUS
	bullet.velocity = ((goal - bullet.global_position) / delta).limit_length(_speed * 2.5)


func _split(bullet: EnemyProjectile) -> void:
	_is_split = true
	for turn: float in [-MITOSIS_DEGREES, MITOSIS_DEGREES]:
		boss.fire_plain(bullet.global_position, bullet.velocity.rotated(deg_to_rad(turn)), 0.9, 1.0)
	NeonFx.ring(bullet.global_position, boss.data.color, 20.0)


func _turn_to(bullet: EnemyProjectile, goal: Vector2, degrees: float, delta: float) -> void:
	var most: float = deg_to_rad(degrees) * delta
	var turn: float = angle_difference(bullet.velocity.angle(), (goal - bullet.global_position).angle())
	bullet.velocity = bullet.velocity.rotated(clampf(turn, -most, most))
