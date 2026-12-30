class_name LaserBeam
extends Node2D
## "Láser continuo": replaces the ship's bullets with beams that burn every
## enemy along them while the shoot button is held. Add it as a child of the
## Player (ItemData.attachments does it).
## One beam per bullet of the volley (Player.get_volley), so split shot,
## double barrel and rear shot add beams. Each beam reaches up to the bullets'
## range (speed * lifetime) or the first wall. Damage ticks attack_speed times
## per second: stats.damage to every enemy on the beam, and an electric arc
## from the closest one if the ship has one. Beam width follows damage per
## second (width_for_dps), and parallel barrels spread out to fit their width.
## Item synergies: with bounces (Rebote) a beam reflects off walls; with an
## electric item (chain_jumps) and two or more beams, arcs link the beam tips
## and burn what crosses them with the chain damage. The big bullet synergies
## (supernova, saw...) start where the beam burns an enemy (BeamSynergies).

const ENEMY_MASK: int = 1 << 1
const WORLD_MASK: int = 1 << 4
## Most enemies one beam can burn per tick.
const MAX_TARGETS: int = 32
## Width of the beam (hit and drawing) for bullets of size 1.
## Beam width grows with its damage per second (ship damage x tick rate):
## a beam that burns REFERENCE_DPS is BASE_WIDTH wide (the Laser ship).
const BASE_WIDTH: float = 10.0
const REFERENCE_DPS: float = 100.0
const MIN_WIDTH: float = 3.0
const MAX_WIDTH: float = 26.0
## Parallel beams (double barrel) sit this many widths apart, so the glows
## of two beams never merge into one fat beam.
const BARREL_GAP_WIDTHS: float = 2.6
const MAX_LENGTH: float = 1400.0
const CORE_COLOR: Color = Color(2.2, 2.05, 1.85)
const GLOW_COLOR: Color = Color(1.0, 0.3, 0.55, 0.45)
const ARC_COLOR: Color = Color(0.75, 0.95, 1.0, 1.0)
const ARC_GLOW_COLOR: Color = Color(0.3, 0.7, 1.0, 0.35)
## Kinks of a drawn arc between two beam tips.
const ARC_SEGMENTS: int = 6
## Small step off a wall so a reflected beam does not hit the same wall again.
const BOUNCE_EPSILON: float = 0.5

## Ticks per second = ship attack speed * this.
@export var tick_rate_multiplier: float = 1.0

var _player: Player
var _tick_left: float = 0.0
## Pairs of points (start, end) of the beams drawn this frame.
var _beams: PackedVector2Array = PackedVector2Array()
## Pairs of points (tip, tip) of the electric arcs between beams.
var _arcs: PackedVector2Array = PackedVector2Array()
var _width: float = BASE_WIDTH
var _ray := PhysicsRayQueryParameters2D.new()
var _area := PhysicsShapeQueryParameters2D.new()
var _rect := RectangleShape2D.new()
var _synergies := BeamSynergies.new()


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
	if _player == null or not is_instance_valid(_player):
		return
	# A card can lend a second laser for a while: bullets only come back when
	# no other laser is left on the ship.
	for child: Node in _player.get_children():
		if child != self and child is LaserBeam and not child.is_queued_for_deletion():
			return
	_player.bullet_weapon_enabled = true


## Width of a beam that deals `dps` damage per second to each enemy it touches.
static func width_for_dps(dps: float) -> float:
	return clampf(BASE_WIDTH * dps / REFERENCE_DPS, MIN_WIDTH, MAX_WIDTH)


## Current beam width (px).
func get_width() -> float:
	return _width


## True while the beam is out.
func is_firing() -> bool:
	return not _beams.is_empty()


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_tick_left -= delta
	if _player.is_dead or _player.weapon_locked or not Input.is_action_pressed(Player.ACTION_SHOOT):
		# Ready to burn at once when the button is pressed again.
		_tick_left = maxf(_tick_left, 0.0)
		if not _beams.is_empty():
			_beams.clear()
			_arcs.clear()
			queue_redraw()
		return
	var stats: ProjectileStats = _player.get_projectile_stats()
	var interval: float = 1.0 / maxf(_player.attack_speed * _player.fire_rate_factor * tick_rate_multiplier, Player.MIN_ATTACK_SPEED)
	_tick_left = maxf(_tick_left, -interval)
	var ticks: int = 0
	while _tick_left <= 0.0:
		ticks += 1
		_tick_left += interval
	_width = width_for_dps(stats.damage * _player.attack_speed * _player.fire_rate_factor * tick_rate_multiplier)
	_rect.size.y = _width
	var length: float = minf(stats.speed * stats.lifetime, MAX_LENGTH)
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	_beams.clear()
	_arcs.clear()
	var tips := PackedVector2Array()
	var spacing: float = maxf(Player.BARREL_SPACING, _width * BARREL_GAP_WIDTHS)
	for shot: Transform2D in _player.get_volley(stats, spacing):
		var from: Vector2 = shot.origin
		var direction: Vector2 = shot.x
		var left: float = length
		for bounce: int in stats.bounces + 1:
			var hit: Dictionary = _cast_to_wall(space, from, from + direction * left)
			var end: Vector2 = hit["position"] if not hit.is_empty() else from + direction * left
			_beams.append(from)
			_beams.append(end)
			for i: int in ticks:
				var contact: Vector2 = _burn(space, from, end, stats, stats.damage, true)
				if contact.is_finite():
					_synergies.on_burn(_player, contact, shot.x, stats)
			if ticks > 0 and not hit.is_empty() and hit["collider"].has_method(&"take_bullet"):
				hit["collider"].call(&"take_bullet", end, stats.damage * ticks)
			left -= from.distance_to(end)
			if hit.is_empty() or left <= 0.0:
				break
			var normal: Vector2 = hit["normal"]
			direction = direction.bounce(normal)
			from = end + normal * BOUNCE_EPSILON
		tips.append(_beams[_beams.size() - 1])
	if stats.chain_jumps > 0 and tips.size() >= 2:
		_link_tips(space, tips, stats, ticks)
	queue_redraw()


