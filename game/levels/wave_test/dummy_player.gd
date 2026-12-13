extends Area2D
## Stand-in for the real ship, only for testing waves. Moves with WASD (physical keys).
## Collision: layer 1 (player).

signal damaged(health: int)

@export var speed: float = 300.0
@export var radius: float = 16.0

var health: int = 10


func _physics_process(delta: float) -> void:
	var direction: Vector2 = Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	position += direction.normalized() * speed * delta


func take_damage(amount: int) -> void:
	health -= amount
	damaged.emit(health)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(0.4, 1.0, 0.5))
