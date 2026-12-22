class_name CleanFloorMoneyEffect
extends ItemEffect
## Medalla de vuelo: money for clearing a floor without losing hull.

@export var money: int = 15
@export var color: Color = Color(1.0, 0.82, 0.3)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var _last_hp: int = 0
	var _clean: bool = false


	func _setup() -> void:
		if spawner == null:
			return
		_last_hp = player.hp
		player.hp_changed.connect(_on_hp_changed)
		spawner.wave_started.connect(_on_wave_started)
		spawner.wave_cleared.connect(_on_wave_cleared)


	func _on_wave_started(_wave: WaveData) -> void:
		_clean = true


	func _on_hp_changed(hp: int, _max_hp: int) -> void:
		if hp < _last_hp:
			_clean = false
		_last_hp = hp


	func _on_wave_cleared(_wave: WaveData) -> void:
		if not _clean or player.is_dead:
			return
		_clean = false
		var data: CleanFloorMoneyEffect = effect as CleanFloorMoneyEffect
		add_money(data.money)
		show_popup("Vuelo limpio +%d" % data.money, data.color)
		play_item_sound(&"item_flight_medal")