## Electric arcs between neighbouring beam tips (and the last back to the
## first when there are three or more, closing the shape).
func _link_tips(space: PhysicsDirectSpaceState2D, tips: PackedVector2Array, stats: ProjectileStats, ticks: int) -> void:
	var damage: float = maxf(Balance.MIN_SPLIT_DAMAGE, stats.damage * stats.chain_damage_ratio)
	var links: int = tips.size() if tips.size() >= 3 else 1
	for i: int in links:
		var a: Vector2 = tips[i]
		var b: Vector2 = tips[(i + 1) % tips.size()]
		_arcs.append(a)
		_arcs.append(b)
		for t: int in ticks:
			_burn(space, a, b, stats, damage, false)


## The first wall between `from` and `to` (intersect_ray result, empty = none).
func _cast_to_wall(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> Dictionary:
	_ray.from = from
	_ray.to = to
	return space.intersect_ray(_ray)


## One damage tick to every enemy touching the segment. `chain`: an electric
## arc jumps from the closest one (if the ship has an electric item).
## Returns where the closest one is (Vector2.INF = nobody).
func _burn(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2, stats: ProjectileStats,
		damage: float, chain: bool) -> Vector2:
	var length: float = from.distance_to(to)
	if length <= 0.0:
		return Vector2.INF
	_rect.size.x = length
	_area.transform = Transform2D((to - from).angle(), (from + to) * 0.5)
	var closest: Node2D = null
	var closest_rid: RID
	var closest_distance: float = INF
	for hit: Dictionary in space.intersect_shape(_area, MAX_TARGETS):
		var target: Node2D = hit["collider"] as Node2D
		if target == null or not target.has_method(&"take_damage"):
			continue
		# Main beam: variant bonus and crits like a bullet (arcs do plain damage).
		if chain:
			stats.deal_hit(target, target.global_position, damage / maxf(stats.damage, 0.001))
		else:
			target.call(&"take_damage", damage)
		Sfx.play_at(&"laser_hit", target.global_position)
		var distance: float = from.distance_squared_to(target.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest = target
			closest_rid = hit["rid"]
	if closest == null:
		return Vector2.INF
	var contact: Vector2 = closest.global_position
	if chain and stats.chain_jumps > 0:
		ChainLightning.strike(get_parent(), contact, closest_rid, stats)
	return contact


func _draw() -> void:
	var flicker: float = 1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.04)
	for i: int in range(0, _beams.size(), 2):
		draw_line(_beams[i], _beams[i + 1], GLOW_COLOR, _width * 2.2 * flicker)
		draw_line(_beams[i], _beams[i + 1], CORE_COLOR, _width * 0.45)
	if _arcs.is_empty():
		return
	var time: float = Time.get_ticks_msec() * 0.001
	var points := PackedVector2Array()
	points.resize(ARC_SEGMENTS + 1)
	for i: int in range(0, _arcs.size(), 2):
		var a: Vector2 = _arcs[i]
		var b: Vector2 = _arcs[i + 1]
		var side: Vector2 = (b - a).orthogonal().normalized()
		for k: int in ARC_SEGMENTS + 1:
			var t: float = float(k) / ARC_SEGMENTS
			# Ends stay on the tips; the middle jitters (cheap, no RNG).
			var jitter: float = 0.0 if k == 0 or k == ARC_SEGMENTS else sin(time * 37.0 + k * 2.3 + i) * 10.0
			points[k] = a.lerp(b, t) + side * jitter
		draw_polyline(points, ARC_GLOW_COLOR, 9.0)
		draw_polyline(points, ARC_COLOR, 3.0)
