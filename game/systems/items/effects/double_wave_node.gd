class_name DoubleWaveNode
extends ItemEffectNode
## Runtime of DoubleWaveEffect. Adds repeats to the spawner and, when one
## happens, raises the inventory's reward multipliers until the next floor
## starts (run.gd reads them when the floor ends).

var _boosted: bool = false


func _setup() -> void:
	if spawner == null:
		return
	var data: DoubleWaveEffect = effect as DoubleWaveEffect
	spawner.extra_timeline_runs += data.extra_waves
	spawner.wave_started.connect(_on_wave_started)
	spawner.wave_repeated.connect(_on_wave_repeated)


func _on_wave_started(_wave: WaveData) -> void:
	_set_boost(false)


func _on_wave_repeated(_wave: WaveData, wave_number: int) -> void:
	_set_boost(true)
	show_popup("¡Oleada %d!" % wave_number, (effect as DoubleWaveEffect).color)


func is_boosted() -> bool:
	return _boosted


func _set_boost(on: bool) -> void:
	if on == _boosted:
		return
	_boosted = on
	var factor: float = (effect as DoubleWaveEffect).reward_multiplier
	if not on:
		factor = 1.0 / factor
	inventory.money_multiplier *= factor
	inventory.minerals_multiplier *= factor
