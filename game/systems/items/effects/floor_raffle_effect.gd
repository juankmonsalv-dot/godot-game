class_name FloorRaffleEffect
extends ItemEffect
## Boleto premiado: a raffle after every floor.

@export_range(0.0, 1.0) var chance: float = 0.25
@export var money: int = 20
@export var color: Color = Color(1.0, 0.18, 0.42)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		if spawner != null:
			spawner.wave_cleared.connect(_draw_ticket.unbind(1))


	func _draw_ticket() -> void:
		var data: FloorRaffleEffect = effect as FloorRaffleEffect
		if randf() >= data.chance:
			return
		add_money(data.money)
		show_popup("¡Premio! +%d de dinero" % data.money, data.color)
		play_item_sound(&"item_prize_ticket")
