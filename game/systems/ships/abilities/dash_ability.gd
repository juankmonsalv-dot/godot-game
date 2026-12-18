class_name DashAbility
extends ShipAbility
## Caza: a burst of speed where the ship is moving (or facing, when still),
## intangible for a moment so it can dash through bullets.

@export var dash_speed: float = 1000.0
@export var intangible_seconds: float = 0.25


func activate(controller: ShipAbilityController) -> bool:
	var player: Player = controller.player
	if player == null:
		return false
	var direction: Vector2 = Input.get_vector(Player.ACTION_LEFT, Player.ACTION_RIGHT,
			Player.ACTION_UP, Player.ACTION_DOWN)
	if direction == Vector2.ZERO:
		direction = Vector2.from_angle(player.global_rotation)
	player.velocity = direction.normalized() * dash_speed
	if intangible_seconds > 0.0:
		player.make_intangible(intangible_seconds)
	return true
