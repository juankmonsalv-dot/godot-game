class_name EventHorizonNode
extends ItemEffectNode
## Runtime of EventHorizonEffect: the recharge and a thin ring around the ship
## that closes as it fills up.

## Seconds between looks at the bullets around the ship.
const CHECK_INTERVAL: float = 0.1
const RING_RADIUS: float = 46.0

var time_left: float = 0.0

var _check_left: float = 0.0
var _ring: ChargeRing


func _setup() -> void:
	_ring = ChargeRing.new()
	_ring.color = (effect as EventHorizonEffect).color
	_ring.z_index = -1
	player.add_child(_ring)


func is_ready() -> bool:
	return time_left <= 0.0


func _physics_process(delta: float) -> void:
	if spawner == null or player == null or player.is_dead:
		return
	var data: EventHorizonEffect = effect as EventHorizonEffect
	time_left = maxf(0.0, time_left - delta)
	_ring.set_charge(1.0 - time_left / data.cooldown)
	_check_left -= delta
	if not is_ready() or _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var pool: EnemyProjectilePool = spawner.get_projectile_pool()
	if pool != null and pool.count_in_radius(player.global_position, data.absorb_radius) >= data.min_bullets:
		_swallow(pool, data)


func _swallow(pool: EnemyProjectilePool, data: EventHorizonEffect) -> void:
	var eaten: int = pool.clear_in_radius(player.global_position, data.absorb_radius)
	var damage: int = data.base_damage + data.damage_per_bullet * mini(eaten, data.max_bullets)
	time_left = data.cooldown
	Shockwave.blast(spawner, player.get_parent(), player.global_position, data.blast_radius, damage, false, data.color)
	play_item_sound(&"item_event_horizon")
	show_popup("%d balas absorbidas" % eaten, data.color.lightened(0.4))


class ChargeRing:
	extends Node2D

	var color: Color = Color.WHITE
	var _charge: float = -1.0

	func set_charge(value: float) -> void:
		if not is_equal_approx(value, _charge):
			_charge = value
			queue_redraw()

	func _draw() -> void:
		var full: bool = _charge >= 1.0
		draw_arc(Vector2.ZERO, RING_RADIUS, -PI * 0.5, -PI * 0.5 + TAU * maxf(_charge, 0.02), 40,
				Color(color, 0.75 if full else 0.35), 3.0 if full else 2.0)
