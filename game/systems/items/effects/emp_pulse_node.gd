class_name EmpPulseNode
extends ItemEffectNode
## Runtime of EmpPulseEffect: changes WaveSpawner.enemy_speed_factor for a
## while and draws an expanding ring from the ship.

const RING_TIME: float = 0.6
const RING_RADIUS: float = 900.0

var time_left: float = 0.0

var _applied_factor: float = 1.0
var _ring: PulseRing


func _setup() -> void:
	set_process(false)
	if spawner == null:
		return
	spawner.wave_started.connect(_on_wave_started)
	spawner.wave_cleared.connect(_on_wave_ended.unbind(1))
	_ring = PulseRing.new()
	_ring.color = (effect as EmpPulseEffect).color
	_ring.top_level = true
	_ring.hide()
	add_child(_ring)


func is_active() -> bool:
	return _applied_factor != 1.0


func _on_wave_started(_wave: WaveData) -> void:
	var data: EmpPulseEffect = effect as EmpPulseEffect
	_restore()
	_applied_factor = data.speed_factor if data.speed_factor > 0.0 else 1.0
	spawner.enemy_speed_factor *= _applied_factor
	time_left = data.duration
	_ring.global_position = player.global_position
	_ring.progress = 0.0
	_ring.show()
	set_process(true)


func _on_wave_ended() -> void:
	_restore()
	set_process(false)
	_ring.hide()


func _process(delta: float) -> void:
	time_left -= delta
	if _ring.visible:
		_ring.progress += delta / RING_TIME
		_ring.visible = _ring.progress < 1.0
		_ring.queue_redraw()
	if time_left <= 0.0:
		_restore()
		if not _ring.visible:
			set_process(false)


func _restore() -> void:
	if _applied_factor != 1.0 and spawner != null:
		spawner.enemy_speed_factor /= _applied_factor
	_applied_factor = 1.0


func _exit_tree() -> void:
	_restore()


class PulseRing:
	extends Node2D

	var color: Color = Color.WHITE
	var progress: float = 0.0

	func _draw() -> void:
		var faded := Color(color, 1.0 - progress)
		draw_arc(Vector2.ZERO, RING_RADIUS * progress, 0.0, TAU, 64, faded, 6.0)
