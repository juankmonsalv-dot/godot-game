class_name EnergyShieldNode
extends ItemEffectNode
## Runtime of EnergyShieldEffect: a damage filter on the ship and a ring that
## shows while the shield is charged.

const RING_RADIUS: float = 30.0
const RING_WIDTH: float = 2.5

var charges: int = 0

var _ring: ShieldRing


func _setup() -> void:
	var data: EnergyShieldEffect = effect as EnergyShieldEffect
	_ring = ShieldRing.new()
	_ring.color = data.color
	_ring.radius = RING_RADIUS
	_ring.width = RING_WIDTH
	player.add_child(_ring)
	# First in line: a blocked hit never reaches softer filters (last spark).
	player.damage_filters.push_front(_filter_damage)
	if spawner != null:
		spawner.wave_started.connect(_on_wave_started)
	recharge()


func recharge() -> void:
	charges = (effect as EnergyShieldEffect).blocks_per_floor
	_ring.visible = charges > 0


func _filter_damage(amount: int) -> int:
	if charges <= 0:
		return amount
	charges -= 1
	_ring.visible = charges > 0
	show_popup("Escudo", (effect as EnergyShieldEffect).color)
	return 0


func _on_wave_started(_wave: WaveData) -> void:
	recharge()


func _exit_tree() -> void:
	if is_instance_valid(player):
		player.damage_filters.erase(_filter_damage)
		if is_instance_valid(_ring):
			_ring.queue_free()


class ShieldRing:
	extends Node2D

	var color: Color = Color.WHITE
	var radius: float = 30.0
	var width: float = 2.0

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(color, 0.12))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, color, width, true)
