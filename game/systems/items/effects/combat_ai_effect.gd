class_name CombatAiEffect
extends ItemEffect
## IA de combate: plays a random card of the hand for free every few seconds.

@export var interval: float = 12.0
@export var color: Color = Color(0.3, 1.0, 0.7)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var time_left: float = 0.0
	var rng := RandomNumberGenerator.new()


	func _setup() -> void:
		rng.randomize()
		time_left = (effect as CombatAiEffect).interval
		if spawner == null or card_hand == null:
			set_process(false)


	func _process(delta: float) -> void:
		if not spawner.is_running or player.is_dead:
			return
		time_left -= delta
		if time_left > 0.0:
			return
		var slots: Array[int] = []
		for slot: int in card_hand.hand.size():
			if card_hand.hand[slot] != null and not card_hand.is_slot_jammed(slot):
				slots.append(slot)
		if slots.is_empty():
			time_left = 0.5
			return
		var data: CombatAiEffect = effect as CombatAiEffect
		time_left = data.interval
		var chosen: int = slots[rng.randi_range(0, slots.size() - 1)]
		var card: CardData = card_hand.hand[chosen]
		if card_hand.play_free(chosen):
			show_popup("IA: %s" % card.display_name, data.color)
			play_item_sound(&"item_combat_ai")
