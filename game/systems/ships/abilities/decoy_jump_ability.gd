class_name DecoyJumpAbility
extends ShipAbility
## Fantasma "Salto y señuelo": teleports towards the aimed point and leaves a
## copy behind. The enemies after the ship go for the copy until it blows up
## (ShipDecoy).

const STEP: float = 16.0
## Free space around the ship where it lands.
const CLEARANCE: float = 20.0
## How far inside the arena walls the run keeps spawn_bounds (run_state.gd SPAWN_MARGIN).
const WALL_MARGIN: float = 48.0

@export var max_distance: float = 320.0
@export var decoy_seconds: float = 2.0
## Already in the ×3 scale (Balance.DAMAGE_UNIT).
@export var damage: int = 90
@export var radius: float = 130.0


func activate(controller: ShipAbilityController) -> bool:
	var player: Player = controller.player
	if player == null or player.get_parent() == null:
		return false
	var from: Vector2 = player.global_position
	var target: Vector2 = find_landing(player, controller.spawner)
	if from.distance_to(target) < STEP:
		return false
	var decoy := ShipDecoy.new()
	decoy.setup(player, controller.spawner, self)
	player.get_parent().add_child(decoy)
	decoy.global_position = from
	decoy.global_rotation = player.global_rotation
	player.global_position = target
	player.reset_physics_interpolation()
	return true


## The aimed point, at most max_distance away, inside the arena and off the rocks.
func find_landing(player: Player, spawner: WaveSpawner) -> Vector2:
	var from: Vector2 = player.global_position
	var offset: Vector2 = player.aim_direction.normalized() * max_distance
	if offset == Vector2.ZERO:
		offset = player.get_global_mouse_position() - from
	var target: Vector2 = from + offset.limit_length(max_distance)
	if spawner != null:
		# Wall to wall: next to a wall the ship is out of spawn_bounds, and must not jump through it.
		var walls: Rect2 = spawner.spawn_bounds.grow(WALL_MARGIN)
		if walls.has_point(from):
			var room: Rect2 = walls.grow(-CLEARANCE)
			target = target.clamp(room.position, room.end)
	var circle := CircleShape2D.new()
	circle.radius = CLEARANCE
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var direction: Vector2 = from.direction_to(target)
	var distance: float = from.distance_to(target)
	while distance >= STEP:
		query.transform = Transform2D(0.0, from + direction * distance)
		if space.intersect_shape(query, 1).is_empty():
			return from + direction * distance
		distance -= STEP
	return from
