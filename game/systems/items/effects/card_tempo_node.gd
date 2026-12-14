class_name CardTempoNode
extends ItemEffectNode
## Runtime of CardTempoEffect. The buffs live in the hand's StatBuffs, so they
## expire on their own and are cleared at the end of the floor.


func _setup() -> void:
	if card_hand != null:
		card_hand.card_played.connect(_on_card_played)


func _on_card_played(_card: CardData, _slot: int) -> void:
	var data: CardTempoEffect = effect as CardTempoEffect
	card_hand.get_buffs().add_buff(player, data.stat, data.flat, data.percent, data.duration)
	show_popup("+%d %%" % roundi(data.percent * 100.0), data.color)
