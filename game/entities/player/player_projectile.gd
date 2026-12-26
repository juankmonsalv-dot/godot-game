class_name PlayerProjectile
extends Node2D
## Player bullet. Every physics frame it sweeps its hit circle along the
## segment it is about to travel, so fast bullets never pass through enemies
## and big bullets hit with their whole size.
## Hits enemies (layer 2) and stops at walls (layer 5). With ProjectileStats it
## can also go through enemies (pierce), turn toward them (homing) and burst
## into fragments on every hit, bounce off walls and send an electric arc to
## nearby enemies (ChainLightning).
## BulletBehaviors (ProjectileStats.behaviors) hook into it to orbit, come
## back, turn into a mine... Without behaviours none of that code runs.
##
## Bullets are reused: get one with PlayerProjectile.create() and add it to the tree; it leaves
## with retire() (never queue_free) and waits outside the tree for the next create(). Code that
## keeps a bullet for later checks is_retired().

const ENEMY_MASK: int = 1 << 1
const WORLD_MASK: int = 1 << 4
const HIT_MASK: int = ENEMY_MASK | WORLD_MASK
## Safety cap for one frame of a piercing bullet inside a crowd.
const MAX_HITS_PER_FRAME: int = 8
## Homing: how far a bullet looks for enemies and how often it looks again.
const HOMING_RANGE: float = 450.0
const RETARGET_INTERVAL: float = 0.15
## Close to the target the bullet may turn harder than its turn rate, so its
## turning circle never gets wider than the distance left: without this, a
## fast bullet circles an enemy that is near and to the side instead of
## hitting it. Turn radius = distance / HOMING_CLOSE_TURN.
const HOMING_CLOSE_TURN: float = 1.5
## Fragments: fan width, life and size relative to the bullet that made them.
const FRAGMENT_FAN_DEGREES: float = 100.0
const FRAGMENT_SPEED_RATIO: float = 0.8
const FRAGMENT_LIFETIME: float = 0.3
const FRAGMENT_SIZE: float = 0.6
const SCENE_PATH: String = "res://entities/player/player_projectile.tscn"
## How strongly gravity wells bend the bullet (drift added per second).
const GRAVITY_BEND: float = 2.0
## Base colour of the pixel art bolt (warm yellow, like the old neon one).
## Cool and thin, so it never looks like the warm round enemy bullets (issue #121).
const BOLT_COLOR := Color(0.45, 0.85, 1.0)
## Bullets kept waiting; more than this are freed.
const MAX_FREE: int = 160

## Loaded on the first create() (a script cannot preload its own scene).
static var _scene: PackedScene
static var _bolt_design: Dictionary = {}
## Retired bullets, outside the tree. Player empties it when it leaves (clear_free).
static var _free: Array[PlayerProjectile] = []

var velocity: Vector2 = Vector2.ZERO
## The ship that fired it (orbit and boomerang need it). May be null.
var shooter: Node2D
## Seconds since it was fired. Behaviours use it with phase and memo to
## remember where they are; nothing else touches them.
var age: float = 0.0
var phase: int = 0
var memo: Dictionary = {}
## A parked bullet does not move or sweep (a mine); its behaviours still run.
var parked: bool = false
## Goes through every enemy and releases no fragments on hits (a saw).
var _cuts_through: bool = false
## Made by create(): retire() keeps it. A bullet instantiated by hand is just freed.
var _reusable: bool = false
var _retired: bool = false
var _teleported: bool = false
var _lifetime: float = 1.0
var _stats := ProjectileStats.new()
var _pierce_left: int = 0
var _bounces_left: int = 0
var _homing_rate: float = 0.0
var _homing_target: Node2D
var _retarget_left: float = 0.0
## Enemies this bullet already hit: never hit, or chase, them twice.
var _hit_rids: Array[RID] = []
var _sweep := PhysicsShapeQueryParameters2D.new()
var _seek: PhysicsShapeQueryParameters2D
var _behaviors: Array[BulletBehavior] = []
var _motion: BulletBehavior

@onready var _body: Sprite2D = $Body


## A bullet ready for setup, new or reused.
static func create() -> PlayerProjectile:
	if not _free.is_empty():
		return _free.pop_back()
	if _scene == null:
		_scene = load(SCENE_PATH)
	var bullet: PlayerProjectile = _scene.instantiate()
	bullet._reusable = true
	return bullet


## Frees the bullets that wait to be reused (the run is over).
static func clear_free() -> void:
	for bullet: PlayerProjectile in _free:
		bullet.free()
	_free.clear()


static func get_free_count() -> int:
	return _free.size()


## Takes the bullet out of play at the end of the frame. Use it instead of queue_free().
func retire() -> void:
	if is_retired():
		return
	if not _reusable:
		queue_free()
		return
	_retired = true
	_recycle.call_deferred()


