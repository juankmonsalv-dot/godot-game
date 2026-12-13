class_name CardEchoNode
extends ItemEffectNode
## Runtime of CardEchoEffect. The count carries over between floors.

## Cards played since the last echo.
var count: int = 0


func _setup() -> void:
	if card_hand != null:
		card_hand.card_played.connect(_on_card_played)


func _on_card_played(card: CardData, _slot: int) -> void:
	var data: CardEchoEffect = effect as CardEchoEffect
	count += 1
	if count < maxi(1, data.every_n):
		return
	count = 0
	# Played directly: no energy, no discard and no card_played, so an echo
	# never counts towards the next one.
	card.play(player, card_hand.get_buffs())
	show_popup("Eco: %s" % card.display_name, data.color)
