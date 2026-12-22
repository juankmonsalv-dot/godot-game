class_name StarForgeEffect
extends ItemEffect
## Forja estelar: kills make free items. The run gives them out at the end of
## the floor (ItemInventory.forged_items).

@export var kills_per_item: int = 60
@export var color: Color = Color(1.0, 0.69, 0.18)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var kills: int = 0


	func _setup() -> void:
		if spawner != null:
			spawner.enemy_died.connect(_on_enemy_died)


	func _on_enemy_died(_enemy_data: EnemyData, _at: Vector2, killed_by_player: bool) -> void:
		if not killed_by_player:
			return
		kills += 1
		var data: StarForgeEffect = effect as StarForgeEffect
		if kills < data.kills_per_item:
			return
		kills = 0
		inventory.forged_items += 1
		show_popup("¡Objeto forjado!", data.color)
		play_item_sound(&"item_star_forge")