## True once the bullet is out of play: it must not hit, move or be linked any more.
func is_retired() -> bool:
	return _retired or is_queued_for_deletion()


func _recycle() -> void:
	var parent: Node = get_parent()
	if parent != null:
		parent.remove_child(self)
	if _free.size() >= MAX_FREE:
		queue_free()
		return
	shooter = null
	age = 0.0
	phase = 0
	memo = {}
	parked = false
	_cuts_through = false
	modulate = Color.WHITE
	_body.visible = true
	_teleported = false
	_homing_target = null
	_retarget_left = 0.0
	_hit_rids.clear()
	_retired = false
	request_ready()  # _ready runs again when it is fired
	_free.append(self)


## Plain bullet: straight, no pierce, size 1.
func setup(start_position: Vector2, direction: Vector2, speed: float, damage: float, lifetime: float) -> void:
	var stats := ProjectileStats.new()
	stats.speed = speed
	stats.damage = damage
	stats.lifetime = lifetime
	setup_with_stats(start_position, direction, stats)


## Copies the stats, so later changes to them do not affect this bullet.
func setup_with_stats(start_position: Vector2, direction: Vector2, stats: ProjectileStats) -> void:
	_stats = stats.copy()
	global_position = start_position
	rotation = direction.angle()
	scale = Vector2.ONE * _stats.size
	velocity = direction.normalized() * _stats.speed
	_lifetime = _stats.lifetime
	_pierce_left = _stats.pierce
	_bounces_left = _stats.bounces
	_homing_rate = deg_to_rad(_stats.homing_turn_rate)
	_behaviors = _stats.behaviors
	_motion = _stats.motion


## Enemies the bullet must ignore from the start (a fragment ignores the
## enemy that produced it).
func ignore(rid: RID) -> void:
	_hit_rids.append(rid)


func _ready() -> void:
	# Pixel art bolt, shared by every bullet; tinted above 1 in the scene so it blooms.
	if _bolt_design.is_empty():
		_bolt_design = PixelDesigns.player_bolt(BOLT_COLOR)
	_body.texture = PixelShipArt.get_custom("player_bolt", _bolt_design, 30.0).texture
	_body.scale = Vector2.ONE * PixelArt.TEXEL
	if _sweep.shape == null:
		_sweep.shape = CircleShape2D.new()
	(_sweep.shape as CircleShape2D).radius = _stats.get_radius()
	_sweep.collision_mask = HIT_MASK
	_sweep.collide_with_areas = true
	_sweep.collide_with_bodies = true
	_sweep.exclude = _hit_rids
	for behavior: BulletBehavior in _behaviors:
		behavior.on_fired(self)


func _exit_tree() -> void:
	for behavior: BulletBehavior in _behaviors:
		behavior.on_removed(self)


func _draw() -> void:
	for behavior: BulletBehavior in _behaviors:
		behavior.draw(self)


func _physics_process(delta: float) -> void:
	age += delta
	if parked:
		_run_behaviors(delta)
		_count_down(delta)
		return
	if GravityField.well_count > 0:
		velocity += GravityField.pull_at(global_position, true) * (GRAVITY_BEND * delta)
		rotation = velocity.angle()
		if GravityField.is_swallowed(global_position):
			retire()
			return
	if not Enemy.deflectors.is_empty():
		_deflect(delta)
	if _homing_rate > 0.0:
		_steer(delta)
	var motion: Vector2 = velocity * delta
	if _motion != null:
		motion = _motion.get_motion(self, delta)
		if is_retired():
			return
		rotation = velocity.angle()
	if not _travel(motion):
		return
	if not _behaviors.is_empty():
		_run_behaviors(delta)
	_count_down(delta)


## Deflector enemies (magnet arks) curve the bullet away while it crosses the
## ring between their inner and outer radius.
func _deflect(delta: float) -> void:
	for enemy: Enemy in Enemy.deflectors:
		if not enemy.is_deflecting():
			continue
		var data: EnemyData = enemy.data
		var offset: Vector2 = enemy.global_position - global_position
		var distance_squared: float = offset.length_squared()
		if distance_squared > data.deflect_radius * data.deflect_radius \
				or distance_squared < data.deflect_inner_radius * data.deflect_inner_radius:
			continue
		var side: float = velocity.cross(offset)
		var turn: float = deg_to_rad(data.deflect_turn_degrees) * delta
		velocity = velocity.rotated(-turn if side >= 0.0 else turn)
		rotation = velocity.angle()


func _run_behaviors(delta: float) -> void:
	for behavior: BulletBehavior in _behaviors:
		behavior.on_frame(self, delta)
		if is_retired():
			return


