class_name BountyNode
extends ItemEffectNode
## Runtime of BountyEffect. Counts enemy_spawned and marks the chosen one.
## Enemies that expire on their own (mines) are skipped: they could never pay.

var target: Enemy

var _countdown: int = -1
var _rng := RandomNumberGenerator.new()


func _setup() -> void:
	_rng.randomize()
	if spawner == null:
		return
	spawner.wave_started.connect(_on_wave_started)
	spawner.enemy_spawned.connect(_on_enemy_spawned)


func _on_wave_started(wave: WaveData) -> void:
	_release_target()
	var data: BountyEffect = effect as BountyEffect
	var window: int = maxi(1, floori(float(wave.get_total_enemies()) * data.pick_window))
	_countdown = _rng.randi_range(0, window - 1)


func _on_enemy_spawned(enemy: Enemy) -> void:
	if _countdown < 0 or enemy.data.lifetime > 0.0:
		return
	if _countdown > 0:
		_countdown -= 1
		return
	_countdown = -1
	target = enemy
	enemy.is_marked = true
	enemy.died.connect(_on_target_died, CONNECT_ONE_SHOT)


func _on_target_died(enemy: Enemy, killed_by_player: bool) -> void:
	var was_marked: bool = enemy.is_marked
	enemy.is_marked = false
	target = null
	if not was_marked or not killed_by_player:
		return
	var data: BountyEffect = effect as BountyEffect
	if inventory.scrap_field != null:
		inventory.scrap_field.drop(enemy.global_position, data.scrap_pieces)
	show_popup("¡Recompensa!", data.color)


## A wave ended without the target dying (boss killed, game over): forget it.
func _release_target() -> void:
	if is_instance_valid(target):
		target.is_marked = false
		if target.died.is_connected(_on_target_died):
			target.died.disconnect(_on_target_died)
	target = null
