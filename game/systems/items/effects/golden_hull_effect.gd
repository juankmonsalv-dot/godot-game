class_name GoldenHullEffect
extends ItemEffect
## Casco de oro: a hit takes money instead of hull while the player can pay.

@export var price: int = 25
@export var color: Color = Color(1.0, 0.78, 0.18)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		player.damage_filters.append(_filter)


	func _filter(amount: int) -> int:
		var data: GoldenHullEffect = effect as GoldenHullEffect
		var game_state: Node = get_node_or_null(^"/root/GameState")
		if game_state == null or int(game_state.get(&"money")) < data.price:
			return amount
		add_money(-data.price)
		show_popup("-%d de dinero" % data.price, data.color)
		play_item_sound(&"item_golden_hull")
		return 0


	func _exit_tree() -> void:
		if is_instance_valid(player):
			player.damage_filters.erase(_filter)
