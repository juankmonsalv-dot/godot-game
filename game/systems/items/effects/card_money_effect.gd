class_name CardMoneyEffect
extends ItemEffect
## Taxímetro: every card played pays money.

@export var money: int = 1


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		if card_hand != null:
			card_hand.card_played.connect(_on_card_played)


	func _on_card_played(_card: CardData, _slot: int) -> void:
		add_money((effect as CardMoneyEffect).money)
		play_item_sound(&"item_taximeter")
