class_name HullPaymentEffect
extends ItemEffect
## Pacto de sangre: without enough energy, cards are paid with hull and their
## effects are applied again. The rules (never the last point, no repair
## cards) live in CardHand.can_pay_with_hull().

@export var hull_cost: int = 60
@export var extra_plays: int = 1
@export var color: Color = Color(0.95, 0.2, 0.3, 1.0)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode


	func _setup() -> void:
		if card_hand == null:
			return
		var data: HullPaymentEffect = effect as HullPaymentEffect
		# Duplicated item: same price, one more repeat.
		card_hand.hull_payment = maxi(card_hand.hull_payment, data.hull_cost)
		card_hand.hull_payment_extra_plays += data.extra_plays
		card_hand.add_energy(0.0)
		card_hand.card_paid_with_hull.connect(_on_card_paid_with_hull)


	func _on_card_paid_with_hull(card: CardData, _slot: int) -> void:
		play_item_sound(&"ship_ability_blood_pact")
		show_popup("%s ×%d" % [card.display_name, 1 + card_hand.hull_payment_extra_plays],
				(effect as HullPaymentEffect).color)
