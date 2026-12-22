class_name FreeFirstCardEffect
extends ItemEffect
## Perforadora: the first card of each floor costs no energy.

@export var free_cards: int = 1


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	## Free cards this item gave on this floor (taken back when it ends).
	var _given: int = 0


	func _setup() -> void:
		if spawner == null or card_hand == null:
			return
		spawner.wave_started.connect(_on_wave_started)
		spawner.wave_cleared.connect(_on_wave_cleared)
		card_hand.card_played.connect(_on_card_played)


	func _on_wave_started(_wave: WaveData) -> void:
		_take_back()
		_given = (effect as FreeFirstCardEffect).free_cards
		card_hand.free_plays += _given


	func _on_card_played(_card: CardData, _slot: int) -> void:
		if _given > card_hand.free_plays:
			_given = card_hand.free_plays
			play_item_sound(&"item_ticket_punch")


	func _on_wave_cleared(_wave: WaveData) -> void:
		_take_back()


	func _take_back() -> void:
		if _given > 0:
			card_hand.free_plays -= mini(_given, card_hand.free_plays)
		_given = 0
