class_name SpikedBumperEffect
extends ItemEffect
## Parachoques de púas: an enemy that crashes into the ship drops its scrap and
## the spikes hurt the ones around it. (Enemies always break on contact.)

@export var damage: int = 150
@export var radius: float = 120.0
@export var scrap: int = 1
@export var color: Color = Color(1.0, 0.75, 0.13)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	## Ship radius plus some slack for the frame in which they touch.
	const REACH: float = 34.0


	func _setup() -> void:
		if spawner != null:
			spawner.enemy_died.connect(_on_enemy_died)


	func _on_enemy_died(enemy_data: EnemyData, at: Vector2, killed_by_player: bool) -> void:
		# A crash is the only death next to the ship that is not a kill.
		if killed_by_player or player.is_dead \
				or at.distance_to(player.global_position) > enemy_data.radius + REACH:
			return
		var data: SpikedBumperEffect = effect as SpikedBumperEffect
		if inventory.scrap_field != null:
			inventory.scrap_field.drop(at, data.scrap)
		Shockwave.blast(spawner, player.get_parent(), player.global_position, data.radius, data.damage, false, data.color)
		play_item_sound(&"item_spiked_bumper")
