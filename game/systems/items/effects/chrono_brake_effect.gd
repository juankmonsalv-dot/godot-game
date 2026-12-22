class_name ChronoBrakeEffect
extends ItemEffect
## Freno temporal: after a hit, enemies and every enemy bullet go slower.

@export_range(0.05, 1.0) var speed_factor: float = 0.5
@export var duration: float = 3.0
@export var color: Color = Color(0.35, 0.82, 1.0)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	## Factor on the spawner right now (1 = none), undone exactly by _slow(1.0).
	var applied: float = 1.0
	var time_left: float = 0.0
	var _last_hp: int = 0


	func _setup() -> void:
		set_process(false)
		if spawner == null:
			return
		_last_hp = player.hp
		player.hp_changed.connect(_on_hp_changed)
		spawner.wave_cleared.connect(_end.unbind(1))


	func _on_hp_changed(hp: int, _max_hp: int) -> void:
		var lost: bool = hp < _last_hp
		_last_hp = hp
		if not lost or hp <= 0 or not spawner.is_running:
			return
		var data: ChronoBrakeEffect = effect as ChronoBrakeEffect
		time_left = data.duration
		_slow(data.speed_factor)
		set_process(true)
		Shockwave.blast(null, player.get_parent(), player.global_position, 420.0, 0, false, data.color, false)
		play_item_sound(&"item_chrono_brake")


	func _process(delta: float) -> void:
		time_left -= delta
		if time_left <= 0.0:
			_end()


	func _end() -> void:
		set_process(false)
		_slow(1.0)


	func _slow(factor: float) -> void:
		if factor == applied:
			return
		spawner.enemy_speed_factor *= factor / applied
		spawner.enemy_projectile_speed_factor *= factor / applied
		applied = factor
