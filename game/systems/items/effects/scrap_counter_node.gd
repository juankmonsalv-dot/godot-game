class_name ScrapCounterNode
extends ItemEffectNode
## Runtime of ScrapCounterEffect.

var pieces: int = 0


func _setup() -> void:
	if inventory.scrap_field != null:
		inventory.scrap_field.pieces_collected.connect(_on_pieces_collected)


func _on_pieces_collected(count: int) -> void:
	var data: ScrapCounterEffect = effect as ScrapCounterEffect
	if data.pieces_per_trigger <= 0 or player.is_dead:
		return
	pieces += count
	while pieces >= data.pieces_per_trigger:
		pieces -= data.pieces_per_trigger
		_trigger(data)


func _trigger(data: ScrapCounterEffect) -> void:
	if data.energy > 0.0 and card_hand != null:
		card_hand.add_energy(data.energy)
		show_popup("+%s energía" % str(data.energy), data.color)
	if data.heal > 0 and player.hp < player.max_hp:
		player.heal(data.heal)
		show_popup("+%d" % data.heal, data.color)
