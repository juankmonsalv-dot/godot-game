class_name PlayerProjectile
extends Area2D
## Straight-flying projectile. Damages the first target that has `take_damage(amount: int)`.

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 1
var _lifetime: float = 1.0
var _spent: bool = false


func setup(start_position: Vector2, direction: Vector2, speed: float, damage: int, lifetime: float) -> void:
	global_position = start_position
	rotation = direction.angle()
	_velocity = direction * speed
	_damage = damage
	_lifetime = lifetime


func _ready() -> void:
	body_entered.connect(_on_hit)
	area_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	position += _velocity * delta
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()


func _on_hit(target: Node2D) -> void:
	if _spent or not target.has_method(&"take_damage"):
		return
	_spent = true
	target.call(&"take_damage", _damage)
	queue_free()
