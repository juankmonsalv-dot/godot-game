class_name SalvageDroneEffect
extends ItemEffect
## Dron chatarrero: a drone flies to the scrap and collects it for the player.

@export var speed: float = 420.0
@export var pickup_radius: float = 22.0
@export var pieces_per_repair: int = 25
@export var color: Color = Color(0.5, 0.88, 0.48)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	const IDLE_RADIUS: float = 60.0
	const TURN_RATE: float = 10.0

	var drone: Drone
	## Pieces brought since the last repair.
	var brought: int = 0
	var _angle: float = 0.0


	func _setup() -> void:
		if inventory.scrap_field == null:
			set_physics_process(false)
			return
		drone = Drone.new()
		player.get_parent().add_child.call_deferred(drone)
		drone.position = player.position


	func _physics_process(delta: float) -> void:
		if not is_instance_valid(drone) or not drone.is_inside_tree():
			return
		var data: SalvageDroneEffect = effect as SalvageDroneEffect
		drone.visible = not player.is_dead
		if player.is_dead:
			return
		_angle += delta * 2.0
		var goal: Vector2 = inventory.scrap_field.get_nearest_piece(drone.global_position)
		if goal == Vector2.INF:
			goal = player.global_position + Vector2.from_angle(_angle) * IDLE_RADIUS
		if drone.global_position.distance_squared_to(goal) > 1.0:
			drone.rotation = lerp_angle(drone.rotation, drone.global_position.angle_to_point(goal), minf(1.0, TURN_RATE * delta))
		drone.global_position = drone.global_position.move_toward(goal, data.speed * delta)
		var picked: int = inventory.scrap_field.collect_near(drone.global_position, data.pickup_radius)
		if picked <= 0:
			return
		Sfx.play_at(&"item_salvage_drone", drone.global_position)
		brought += picked
		while brought >= data.pieces_per_repair:
			brought -= data.pieces_per_repair
			if player.hp < player.max_hp:
				player.heal(Balance.HULL_UNIT)
				show_popup("+1", data.color)


	func _exit_tree() -> void:
		if is_instance_valid(drone):
			drone.queue_free()


	class Drone:
		extends Node2D

		func _init() -> void:
			z_index = 4
			texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

		func _draw() -> void:
			PropSprites.get_art("item_props", &"salvage_drone").draw(self)