func _count_down(delta: float) -> void:
	if is_retired():
		return
	_lifetime -= delta
	if _lifetime > 0.0:
		return
	for behavior: BulletBehavior in _behaviors:
		if behavior.on_expire(self):
			return
	retire()


# --- For BulletBehaviors ------------------------------------------------------

func get_stats() -> ProjectileStats:
	return _stats


func has_synergy(id: StringName) -> bool:
	return _stats.synergies.has(id)


func find_behavior(kind: StringName) -> BulletBehavior:
	return _stats.find_behavior(kind)


## Hands the movement to another behaviour (null = straight line).
func set_motion(behavior: BulletBehavior) -> void:
	_motion = behavior


func set_lifetime(seconds: float) -> void:
	_lifetime = seconds


func get_hit_radius() -> float:
	return _stats.get_radius()


## Changes the size in flight: drawing and hit radius (snowball).
func set_size(size: float) -> void:
	_stats.size = size
	scale = Vector2.ONE * size
	(_sweep.shape as CircleShape2D).radius = _stats.get_radius()


## Puts the bullet somewhere else from inside on_wall() (wall portal).
func teleport(at: Vector2) -> void:
	_teleported = true
	global_position = at
	reset_physics_interpolation()


## Lets the bullet hit enemies it already hit (orbit, boomerang).
func clear_hits() -> void:
	_hit_rids.clear()
	_sweep.exclude = _hit_rids


## Stops the bullet where it is; its behaviours keep running.
func park() -> void:
	parked = true
	velocity = Vector2.ZERO


## From now on the bullet goes through every enemy, and its hits release no
## fragments (a saw cuts many times per second).
func cut_through() -> void:
	_cuts_through = true


## Releases `count` fragments around `origin`, over `fan_degrees` centred on
## the bullet's heading (360 = all around).
func spawn_fragments(origin: Vector2, count: int, fan_degrees: float) -> void:
	_spawn_fragments(origin, RID(), count, fan_degrees)


## Moves along `motion`, hitting what is in the way. Returns false if the
## bullet was destroyed.
func _travel(motion: Vector2) -> bool:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var from: Vector2 = global_position
	for i: int in MAX_HITS_PER_FRAME:
		_sweep.transform = Transform2D(0.0, from)
		_sweep.motion = motion
		var fractions: PackedFloat32Array = space.cast_motion(_sweep)
		if fractions[1] >= 1.0:
			break
		var contact: Vector2 = from + motion * fractions[1]
		var hit: Dictionary = _get_hit_at(space, contact)
		if hit.is_empty():
			break
		var collider: Object = hit["collider"]
		if _is_wall(collider):
			NeonFx.hit(contact, NeonPalette.current().primary, velocity)
			if collider.has_method(&"take_bullet"):
				collider.call(&"take_bullet", contact, _stats.damage)
			if _bounces_left <= 0:
				Sfx.play_at(&"hit_wall", contact)
				for behavior: BulletBehavior in _behaviors:
					if behavior.on_wall(self, contact):
						if _teleported:
							_teleported = false
							return true
						global_position = from + motion * fractions[0]
						return true
				retire()
				return false
			_bounces_left -= 1
			Sfx.play_at(&"ricochet", contact)
			# Stop just before the wall and send the rest of the motion back.
			var normal: Vector2 = _get_wall_normal(space, contact, motion)
			from += motion * fractions[0]
			motion = (motion * (1.0 - fractions[0])).bounce(normal)
			velocity = velocity.bounce(normal)
			rotation = velocity.angle()
			# A bounced bullet may hit the same enemies again.
			_hit_rids.clear()
			_sweep.exclude = _hit_rids
			continue
		_hit_enemy(collider, hit["rid"], contact)
		if is_retired():
			return false
		if not _cuts_through:
			if _pierce_left <= 0:
				retire()
				return false
			_pierce_left -= 1
		motion *= 1.0 - fractions[1]
		from = contact
	global_position = from + motion
	return true


## What the hit circle touches at `point`. Enemies win over walls, so a bullet
## that grazes both on the same frame still does damage.
func _get_hit_at(space: PhysicsDirectSpaceState2D, point: Vector2) -> Dictionary:
	_sweep.transform = Transform2D(0.0, point)
	_sweep.motion = Vector2.ZERO
	var hits: Array[Dictionary] = space.intersect_shape(_sweep, 4)
	var wall: Dictionary = {}
	for hit: Dictionary in hits:
		if _is_wall(hit["collider"]):
			wall = hit
		else:
			return hit
	return wall


## Normal of the wall the hit circle touches at `point`.
func _get_wall_normal(space: PhysicsDirectSpaceState2D, point: Vector2, motion: Vector2) -> Vector2:
	_sweep.transform = Transform2D(0.0, point)
	_sweep.motion = Vector2.ZERO
	_sweep.collision_mask = WORLD_MASK
	var info: Dictionary = space.get_rest_info(_sweep)
	_sweep.collision_mask = HIT_MASK
	if info.is_empty():
		return -motion.normalized()
	return info["normal"]


