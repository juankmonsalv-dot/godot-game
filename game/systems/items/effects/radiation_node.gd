class_name RadiationNode
extends ItemEffectNode
## Runtime of RadiationEffect: ticks only while a wave is running.

var _wait: float = 0.0


func _setup() -> void:
	set_process(false)
	if spawner == null:
		return
	spawner.wave_started.connect(_on_wave_started)
	spawner.wave_cleared.connect(_on_wave_cleared)


func _on_wave_started(_wave: WaveData) -> void:
	_wait = (effect as RadiationEffect).interval
	set_process(true)


func _on_wave_cleared(_wave: WaveData) -> void:
	set_process(false)


func _process(delta: float) -> void:
	if not spawner.is_running:
		set_process(false)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var data: RadiationEffect = effect as RadiationEffect
	_wait += maxf(0.1, data.interval)
	spawner.damage_all_enemies(data.damage, true, data.lethal)
