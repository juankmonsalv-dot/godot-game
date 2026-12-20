class_name EnemyMounts
extends RefCounted
## Enemies that ride on another one (dreadnought turrets). The host asks the
## spawner for its riders when it appears (Enemy.mounts_requested); each rider
## then follows the host, aims and fires on its own, and can be shot down
## alone. When a rider falls, the others fire faster; when the host falls,
## its riders fall with it. State for both roles lives here.

## The enemy this belongs to.
var e: Enemy
## The enemy it rides on (null = not a rider).
var host: Enemy
## Where it sits on the host, in the host's local space.
var offset: Vector2 = Vector2.ZERO
## Riders on this enemy (host role).
var riders: Array[Enemy] = []


func _init(enemy: Enemy) -> void:
	e = enemy


func reset() -> void:
	host = null
	riders.clear()
	e.z_index = 0


func is_mounted() -> bool:
	return host != null


func mount_on(new_host: Enemy, new_offset: Vector2) -> void:
	host = new_host
	offset = new_offset
	e.z_index = 1
	new_host._mounts.riders.append(e)
	_follow()


## Rider: stay on the host, turn to the target and keep the shooting rhythm.
func ride(delta: float) -> void:
	if not is_instance_valid(host) or not host.is_active:
		host = null
		e.destroy()
		return
	_follow()
	e.rotation = e.global_position.direction_to(e._target.global_position).angle()
	if e.data.is_ranged():
		e._weapons.update_fire(delta)
	e._abilities.update(delta)


## Host of riders: list where each one sits, spread along its length.
static func offsets(data: EnemyData, scale: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count: int = data.mount_count
	for i: int in count:
		var t: float = 0.0 if count == 1 else float(i) / float(count - 1) * 2.0 - 1.0
		result.append(Vector2(t * data.mount_spacing * scale, 0.0))
	return result


## Called right after the enemy left play.
func on_died(killed_by_player: bool) -> void:
	if host != null:
		var old_host: Enemy = host
		host = null
		old_host._mounts._on_rider_lost(e)
	var falling: Array[Enemy] = riders.duplicate()
	riders.clear()
	for rider: Enemy in falling:
		if rider.is_active:
			rider._mounts.host = null
			rider._die(killed_by_player)
	e.z_index = 0


func _on_rider_lost(rider: Enemy) -> void:
	riders.erase(rider)
	if not e.is_active:
		return
	for other: Enemy in riders:
		other._fire_interval /= e.data.mount_enrage_fire_rate
		other._fire_cooldown = minf(other._fire_cooldown, other._fire_interval + other.data.fire_windup)


func _follow() -> void:
	e.global_position = host.global_position + offset.rotated(host.rotation)
