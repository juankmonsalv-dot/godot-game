class_name BouncyBallEffect
extends ItemEffect
## Pelota de goma: every few shots the ship also throws a giant ball that
## bounces off walls and enemies, harder each time.

@export var shots: int = 6
@export var bounces: int = 6
## Damage of the first hit relative to a bullet, and what each bounce adds.
@export var damage_ratio: float = 1.5
@export var bonus_per_bounce: float = 0.2
@export var speed: float = 620.0
@export var radius: float = 24.0
@export var lifetime: float = 7.0
@export var color: Color = Color(1.0, 0.18, 0.42)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var count: int = 0


	func _setup() -> void:
		player.shot_fired.connect(_on_shot)
		player.hit_dealt.connect(_on_laser_hit)


	func _on_shot() -> void:
		count += 1
		if count >= (effect as BouncyBallEffect).shots:
			count = 0
			throw_ball()


	## The laser never emits shot_fired: its hits count as shots.
	func _on_laser_hit(_target: Node2D, _at: Vector2, _amount: float, _critical: bool) -> void:
		if not player.bullet_weapon_enabled:
			_on_shot.call_deferred()


	func throw_ball() -> Ball:
		var data: BouncyBallEffect = effect as BouncyBallEffect
		var ball := Ball.new()
		ball.data = data
		ball.stats = player.get_projectile_stats()
		ball.bounces_left = data.bounces + ball.stats.bounces
		ball.velocity = Vector2.from_angle(player.global_rotation) * data.speed
		ball.position = player.position
		player.get_parent().add_child(ball)
		play_item_sound(&"item_rubber_ball")
		return ball


class Ball:
	extends Node2D

	const WORLD_MASK: int = 1 << 4

	var data: BouncyBallEffect
	var stats: ProjectileStats
	var velocity: Vector2
	var bounces_left: int = 6
	## Bounces made so far.
	var bounced: int = 0
	var age: float = 0.0
	## Not hit twice in a row: the ball would rattle inside it.
	var _last: Node2D
	var _ray := PhysicsRayQueryParameters2D.new()

	func _init() -> void:
		z_index = 3
		_ray.collision_mask = WORLD_MASK

	func _physics_process(delta: float) -> void:
		age += delta
		if age >= data.lifetime:
			queue_free()
			return
		var step: Vector2 = velocity * delta
		_ray.from = global_position
		_ray.to = global_position + step + velocity.normalized() * data.radius
		var wall: Dictionary = get_world_2d().direct_space_state.intersect_ray(_ray)
		if not wall.is_empty():
			if wall["collider"].has_method(&"take_bullet"):
				wall["collider"].call(&"take_bullet", wall["position"], stats.damage * get_ratio())
			var normal: Vector2 = wall["normal"]
			_last = null
			_bounce(normal if normal != Vector2.ZERO else -velocity.normalized())
			return
		global_position += step
		rotation += delta * 9.0
		var body := Rect2(global_position, Vector2.ZERO).grow(data.radius)
		for target: Node2D in BulletArea.in_rect(self, body, 4):
			if target == _last:
				continue
			_last = target
			stats.deal_hit(target, global_position, get_ratio())
			NeonFx.hit(global_position, data.color, velocity)
			var away: Vector2 = target.global_position.direction_to(global_position)
			_bounce(away if away != Vector2.ZERO else -velocity.normalized())
			return

	func get_ratio() -> float:
		return data.damage_ratio * (1.0 + data.bonus_per_bounce * bounced)

	func _bounce(normal: Vector2) -> void:
		if bounces_left <= 0:
			NeonFx.ring(global_position, data.color, data.radius * 2.0)
			queue_free()
			return
		bounces_left -= 1
		bounced += 1
		if velocity.dot(normal) < 0.0:
			velocity = velocity.bounce(normal)
		Sfx.play_at(&"ricochet", global_position)

	func _draw() -> void:
		var paper := Color(0.96, 0.9, 0.77)
		draw_circle(Vector2.ZERO, data.radius * 1.3, Color(data.color, 0.2))
		draw_circle(Vector2.ZERO, data.radius, data.color)
		for k: int in 3:
			var from: float = TAU * k / 3.0
			draw_colored_polygon([Vector2.ZERO, Vector2.from_angle(from) * data.radius,
					Vector2.from_angle(from + 0.35) * data.radius, Vector2.from_angle(from + 0.7) * data.radius], paper)
		draw_circle(Vector2.ZERO, data.radius * 0.3, Color(1.0, 0.78, 0.3))
