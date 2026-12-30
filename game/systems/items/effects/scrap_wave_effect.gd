class_name ScrapWaveEffect
extends ItemEffect
## Compactadora: every few scrap pieces, a damaging wave around the ship.

@export var every_pieces: int = 12
@export var damage: int = 90
@export var radius: float = 190.0
@export var color: Color = Color(1.0, 0.6, 0.24)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var count: int = 0


	func _setup() -> void:
		if inventory.scrap_field != null:
			inventory.scrap_field.pieces_collected.connect(_on_pieces_collected)


	func _on_pieces_collected(pieces: int) -> void:
		# With no enemies around the count waits full, so no wave is wasted.
		var data: ScrapWaveEffect = effect as ScrapWaveEffect
		count += pieces
		if count < data.every_pieces:
			return
		if spawner == null or not spawner.is_running or player.is_dead:
			count = data.every_pieces
			return
		count %= data.every_pieces
		Shockwave.blast(spawner, player.get_parent(), player.global_position, data.radius, data.damage, false, data.color)
		play_item_sound(&"item_scrap_compactor")