func _hit_enemy(collider: Object, rid: RID, contact: Vector2) -> void:
	_hit_rids.append(rid)
	_sweep.exclude = _hit_rids
	if _homing_target == collider:
		_homing_target = null
	if collider != null and collider.has_method(&"take_damage"):
		_stats.deal_hit(collider, contact)
		Sfx.play_at(&"hit", contact)
	if _stats.knockback > 0.0 and collider is Enemy:
		(collider as Enemy).push(velocity.normalized() * _stats.knockback)
	NeonFx.hit(contact, NeonPalette.current().accent, velocity)
	if _stats.chain_jumps > 0:
		ChainLightning.strike(get_parent(), contact, rid, _stats)
	if _stats.fragments > 0 and not _cuts_through:
		_spawn_fragments(contact, rid, _stats.fragments, FRAGMENT_FAN_DEGREES)
	for behavior: BulletBehavior in _behaviors:
		behavior.on_hit(self, collider, contact)


func _spawn_fragments(origin: Vector2, source: RID, count: int, fan_degrees: float) -> void:
	Sfx.play_at(&"fragment", origin)
	var shard := ProjectileStats.new()
	shard.damage = maxf(Balance.MIN_SPLIT_DAMAGE, _stats.damage * _stats.fragment_damage_ratio)
	shard.speed = _stats.speed * FRAGMENT_SPEED_RATIO
	shard.lifetime = FRAGMENT_LIFETIME
	shard.size = FRAGMENT_SIZE
	var fan: float = deg_to_rad(fan_degrees)
	# A full circle spreads evenly; a fan puts bullets on both edges.
	var step: float = fan / count if fan_degrees >= 360.0 else fan / maxf(1.0, count - 1.0)
	var angle: float = velocity.angle()
	if count > 1 and fan_degrees < 360.0:
		angle -= fan * 0.5
	for i: int in count:
		var fragment: PlayerProjectile = create()
		fragment.setup_with_stats(origin, Vector2.from_angle(angle), shard)
		if source.is_valid():
			fragment.ignore(source)
		# Deferred: never add bodies to the tree in the middle of a physics query.
		get_parent().add_child.call_deferred(fragment)
		angle += step


## Homing: turns the velocity toward the current target, at most
## _homing_rate radians per second, and looks for a new target when needed.
func _steer(delta: float) -> void:
	_retarget_left -= delta
	# Checked first: a freed target cannot even be passed as a Node2D.
	if not is_instance_valid(_homing_target) or not _is_valid_target(_homing_target):
		_homing_target = null
		if _retarget_left <= 0.0:
			_retarget_left = RETARGET_INTERVAL
			_homing_target = _find_target()
	if _homing_target == null:
		return
	var offset: Vector2 = _homing_target.global_position - global_position
	var distance: float = maxf(offset.length(), 1.0)
	var rate: float = maxf(_homing_rate, HOMING_CLOSE_TURN * velocity.length() / distance)
	var current: float = velocity.angle()
	var turn: float = clampf(angle_difference(current, offset.angle()), -rate * delta, rate * delta)
	velocity = velocity.rotated(turn)
	rotation = velocity.angle()


## Nearest enemy in range that is not behind the bullet.
func _find_target() -> Node2D:
	if _seek == null:
		_seek = PhysicsShapeQueryParameters2D.new()
		var circle := CircleShape2D.new()
		circle.radius = HOMING_RANGE
		_seek.shape = circle
		_seek.collision_mask = ENEMY_MASK
		_seek.collide_with_areas = true
		_seek.collide_with_bodies = true
	_seek.transform = Transform2D(0.0, global_position)
	_seek.exclude = _hit_rids
	var heading: Vector2 = velocity.normalized()
	var best: Node2D = null
	var best_distance: float = INF
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(_seek, 16):
		var candidate: Node2D = hit["collider"] as Node2D
		# Neutral ships (the merchant) are only hit on purpose, never chased.
		if candidate == null or candidate.is_in_group(&"neutral"):
			continue
		var offset: Vector2 = candidate.global_position - global_position
		if offset.normalized().dot(heading) < 0.0:
			continue
		var distance: float = offset.length_squared()
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _is_valid_target(target: Variant) -> bool:
	# Variant: a freed target cannot be passed as a Node2D.
	# Pooled enemies are hidden: a hidden target is gone.
	return is_instance_valid(target) and target.is_visible_in_tree()


static func _is_wall(collider: Object) -> bool:
	var body: CollisionObject2D = collider as CollisionObject2D
	return body != null and (body.collision_layer & WORLD_MASK) != 0
