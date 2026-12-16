class_name ChainLightning
extends Node2D
## Electric arc: after a hit it jumps to the nearest enemy not hit yet, then
## from that one to the next, up to stats.chain_jumps times, doing
## stats.chain_damage_ratio of the damage (minimum 1) to each.
## strike() does the damage at once; the node that stays is only the
## flash of the arc, which fades and frees itself.

const ENEMY_MASK: int = 1 << 1
const MAX_CANDIDATES: int = 12
const FADE_TIME: float = 0.2
const JAGGED_OFFSET: float = 9.0
const SEGMENTS_PER_JUMP: int = 4
const COLOR: Color = Color(0.55, 0.85, 1.0)

## One query reused by every arc (all arcs run on the physics thread).
static var _query: PhysicsShapeQueryParameters2D
static var _circle: CircleShape2D

var _points: PackedVector2Array = PackedVector2Array()
var _fade_left: float = FADE_TIME


## Jumps from `origin`, never to `source` (the enemy just hit). Adds the
## flash under `parent`. Returns how many enemies the arc hit.
static func strike(parent: Node, origin: Vector2, source: RID, stats: ProjectileStats) -> int:
	if parent == null or stats.chain_jumps <= 0:
		return 0
	var canvas: CanvasItem = parent as CanvasItem
	if canvas == null:
		return 0
	if _query == null:
		_query = PhysicsShapeQueryParameters2D.new()
		_circle = CircleShape2D.new()
		_query.shape = _circle
		_query.collision_mask = ENEMY_MASK
		_query.collide_with_areas = true
		_query.collide_with_bodies = true
	_circle.radius = stats.chain_range
	var space: PhysicsDirectSpaceState2D = canvas.get_world_2d().direct_space_state
	var damage: float = maxf(Balance.MIN_SPLIT_DAMAGE, stats.damage * stats.chain_damage_ratio)
	var excluded: Array[RID] = [source]
	var path := PackedVector2Array([origin])
	var from: Vector2 = origin
	for jump: int in stats.chain_jumps:
		_query.transform = Transform2D(0.0, from)
		_query.exclude = excluded
		var best: Node2D = null
		var best_rid: RID
		var best_distance: float = INF
		for hit: Dictionary in space.intersect_shape(_query, MAX_CANDIDATES):
			var candidate: Node2D = hit["collider"] as Node2D
			# Neutral ships (the merchant) are only hit on purpose, never picked.
			if candidate == null or not candidate.has_method(&"take_damage") or candidate.is_in_group(&"neutral"):
				continue
			var distance: float = from.distance_squared_to(candidate.global_position)
			if distance < best_distance:
				best_distance = distance
				best = candidate
				best_rid = hit["rid"]
		if best == null:
			break
		excluded.append(best_rid)
		from = best.global_position
		path.append(from)
		best.call(&"take_damage", damage)
	if path.size() > 1:
		var flash := ChainLightning.new()
		flash._points = _jagged(path)
		# Deferred: never add nodes to the tree in the middle of a physics query.
		parent.add_child.call_deferred(flash)
	return path.size() - 1


## Breaks each straight jump into a zigzag so it reads as electricity.
static func _jagged(path: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array([path[0]])
	for i: int in range(1, path.size()):
		var a: Vector2 = path[i - 1]
		var b: Vector2 = path[i]
		var side: Vector2 = (b - a).orthogonal().normalized()
		for s: int in range(1, SEGMENTS_PER_JUMP):
			var t: float = float(s) / SEGMENTS_PER_JUMP
			points.append(a.lerp(b, t) + side * randf_range(-JAGGED_OFFSET, JAGGED_OFFSET))
		points.append(b)
	return points


func _ready() -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	z_index = 5


func _process(delta: float) -> void:
	_fade_left -= delta
	if _fade_left <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var alpha: float = clampf(_fade_left / FADE_TIME, 0.0, 1.0)
	draw_polyline(_points, Color(COLOR, 0.6 * alpha), 8.0)
	draw_polyline(_points, Color(2.0, 2.0, 2.0, alpha), 3.0)
